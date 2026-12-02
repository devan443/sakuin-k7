<?php
// Prototipe lokal untuk praktik kuliah; bukan server produksi.
declare(strict_types=1);
require __DIR__ . '/config.php';
if (is_file(__DIR__ . '/config_services.php')) require_once __DIR__ . '/config_services.php';
require_once __DIR__ . '/services/cloudinary_receipts.php';
require_once __DIR__ . '/services/workspace_mailer.php';
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');
// Hanya untuk pengembangan lokal: Flutter Web berjalan pada port Chrome acak.
$origin = $_SERVER['HTTP_ORIGIN'] ?? '';
if (preg_match('~^http://(?:localhost|127\.0\.0\.1)(?::[0-9]+)?$~', $origin)) {
    header('Access-Control-Allow-Origin: ' . $origin);
    header('Vary: Origin');
}
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Sakuin-Token');
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

function respond(array $data = [], int $status = 200): never {
    http_response_code($status);
    echo json_encode(['ok' => $status < 400] + $data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}
function fail(string $message, int $status = 400): never { respond(['error' => $message], $status); }
function query(string $sql, array $args = []): PDOStatement {
    $statement = db()->prepare($sql);
    $statement->execute($args);
    return $statement;
}
function rows(string $sql, array $args = []): array { return query($sql, $args)->fetchAll(); }
function row(string $sql, array $args = []): ?array { $r = query($sql, $args)->fetch(); return $r ?: null; }
function value(array $data, string $key): string { return trim((string)($data[$key] ?? '')); }
function positiveInt($num, string $label, bool $allowZero = false): int {
    if (!is_numeric($num) || !preg_match('/^\d+$/', (string)$num)) fail("$label harus bilangan bulat positif.");
    $v = (int)$num;
    if ($v < ($allowZero ? 0 : 1) || $v > 1000000000000) fail("$label tidak valid.");
    return $v;
}
function validDate(string $date): string {
    $d = DateTimeImmutable::createFromFormat('!Y-m-d', $date);
    if (!$d || $d->format('Y-m-d') !== $date) fail('Format tanggal wajib YYYY-MM-DD.');
    return $date;
}
function auth(array $requestBody = []): array {
    // Prioritaskan Bearer. Beberapa konfigurasi Apache/XAMPP tidak meneruskan
    // Authorization atau header kustom kepada PHP.
    // Untuk PRAKTIK LOKAL SAJA, token juga diterima di JSON body via access_token.
    // Jangan menaruh token dalam URL, log, atau respons publik.
    $header = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    $token = '';
    if (preg_match('/^Bearer\s+(\S+)$/i', trim($header), $matches)) {
        $token = $matches[1];
    }
    if ($token === '') {
        $token = trim((string)($_SERVER['HTTP_X_SAKUIN_TOKEN'] ?? ''));
    }
    if ($token === '') {
        $token = trim((string)($requestBody['access_token'] ?? ''));
    }
    if ($token === '') fail('Silakan login terlebih dahulu.', 401);
    if (!preg_match('/^[a-f0-9]{64}$/', $token)) fail('Token sesi tidak valid. Silakan login kembali.', 401);
    $u = row('SELECT u.id,u.name,u.email FROM access_tokens t JOIN users u ON u.id=t.user_id WHERE t.token_hash=? AND t.expires_at>NOW()', [hash('sha256', $token)]);
    if (!$u) fail('Sesi berakhir. Silakan login ulang.', 401);
    return $u;
}
function member(int $userId, int $ws, string $required = 'viewer'): string {
    $result = row('SELECT role FROM workspace_members WHERE workspace_id=? AND user_id=?', [$ws, $userId]);
    if (!$result) fail('Tidak memiliki akses workspace.', 403);
    $role = $result['role'];
    if ($required === 'owner' && $role !== 'owner') fail('Hanya Owner yang boleh melakukan tindakan ini.', 403);
    if ($required === 'editor' && $role === 'viewer') fail('Viewer hanya dapat melihat data.', 403);
    return $role;
}
function checkAccount(int $ws, int $id): void {
    if (!row('SELECT id FROM accounts WHERE workspace_id=? AND id=?', [$ws, $id])) fail('Rekening tidak ditemukan.');
}
function checkCategory(int $ws, int $id, ?string $kind = null): void {
    if (!$id) return;
    $cat = row('SELECT kind FROM categories WHERE workspace_id=? AND id=?', [$ws, $id]);
    if (!$cat || ($kind !== null && $cat['kind'] !== $kind)) fail('Kategori tidak sesuai workspace atau jenis transaksi.');
}
// Semua perubahan saldo memakai lock pada rekening workspace agar dua request
// bersamaan tidak melewati validasi dan menghasilkan saldo minus.
class SakuinSaldoTidakCukup extends RuntimeException {}
function lockWorkspaceAccounts(int $ws): void {
    query('SELECT id FROM accounts WHERE workspace_id=? ORDER BY id FOR UPDATE', [$ws]);
}
function accountBalance(int $ws, int $accountId): int {
    $data = row("SELECT (a.opening_balance
        + COALESCE((SELECT SUM(IF(t.kind='income', t.amount, -CAST(t.amount AS SIGNED))) FROM transactions t WHERE t.account_id=a.id),0)
        + CAST(COALESCE((SELECT SUM(tr.amount) FROM transfers tr WHERE tr.to_account_id=a.id),0) AS SIGNED)
        - CAST(COALESCE((SELECT SUM(tr.amount) FROM transfers tr WHERE tr.from_account_id=a.id),0) AS SIGNED)
        + COALESCE((SELECT SUM(IF(d.type='debt',d.amount,-CAST(d.amount AS SIGNED))) FROM debts d WHERE d.account_id=a.id),0)
        + COALESCE((SELECT SUM(IF(d.type='debt',-CAST(p.amount AS SIGNED),p.amount)) FROM debt_payments p JOIN debts d ON d.id=p.debt_id WHERE p.account_id=a.id),0)
        ) AS balance FROM accounts a WHERE a.workspace_id=? AND a.id=?", [$ws, $accountId]);
    if (!$data) fail('Rekening tidak ditemukan.');
    return (int)$data['balance'];
}
function requireNonNegativeBalances(int $ws, array $accountIds): void {
    foreach (array_unique(array_map('intval', $accountIds)) as $id) {
        if ($id && accountBalance($ws, $id) < 0) {
            throw new SakuinSaldoTidakCukup('Saldo rekening tidak mencukupi. Perubahan dibatalkan agar saldo tidak menjadi minus.');
        }
    }
}
function authResult(array $user): array {
    $token = bin2hex(random_bytes(32));
    query('INSERT INTO access_tokens(user_id,token_hash,expires_at) VALUES(?,?,DATE_ADD(NOW(),INTERVAL 7 DAY))', [$user['id'], hash('sha256', $token)]);
    return ['token' => $token, 'user' => ['id' => $user['id'], 'name' => $user['name'], 'email' => $user['email']]];
}
function seedWorkspace(int $userId, string $name): int {
    query('INSERT INTO workspaces(name,owner_id) VALUES(?,?)', [$name, $userId]);
    $ws = (int)db()->lastInsertId();
    query("INSERT INTO workspace_members(workspace_id,user_id,role) VALUES(?,?,'owner')", [$ws, $userId]);
    foreach (['BCA','BRI','Mandiri','DANA','GoPay','OVO','Tunai'] as $name) {
        query('INSERT INTO accounts(workspace_id,name,opening_balance) VALUES(?,?,0)', [$ws,$name]);
    }
    foreach (['Makanan & Minuman','Belanja Bulanan','Hiburan','Biaya Admin','Donasi','Hadiah','Investasi','Kesehatan','Liburan','Pajak','Pendidikan','Transportasi','Pengeluaran Bisnis','Perlengkapan Rumah Tangga','Tagihan Rutin','Pembayaran','Lainnya'] as $cat) {
        query("INSERT INTO categories(workspace_id,name,kind) VALUES(?,?,'expense')", [$ws,$cat]);
    }
    foreach (['Gaji','Usaha','Hadiah Diterima','Pemasukan Lain'] as $cat) {
        query("INSERT INTO categories(workspace_id,name,kind) VALUES(?,?,'income')", [$ws,$cat]);
    }
    return $ws;
}

// Uji sederhana melalui Chrome (tanpa menulis data ke database).
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'GET' && ($_GET['health'] ?? '') === '1') {
    try {
        $total = (int) db()->query("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE'")->fetchColumn();
        respond(['message' => 'API SAKUIN terhubung ke MariaDB', 'database' => DB_NAME, 'table_count' => $total]);
    } catch (Throwable $e) {
        error_log($e->getMessage());
        fail('Koneksi ke database tidak berhasil.', 500);
    }
}
if ($_SERVER['REQUEST_METHOD'] !== 'POST') fail('Gunakan POST JSON.', 405);
$input = json_decode(file_get_contents('php://input'), true);
if (!is_array($input)) fail('Kirim request JSON yang valid.');
$action = value($input,'action');
try {
    if ($action === 'register') {
        $name = value($input,'name');
        $email = strtolower(value($input,'email'));
        $password = (string)($input['password'] ?? '');
        if (mb_strlen($name) < 2 || mb_strlen($name) > 120 || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($password) < 8) fail('Nama, email, atau password (minimal 8 karakter) tidak valid.');
        if (row('SELECT id FROM users WHERE email=?', [$email])) fail('Email sudah terdaftar.');
        db()->beginTransaction();
        try {
            query('INSERT INTO users(name,email,password_hash) VALUES(?,?,?)', [$name,$email,password_hash($password,PASSWORD_DEFAULT)]);
            $id = (int)db()->lastInsertId();
            seedWorkspace($id,'Keuangan Pribadi');
            db()->commit();
        } catch (Throwable $ex) { db()->rollBack(); throw $ex; }
        respond(authResult(['id'=>$id, 'name'=>$name, 'email'=>$email]));
    }
    if ($action === 'login') {
        $email = strtolower(value($input,'email'));
        $u = row('SELECT * FROM users WHERE email=?', [$email]);
        if (!$u || !password_verify((string)($input['password'] ?? ''),$u['password_hash'])) fail('Email atau kata sandi salah.', 401);
        respond(authResult($u));
    }
    $user = auth($input);
    $uid = (int)$user['id'];
    if ($action === 'update_profile') {
        $name = value($input, 'name');
        if (mb_strlen($name) < 2 || mb_strlen($name) > 120) fail('Nama harus 2–120 karakter.');
        query('UPDATE users SET name=? WHERE id=?', [$name, $uid]);
        respond(['user'=>['id'=>$uid,'name'=>$name,'email'=>$user['email']], 'message'=>'Informasi akun diperbarui.']);
    }
    if ($action === 'change_password') {
        $old = (string)($input['old_password'] ?? '');
        $new = (string)($input['new_password'] ?? '');
        $current = row('SELECT password_hash FROM users WHERE id=?', [$uid]);
        if (!$current || !password_verify($old, $current['password_hash'])) fail('Kata sandi saat ini tidak sesuai.', 401);
        if (strlen($new) < 8 || strlen($new) > 200) fail('Kata sandi baru harus 8–200 karakter.');
        if ($old === $new) fail('Kata sandi baru harus berbeda dari sebelumnya.');
        db()->beginTransaction();
        try {
            query('UPDATE users SET password_hash=? WHERE id=?', [password_hash($new, PASSWORD_DEFAULT), $uid]);
            // Hapus sesi lain. Token saat ini tetap aktif untuk meneruskan presentasi.
            $currentToken = trim((string)($input['access_token'] ?? ''));
            if (preg_match('/^[a-f0-9]{64}$/', $currentToken)) {
                query('DELETE FROM access_tokens WHERE user_id=? AND token_hash<>?', [$uid, hash('sha256', $currentToken)]);
            }
            db()->commit();
        } catch (Throwable $ex) { if (db()->inTransaction()) db()->rollBack(); throw $ex; }
        respond(['message'=>'Kata sandi berhasil diganti.']);
    }
    if ($action === 'workspaces') {
        $w = rows('SELECT w.id,w.name,m.role FROM workspaces w JOIN workspace_members m ON m.workspace_id=w.id WHERE m.user_id=? ORDER BY w.id', [$uid]);
        $pending = rows("SELECT i.id,i.workspace_id,w.name AS workspace_name,i.role,i.expires_at FROM invitations i JOIN workspaces w ON w.id=i.workspace_id WHERE i.email=? AND i.status='pending' AND i.expires_at>NOW() ORDER BY i.id DESC", [$user['email']]);
        respond(['workspaces'=>$w,'pending'=>$pending]);
    }
    if ($action === 'create_workspace') {
        $name = value($input,'name');
        if (mb_strlen($name)<3 || mb_strlen($name)>140) fail('Nama workspace minimal 3 karakter.');
        db()->beginTransaction();
        try { $id = seedWorkspace($uid,$name); db()->commit(); }
        catch (Throwable $ex) { db()->rollBack(); throw $ex; }
        respond(['workspace_id'=>$id,'message'=>'Workspace dibuat.']);
    }
    if ($action === 'answer_invite') {
        $id = positiveInt($input['invite_id'] ?? null, 'ID undangan');
        $inv = row("SELECT * FROM invitations WHERE id=? AND email=? AND status='pending' AND expires_at>NOW()", [$id,$user['email']]);
        if (!$inv) fail('Undangan tidak tersedia atau kedaluwarsa.');
        $accept = ($input['accept'] ?? false) === true;
        db()->beginTransaction();
        try {
            if ($accept) {
                query('INSERT INTO workspace_members(workspace_id,user_id,role) VALUES(?,?,?) ON DUPLICATE KEY UPDATE role=VALUES(role)', [$inv['workspace_id'],$uid,$inv['role']]);
            }
            query('UPDATE invitations SET status=? WHERE id=?', [$accept ? 'accepted':'rejected',$id]);
            db()->commit();
        } catch (Throwable $ex) { db()->rollBack(); throw $ex; }
        respond(['message'=>'Undangan diproses.']);
    }
    $ws = positiveInt($input['workspace_id'] ?? null,'ID workspace');
    $role = member($uid,$ws);
    if ($action === 'dashboard') {
        $accounts = rows("SELECT a.id,a.name,a.opening_balance,
            (a.opening_balance
            + COALESCE((SELECT SUM(IF(t.kind='income',t.amount,-CAST(t.amount AS SIGNED))) FROM transactions t WHERE t.account_id=a.id),0)
            + COALESCE((SELECT SUM(tr.amount) FROM transfers tr WHERE tr.to_account_id=a.id),0)
            - COALESCE((SELECT SUM(tr.amount) FROM transfers tr WHERE tr.from_account_id=a.id),0)
            + COALESCE((SELECT SUM(IF(d.type='debt',d.amount,-CAST(d.amount AS SIGNED))) FROM debts d WHERE d.account_id=a.id),0)
            + COALESCE((SELECT SUM(IF(d.type='debt',-CAST(p.amount AS SIGNED),p.amount)) FROM debt_payments p JOIN debts d ON d.id=p.debt_id WHERE p.account_id=a.id),0)
            ) AS balance FROM accounts a WHERE a.workspace_id=? ORDER BY a.id", [$ws]);
        $categories = rows('SELECT id,name,kind FROM categories WHERE workspace_id=? ORDER BY name', [$ws]);
        // Dashboard tetap jalan walau migrasi struk belum dijalankan.
        $receiptReady = (bool)row("SELECT 1 AS ready FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='transaction_receipts' LIMIT 1");
        $receiptExpr = $receiptReady ? 'EXISTS(SELECT 1 FROM transaction_receipts r WHERE r.transaction_id=t.id)' : '0';
        $transactions = rows('SELECT t.*,a.name AS account_name,c.name AS category_name, '.$receiptExpr.' AS has_receipt FROM transactions t JOIN accounts a ON a.id=t.account_id LEFT JOIN categories c ON c.id=t.category_id WHERE t.workspace_id=? ORDER BY t.date DESC,t.id DESC LIMIT 400',[$ws]);
        $transfers = rows('SELECT * FROM transfers WHERE workspace_id=? ORDER BY date DESC,id DESC LIMIT 100',[$ws]);
        $debts = rows('SELECT d.*, (d.amount-COALESCE((SELECT SUM(amount) FROM debt_payments p WHERE p.debt_id=d.id),0)) AS remaining FROM debts d WHERE d.workspace_id=? ORDER BY d.id DESC',[$ws]);
        $budgets = rows('SELECT b.*, c.name AS category_name FROM budgets b JOIN categories c ON c.id=b.category_id WHERE b.workspace_id=?',[$ws]);
        $targets = rows('SELECT period,amount FROM savings_targets WHERE workspace_id=?',[$ws]);
        $members = rows('SELECT u.id,u.name,u.email,m.role FROM workspace_members m JOIN users u ON u.id=m.user_id WHERE m.workspace_id=? ORDER BY FIELD(m.role,\'owner\',\'editor\',\'viewer\')',[$ws]);
        $invites = $role==='owner' ? rows("SELECT id,email,role,status,expires_at FROM invitations WHERE workspace_id=? ORDER BY id DESC LIMIT 25",[$ws]) : [];
        respond(compact('accounts','categories','transactions','transfers','debts','budgets','targets','members','invites'));
    }
    if ($action === 'invite') {
        member($uid,$ws,'owner');
        $email = strtolower(value($input,'email'));
        $r = value($input,'role');
        if (!filter_var($email,FILTER_VALIDATE_EMAIL) || !in_array($r,['editor','viewer'],true)) fail('Email atau peran tidak valid.');
        // Undangan boleh dikirim sebelum penerima mendaftar; nanti daftar/login dengan email yang sama.
        if (row('SELECT m.user_id FROM workspace_members m JOIN users u ON u.id=m.user_id WHERE m.workspace_id=? AND u.email=?',[$ws,$email])) fail('Pengguna sudah menjadi anggota.');
        if (row("SELECT id FROM invitations WHERE workspace_id=? AND email=? AND status='pending' AND expires_at>NOW()", [$ws,$email])) {
            fail('Masih ada undangan aktif untuk email ini.');
        }
        query("INSERT INTO invitations(workspace_id,email,role,expires_at) VALUES(?,?,?,DATE_ADD(NOW(),INTERVAL 7 DAY))",[$ws,$email,$r]);
        $workspace = row('SELECT name FROM workspaces WHERE id=?',[$ws]);
        $delivery = sendSakuinWorkspaceInvite($email,(string)($workspace['name']??'Workspace SAKUIN'),$r,(string)$user['name']);
        respond(['message'=>$delivery['sent'] ? 'Undangan tersimpan dan email terkirim.' : 'Undangan tersimpan, tetapi email belum terkirim. Penerima tetap bisa menerimanya setelah login.',
            'email_sent'=>$delivery['sent'],'email_status'=>$delivery['reason']]);
    }
    if ($action === 'update_member') {
        member($uid,$ws,'owner');
        $target = positiveInt($input['user_id']??null,'ID anggota');
        $newRole = value($input,'role');
        if ($target === $uid || !in_array($newRole,['editor','viewer','remove'],true)) fail('Peran tidak valid.');
        if ($newRole==='remove') query("DELETE FROM workspace_members WHERE workspace_id=? AND user_id=? AND role<>'owner'",[$ws,$target]);
        else query("UPDATE workspace_members SET role=? WHERE workspace_id=? AND user_id=? AND role<>'owner'",[$newRole,$ws,$target]);
        respond(['message'=>'Akses anggota diperbarui.']);
    }
    if ($action === 'receipt_view') {
        // signed URL bukan token otorisasi user; endpoint ini selalu cek akses workspace.
        $transactionId = positiveInt($input['transaction_id']??null,'ID transaksi');
        $receipt = row('SELECT r.cloudinary_public_id,r.cloudinary_version,r.file_format FROM transaction_receipts r JOIN transactions t ON t.id=r.transaction_id WHERE r.workspace_id=? AND t.workspace_id=? AND t.id=?',[$ws,$ws,$transactionId]);
        if (!$receipt) fail('Foto struk tidak tersedia.',404);
        $url = cloudinarySignedReceiptUrl((string)$receipt['cloudinary_public_id'],(int)$receipt['cloudinary_version'],(string)$receipt['file_format']);
        if (!extension_loaded('curl')) fail('cURL PHP belum aktif.',500);
        $ch = curl_init($url);
        curl_setopt_array($ch,[CURLOPT_RETURNTRANSFER=>true,CURLOPT_TIMEOUT=>25,CURLOPT_CONNECTTIMEOUT=>8,
            CURLOPT_SSL_VERIFYPEER=>true,CURLOPT_FOLLOWLOCATION=>false]);
        $image = curl_exec($ch);
        $status = (int)curl_getinfo($ch,CURLINFO_HTTP_CODE);
        $mime = (string)curl_getinfo($ch,CURLINFO_CONTENT_TYPE);
        curl_close($ch);
        if ($image===false || $status!==200 || strlen($image)>4*1024*1024 || !str_starts_with($mime,'image/')) {
            fail('Foto Cloudinary belum dapat ditampilkan. Periksa izin akses aset.',502);
        }
        // Hanya data gambar; URL Cloudinary bertanda tangan tidak dikirim ke klien.
        respond(['image_base64'=>base64_encode($image)]);
    }
    member($uid,$ws,'editor');
    if ($action === 'save_account') {
        $name = value($input,'name');
        if ($name==='' || mb_strlen($name)>100) fail('Nama rekening tidak valid.');
        $opening = positiveInt($input['opening_balance']??0, 'Saldo awal', true);
        $id = (int)($input['id']??0);
        db()->beginTransaction();
        try {
            lockWorkspaceAccounts($ws);
            if ($id) {
                checkAccount($ws,$id);
                query('UPDATE accounts SET name=?,opening_balance=? WHERE workspace_id=? AND id=?',[$name,$opening,$ws,$id]);
            } else {
                query('INSERT INTO accounts(workspace_id,name,opening_balance) VALUES(?,?,?)',[$ws,$name,$opening]);
                $id = (int)db()->lastInsertId();
            }
            requireNonNegativeBalances($ws,[$id]);
            db()->commit();
        } catch (Throwable $ex) { if (db()->inTransaction()) db()->rollBack(); throw $ex; }
        respond(['message'=>'Rekening tersimpan.']);
    }
    if ($action === 'save_category') {
        $name = value($input,'name');
        $kind = value($input,'kind');
        if (mb_strlen($name)<2 || mb_strlen($name)>120 || !in_array($kind,['income','expense'],true)) fail('Nama atau jenis kategori tidak valid.');
        if (mb_strtolower($name)==='uang tunai') fail('Uang Tunai adalah rekening, bukan kategori pengeluaran.');
        if (row('SELECT id FROM categories WHERE workspace_id=? AND name=? AND kind=?',[$ws,$name,$kind])) fail('Kategori sudah tersedia.');
        query('INSERT INTO categories(workspace_id,name,kind) VALUES(?,?,?)',[$ws,$name,$kind]);
        respond(['message'=>'Kategori baru tersimpan.']);
    }
    if ($action === 'save_transaction') {
        $id = (int)($input['id']??0);
        $kind = value($input,'kind');
        if (!in_array($kind,['income','expense'],true)) fail('Jenis transaksi tidak valid.');
        $account = positiveInt($input['account_id']??null,'Rekening'); checkAccount($ws,$account);
        $category = positiveInt($input['category_id']??null,'Kategori'); checkCategory($ws,$category,$kind);
        $amount = positiveInt($input['amount']??null,'Nominal');
        $date = validDate(value($input,'date'));
        $description = value($input,'description');
        if (mb_strlen($description)>240) fail('Keterangan terlalu panjang.');
        db()->beginTransaction();
        try {
            lockWorkspaceAccounts($ws);
            $affected = [$account];
            if ($id) {
                $old = row('SELECT account_id FROM transactions WHERE id=? AND workspace_id=? FOR UPDATE',[$id,$ws]);
                if (!$old) fail('Transaksi tidak ditemukan.');
                $affected[] = (int)$old['account_id'];
                query('UPDATE transactions SET account_id=?,category_id=?,kind=?,amount=?,date=?,description=? WHERE id=? AND workspace_id=?',[$account,$category,$kind,$amount,$date,$description,$id,$ws]);
            } else {
                query('INSERT INTO transactions(workspace_id,account_id,category_id,created_by,kind,amount,date,description) VALUES(?,?,?,?,?,?,?,?)',[$ws,$account,$category,$uid,$kind,$amount,$date,$description]);
            }
            requireNonNegativeBalances($ws,$affected);
            db()->commit();
        } catch (Throwable $ex) { if (db()->inTransaction()) db()->rollBack(); throw $ex; }
        respond(['message'=>'Transaksi tersimpan.', 'transaction_id'=>$id ?: (int)db()->lastInsertId()]);
    }
    if ($action === 'upload_receipt') {
        // Terikat pada transaksi pengeluaran, bukan upload anonim.
        if (!row("SELECT 1 AS ready FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name='transaction_receipts' LIMIT 1")) fail('Tabel foto struk belum tersedia. Jalankan migration 001_transaction_receipts.sql.',412);
        $transactionId = positiveInt($input['transaction_id']??null,'ID transaksi');
        $tx = row("SELECT id FROM transactions WHERE id=? AND workspace_id=? AND kind='expense'",[$transactionId,$ws]);
        if (!$tx) fail('Transaksi pengeluaran tidak ditemukan.',404);
        if (row('SELECT id FROM transaction_receipts WHERE transaction_id=? AND workspace_id=?',[$transactionId,$ws])) fail('Transaksi ini sudah memiliki foto struk.',409);
        $encoded = value($input,'image_base64');
        if ($encoded === '' || strlen($encoded)>7500000) fail('Foto struk maksimal 4 MB.');
        $bytes = base64_decode($encoded,true);
        if ($bytes===false || strlen($bytes)>4*1024*1024 || strlen($bytes)<128) fail('Berkas foto tidak valid atau terlalu besar.');
        $mime = (new finfo(FILEINFO_MIME_TYPE))->buffer($bytes);
        if (!in_array($mime,['image/jpeg','image/png','image/webp'],true)) fail('Foto harus JPG, PNG, atau WebP.');
        $ocrText = trim((string)($input['ocr_text']??''));
        if (mb_strlen($ocrText)>10000) $ocrText = mb_substr($ocrText,0,10000);
        $uploaded = cloudinaryReceiptUpload($bytes,$mime,$ws);
        // Satu transaksi hanya satu foto. Cegah menimpa foto lama secara diam-diam.
        try {
            query('INSERT INTO transaction_receipts(workspace_id,transaction_id,cloudinary_public_id,cloudinary_version,file_format,ocr_text,uploaded_by) VALUES(?,?,?,?,?,?,?)',
                [$ws,$transactionId,$uploaded['public_id'],$uploaded['version'],$uploaded['format'],$ocrText,$uid]);
        } catch (PDOException $error) {
            error_log('Cloudinary upload berhasil tapi metadata gagal untuk transaksi '.$transactionId.': '.$error->getMessage());
            fail('Foto sudah terkirim ke Cloudinary tetapi gagal dicatat di database. Jangan upload ulang sebelum memeriksa log server.',500);
        }
        respond(['message'=>'Foto struk tersimpan di Cloudinary.', 'receipt_id'=>(int)db()->lastInsertId()]);
    }
    if ($action === 'delete_transaction') {
        $id = positiveInt($input['id']??null,'ID transaksi');
        db()->beginTransaction();
        try {
            lockWorkspaceAccounts($ws);
            $old = row('SELECT account_id FROM transactions WHERE id=? AND workspace_id=? FOR UPDATE',[$id,$ws]);
            if (!$old) fail('Transaksi tidak ditemukan.');
            query('DELETE FROM transactions WHERE id=? AND workspace_id=?',[$id,$ws]);
            requireNonNegativeBalances($ws,[(int)$old['account_id']]);
            db()->commit();
        } catch (Throwable $ex) { if (db()->inTransaction()) db()->rollBack(); throw $ex; }
        respond(['message'=>'Transaksi dihapus.']);
    }
    if ($action === 'transfer') {
        $from = positiveInt($input['from_account_id']??null,'Rekening asal');
        $to = positiveInt($input['to_account_id']??null,'Rekening tujuan');
        checkAccount($ws,$from); checkAccount($ws,$to);
        if ($from===$to) fail('Rekening asal dan tujuan harus berbeda.');
        $amount = positiveInt($input['amount']??null,'Nominal');
        $fee = positiveInt($input['fee']??0,'Biaya administrasi',true);
        $date = validDate(value($input,'date'));
        db()->beginTransaction();
        try {
            lockWorkspaceAccounts($ws);
            if (accountBalance($ws, $from) < $amount + $fee) {
                throw new SakuinSaldoTidakCukup('Saldo rekening asal tidak mencukupi untuk transfer dan biaya admin.');
            }
            query('INSERT INTO transfers(workspace_id,from_account_id,to_account_id,amount,fee,date) VALUES(?,?,?,?,?,?)',[$ws,$from,$to,$amount,$fee,$date]);
            if ($fee > 0) {
                $cat = row("SELECT id FROM categories WHERE workspace_id=? AND kind='expense' AND name='Biaya Admin' LIMIT 1",[$ws]);
                if (!$cat) fail('Kategori Biaya Admin belum tersedia.');
                query("INSERT INTO transactions(workspace_id,account_id,category_id,created_by,kind,amount,date,description) VALUES(?,?,?,?,'expense',?,?,'Biaya administrasi pindah saldo')",[$ws,$from,$cat['id'],$uid,$fee,$date]);
            }
            requireNonNegativeBalances($ws,[$from,$to]);
            db()->commit();
        } catch (Throwable $ex) { if (db()->inTransaction()) db()->rollBack(); throw $ex; }
        respond(['message'=>'Pindah saldo berhasil.']);
    }
    if ($action === 'set_budget') {
        $cat = positiveInt($input['category_id']??null,'Kategori'); checkCategory($ws,$cat,'expense');
        $amount = positiveInt($input['amount']??null,'Batas anggaran',true);
        $period = value($input,'period');
        if (!preg_match('/^\d{4}-(0[1-9]|1[0-2])$/',$period)) fail('Periode anggaran wajib YYYY-MM.');
        query('INSERT INTO budgets(workspace_id,category_id,period,amount) VALUES(?,?,?,?) ON DUPLICATE KEY UPDATE amount=VALUES(amount)',[$ws,$cat,$period,$amount]);
        respond(['message'=>'Anggaran tersimpan.']);
    }
    if ($action === 'set_target') {
        $amount = positiveInt($input['amount']??null,'Target tabungan',true);
        $period = value($input,'period');
        if (!preg_match('/^\d{4}-(0[1-9]|1[0-2])$/',$period)) fail('Periode target wajib YYYY-MM.');
        query('INSERT INTO savings_targets(workspace_id,period,amount) VALUES(?,?,?) ON DUPLICATE KEY UPDATE amount=VALUES(amount)',[$ws,$period,$amount]);
        respond(['message'=>'Target tabungan tersimpan.']);
    }
    if ($action === 'create_debt') {
        $type = value($input,'type');
        if (!in_array($type,['debt','receivable'],true)) fail('Jenis pinjaman tidak valid.');
        $account = positiveInt($input['account_id']??null,'Rekening'); checkAccount($ws,$account);
        $amount = positiveInt($input['amount']??null,'Nominal');
        $party = value($input,'party');
        $date = validDate(value($input,'date'));
        $due = value($input,'due_date');
        if ($due !== '') $due = validDate($due); else $due = null;
        if ($party==='' || mb_strlen($party)>140) fail('Nama pihak tidak valid.');
        $note = value($input,'note');
        if (mb_strlen($note)>240) fail('Catatan terlalu panjang.');
        db()->beginTransaction();
        try {
            lockWorkspaceAccounts($ws);
            query('INSERT INTO debts(workspace_id,account_id,type,party,amount,date,due_date,note) VALUES(?,?,?,?,?,?,?,?)',[$ws,$account,$type,$party,$amount,$date,$due,$note]);
            requireNonNegativeBalances($ws,[$account]);
            db()->commit();
        } catch (Throwable $ex) { if (db()->inTransaction()) db()->rollBack(); throw $ex; }
        respond(['message'=>'Catatan pinjaman disimpan.']);
    }
    if ($action === 'pay_debt') {
        $id = positiveInt($input['debt_id']??null,'ID pinjaman');
        $account = positiveInt($input['account_id']??null,'Rekening'); checkAccount($ws,$account);
        $amount = positiveInt($input['amount']??null,'Nominal');
        $date = validDate(value($input,'date'));
        db()->beginTransaction();
        try {
            lockWorkspaceAccounts($ws);
            $debt = row('SELECT * FROM debts WHERE id=? AND workspace_id=? FOR UPDATE',[$id,$ws]);
            if (!$debt) fail('Catatan pinjaman tidak ditemukan.');
            $paid = row('SELECT COALESCE(SUM(amount),0) AS paid FROM debt_payments WHERE debt_id=?',[$id]);
            if ($amount > (int)$debt['amount']-(int)$paid['paid']) fail('Pembayaran melebihi sisa pinjaman.');
            query('INSERT INTO debt_payments(debt_id,account_id,amount,date) VALUES(?,?,?,?)',[$id,$account,$amount,$date]);
            requireNonNegativeBalances($ws,[$account]);
            db()->commit();
        } catch (Throwable $ex) { if (db()->inTransaction()) db()->rollBack(); throw $ex; }
        respond(['message'=>'Pembayaran dicatat.']);
    }
    fail('Aksi API tidak dikenal.',404);
} catch (SakuinSaldoTidakCukup $exception) {
    if (db()->inTransaction()) db()->rollBack();
    fail($exception->getMessage(), 409);
} catch (PDOException $exception) {
    error_log($exception->getMessage());
    fail('Kesalahan database. Periksa apakah tabel sudah diimpor dan XAMPP berjalan.',500);
} catch (Throwable $exception) {
    error_log($exception->getMessage());
    fail('Kesalahan pada backend. Periksa log PHP/XAMPP.',500);
}
