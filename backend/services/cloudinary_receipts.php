<?php
declare(strict_types=1);
// Konfigurasi di config_services.php (tidak ikut Git).
function cloudinaryCredentials(): array {
    $cloud = getenv('SAKUIN_CLOUD_NAME') ?: (defined('SAKUIN_CLOUD_NAME') ? SAKUIN_CLOUD_NAME : '');
    $key = getenv('SAKUIN_CLOUD_KEY') ?: (defined('SAKUIN_CLOUD_KEY') ? SAKUIN_CLOUD_KEY : '');
    $secret = getenv('SAKUIN_CLOUD_SECRET') ?: (defined('SAKUIN_CLOUD_SECRET') ? SAKUIN_CLOUD_SECRET : '');
    if ($cloud === '' || $key === '' || $secret === '') throw new RuntimeException('Cloudinary belum dikonfigurasi di backend.');
    if (!preg_match('/^[a-zA-Z0-9_-]+$/', $cloud)) throw new RuntimeException('Cloud name tidak valid.');
    return [$cloud,$key,$secret];
}
function cloudinaryReceiptUpload(string $bytes, string $mime, int $workspaceId): array {
    [$cloud,$key,$secret] = cloudinaryCredentials();
    if (!extension_loaded('curl')) throw new RuntimeException('Ekstensi cURL PHP perlu diaktifkan di XAMPP.');
    $timestamp = time();
    $folder = 'sakuin/ws_' . $workspaceId;
    $publicId = 'struk_' . bin2hex(random_bytes(16));
    // Cloudinary upload API signature = sha1(parameter terurut + API secret).
    $params = ['folder'=>$folder,'public_id'=>$publicId,'timestamp'=>$timestamp,'type'=>'authenticated'];
    ksort($params, SORT_STRING);
    $toSign = implode('&', array_map(static fn($k,$v)=>$k.'='.$v,array_keys($params),$params));
    $signature = sha1($toSign . $secret);
    $temporary = tempnam(sys_get_temp_dir(), 'sakuin_receipt_');
    if ($temporary === false) throw new RuntimeException('Tidak dapat membuat file upload sementara.');
    try {
        file_put_contents($temporary, $bytes);
        $fields = $params + ['api_key'=>$key,'signature'=>$signature,
            'file'=>new CURLFile($temporary,$mime,'receipt.'.($mime==='image/png'?'png':($mime==='image/webp'?'webp':'jpg')))];
        $ch = curl_init('https://api.cloudinary.com/v1_1/'.rawurlencode($cloud).'/image/upload');
        curl_setopt_array($ch, [CURLOPT_POST=>true,CURLOPT_POSTFIELDS=>$fields,CURLOPT_RETURNTRANSFER=>true,
            CURLOPT_CONNECTTIMEOUT=>10,CURLOPT_TIMEOUT=>35,CURLOPT_SSL_VERIFYPEER=>true]);
        $raw = curl_exec($ch);
        $status = (int)curl_getinfo($ch,CURLINFO_HTTP_CODE);
        $err = curl_error($ch);
        curl_close($ch);
        if ($raw === false) throw new RuntimeException('Cloudinary tidak dapat dihubungi. '.$err);
        $body = json_decode($raw,true);
        if ($status < 200 || $status >= 300 || !is_array($body) || empty($body['public_id'])) {
            error_log('SAKUIN Cloudinary response: HTTP '.$status.' '.substr($raw,0,500));
            throw new RuntimeException('Cloudinary gagal menerima struk (HTTP '.$status.'). Periksa konfigurasi.');
        }
        return ['public_id'=>(string)$body['public_id'], 'version'=>(int)($body['version']??0),
            'format'=>(string)($body['format']??'jpg')];
    } finally { @unlink($temporary); }
}
function cloudinarySignedReceiptUrl(string $publicId, int $version, string $format): string {
    [$cloud,,$secret] = cloudinaryCredentials();
    if (!preg_match('~^[a-zA-Z0-9_/-]+$~',$publicId) || !preg_match('/^(jpg|jpeg|png|webp)$/i',$format)) {
        throw new RuntimeException('Metadata struk Cloudinary tidak valid.');
    }
    $asset = ($version > 0 ? 'v'.$version.'/' : '') . $publicId . '.' . strtolower($format);
    $digest = base64_encode(hash('sha1',$asset.$secret,true));
    $sig = substr(strtr(rtrim($digest,'='),'+/','-_'),0,8);
    return 'https://res.cloudinary.com/'.rawurlencode($cloud).'/image/authenticated/s--'.$sig.'--/'.$asset;
}
