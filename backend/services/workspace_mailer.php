<?php
declare(strict_types=1);
// Email SMTP dari server PHP. Bukan Gmail API dan tidak menyimpan rahasia di Flutter.
function sendSakuinWorkspaceInvite(string $to, string $workspace, string $role, string $inviter): array {
    $user = getenv('SAKUIN_SMTP_USER') ?: (defined('SAKUIN_SMTP_USER') ? SAKUIN_SMTP_USER : '');
    $pass = getenv('SAKUIN_SMTP_PASSWORD') ?: (defined('SAKUIN_SMTP_PASSWORD') ? SAKUIN_SMTP_PASSWORD : '');
    $host = getenv('SAKUIN_SMTP_HOST') ?: (defined('SAKUIN_SMTP_HOST') ? SAKUIN_SMTP_HOST : 'smtp.gmail.com');
    $port = (int)(getenv('SAKUIN_SMTP_PORT') ?: (defined('SAKUIN_SMTP_PORT') ? SAKUIN_SMTP_PORT : 587));
    if ($user === '' || $pass === '') return ['sent'=>false,'reason'=>'SMTP belum dikonfigurasi'];
    $autoload = dirname(__DIR__).'/vendor/autoload.php';
    if (!is_file($autoload)) return ['sent'=>false,'reason'=>'PHPMailer belum dipasang (composer install)'];
    require_once $autoload;
    try {
        $mail = new \PHPMailer\PHPMailer\PHPMailer(true);
        $mail->isSMTP();
        $mail->Host = $host;
        $mail->SMTPAuth = true;
        $mail->Username = $user;
        $mail->Password = $pass;
        $mail->SMTPSecure = $port === 465 ? \PHPMailer\PHPMailer\PHPMailer::ENCRYPTION_SMTPS : \PHPMailer\PHPMailer\PHPMailer::ENCRYPTION_STARTTLS;
        $mail->Port = $port;
        $mail->CharSet = 'UTF-8';
        $mail->Timeout = 15;
        $mail->setFrom($user,'SAKUIN K7');
        $mail->addAddress($to);
        $mail->Subject = 'Undangan bergabung ke workspace SAKUIN';
        $mail->isHTML(false);
        $mail->Body = "Halo,\n\n".$inviter." mengundangmu bergabung ke workspace \"".$workspace."\" sebagai ".$role.".\n".
            "Masuk atau daftar ke aplikasi SAKUIN menggunakan email ini, kemudian buka Pengaturan > Workspace & Kolaborasi untuk menerima undangan.\n".
            "Undangan berlaku 7 hari. Jangan membagikan password atau kode OTP kepada siapa pun.\n\nSAKUIN K7";
        $mail->send();
        return ['sent'=>true,'reason'=>'Email berhasil dikirim'];
    } catch (\Throwable $e) {
        error_log('SAKUIN SMTP gagal: '.$e->getMessage());
        return ['sent'=>false,'reason'=>'Server email belum berhasil mengirim pesan'];
    }
}
