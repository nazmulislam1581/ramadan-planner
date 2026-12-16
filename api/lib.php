<?php
// রমাদান প্ল্যানার API - সাধারণ ফাংশন (PHP 7.4+ / 8.x, MySQL 5.6+ / MariaDB)
declare(strict_types=1);

// যে ঠিকানাগুলো থেকে অ্যাপ এই API ব্যবহার করতে পারবে
const ALLOWED_ORIGINS = [
    'https://batscompany.com',
    'https://www.batscompany.com',
    'https://naaj.com.bd',
    'https://www.naaj.com.bd',
    'https://nazmulislam1581.github.io',
];
const TOKEN_DAYS = 180;          // লগইন কত দিন থাকবে
const MAX_DOC_BYTES = 65536;     // একটি দিনের/লক্ষ্যের ডেটার সর্বোচ্চ আকার

function cors(): void
{
    $origin = $_SERVER['HTTP_ORIGIN'] ?? '';
    if (in_array($origin, ALLOWED_ORIGINS, true)) {
        header('Access-Control-Allow-Origin: ' . $origin);
        header('Vary: Origin');
        header('Access-Control-Allow-Headers: Content-Type, X-Auth-Token');
        header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
        header('Access-Control-Max-Age: 86400');
    }
    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
        http_response_code(204);
        exit;
    }
}

function out(array $data, int $code = 200): void
{
    http_response_code($code);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    header('X-Content-Type-Options: nosniff');
    echo json_encode($data, JSON_UNESCAPED_UNICODE);
    exit;
}

function fail(string $message, int $code = 400): void
{
    out(['error' => $message], $code);
}

function config_path(): string
{
    return __DIR__ . '/config.php';
}

function db(): PDO
{
    static $pdo = null;
    if ($pdo instanceof PDO) {
        return $pdo;
    }
    if (!is_file(config_path())) {
        fail('সার্ভার এখনো সেটআপ করা হয়নি। api/install.php খুলে ডেটাবেস সেটআপ করুন।', 503);
    }
    $c = require config_path();
    $pdo = connect($c['host'], $c['name'], $c['user'], $c['pass']);
    return $pdo;
}

function connect(string $host, string $name, string $user, string $pass): PDO
{
    $pdo = new PDO(
        "mysql:host={$host};dbname={$name};charset=utf8mb4",
        $user,
        $pass,
        [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
        ]
    );
    $pdo->exec("SET time_zone = '+00:00'");
    return $pdo;
}

/** টেবিলগুলো তৈরি করে (আগে থেকে থাকলে কিছু বদলায় না)। সব টেবিলের নাম rp_ দিয়ে শুরু। */
function create_schema(PDO $pdo): void
{
    $opts = 'ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci';
    $pdo->exec("CREATE TABLE IF NOT EXISTS rp_users (
        id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
        name VARCHAR(100) NOT NULL,
        email VARCHAR(190) NOT NULL,
        password_hash VARCHAR(255) NOT NULL,
        ramadan_start DATE NULL,
        created_at DATETIME NOT NULL,
        updated_at DATETIME NOT NULL,
        UNIQUE KEY uq_email (email)
    ) $opts");
    $pdo->exec("CREATE TABLE IF NOT EXISTS rp_tokens (
        token_hash CHAR(64) NOT NULL PRIMARY KEY,
        user_id INT UNSIGNED NOT NULL,
        created_at DATETIME NOT NULL,
        expires_at DATETIME NOT NULL,
        KEY k_user (user_id)
    ) $opts");
    $pdo->exec("CREATE TABLE IF NOT EXISTS rp_days (
        user_id INT UNSIGNED NOT NULL,
        day TINYINT UNSIGNED NOT NULL,
        data MEDIUMTEXT NOT NULL,
        updated_at DATETIME NOT NULL,
        PRIMARY KEY (user_id, day)
    ) $opts");
    $pdo->exec("CREATE TABLE IF NOT EXISTS rp_goals (
        user_id INT UNSIGNED NOT NULL PRIMARY KEY,
        data MEDIUMTEXT NOT NULL,
        updated_at DATETIME NOT NULL
    ) $opts");
    $pdo->exec("CREATE TABLE IF NOT EXISTS rp_resets (
        token_hash CHAR(64) NOT NULL PRIMARY KEY,
        user_id INT UNSIGNED NOT NULL,
        expires_at DATETIME NOT NULL,
        KEY k_user (user_id)
    ) $opts");
    $pdo->exec("CREATE TABLE IF NOT EXISTS rp_attempts (
        id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
        kind VARCHAR(16) NOT NULL,
        ip VARCHAR(45) NOT NULL,
        email VARCHAR(190) NOT NULL DEFAULT '',
        at DATETIME NOT NULL,
        KEY k_ip (kind, ip, at),
        KEY k_email (kind, email, at)
    ) $opts");
}

function now(): string
{
    return gmdate('Y-m-d H:i:s');
}

function client_ip(): string
{
    return substr((string)($_SERVER['REMOTE_ADDR'] ?? ''), 0, 45);
}

function body(): array
{
    $raw = file_get_contents('php://input');
    if ($raw !== false && strlen($raw) > 200000) {
        fail('অনুরোধটি অনেক বড়।', 413);
    }
    $j = json_decode($raw ?: '{}', true);
    return is_array($j) ? $j : [];
}

function str_param(array $b, string $key, int $max): string
{
    $v = $b[$key] ?? '';
    if (!is_string($v)) {
        return '';
    }
    $v = trim($v);
    return mb_substr($v, 0, $max);
}

function norm_email(string $e): string
{
    return mb_strtolower(trim($e));
}

function new_token(): string
{
    return bin2hex(random_bytes(32));
}

function issue_token(int $userId): string
{
    $t = new_token();
    $st = db()->prepare('INSERT INTO rp_tokens (token_hash, user_id, created_at, expires_at) VALUES (?, ?, ?, ?)');
    $st->execute([hash('sha256', $t), $userId, now(), gmdate('Y-m-d H:i:s', time() + TOKEN_DAYS * 86400)]);
    return $t;
}

/** লগইন করা ইউজারের id ফেরত দেয়, না থাকলে 401। */
function require_user(): int
{
    $t = (string)($_SERVER['HTTP_X_AUTH_TOKEN'] ?? '');
    if (!preg_match('/^[a-f0-9]{64}$/', $t)) {
        fail('লগইন করা নেই। আবার লগইন করুন।', 401);
    }
    $st = db()->prepare('SELECT user_id FROM rp_tokens WHERE token_hash = ? AND expires_at > ?');
    $st->execute([hash('sha256', $t), now()]);
    $row = $st->fetch();
    if (!$row) {
        fail('লগইনের মেয়াদ শেষ হয়েছে। আবার লগইন করুন।', 401);
    }
    return (int)$row['user_id'];
}

function count_attempts(string $kind, string $field, string $value, int $minutes): int
{
    $col = $field === 'email' ? 'email' : 'ip';
    $st = db()->prepare("SELECT COUNT(*) AS n FROM rp_attempts WHERE kind = ? AND $col = ? AND at > ?");
    $st->execute([$kind, $value, gmdate('Y-m-d H:i:s', time() - $minutes * 60)]);
    return (int)$st->fetch()['n'];
}

function record_attempt(string $kind, string $email = ''): void
{
    $st = db()->prepare('INSERT INTO rp_attempts (kind, ip, email, at) VALUES (?, ?, ?, ?)');
    $st->execute([$kind, client_ip(), $email, now()]);
    // পুরোনো রেকর্ড মাঝে মাঝে মুছে ফেলা
    if (random_int(1, 50) === 1) {
        db()->prepare('DELETE FROM rp_attempts WHERE at < ?')->execute([gmdate('Y-m-d H:i:s', time() - 86400)]);
        db()->prepare('DELETE FROM rp_tokens WHERE expires_at < ?')->execute([now()]);
        db()->prepare('DELETE FROM rp_resets WHERE expires_at < ?')->execute([now()]);
    }
}

function profile_of(int $uid): array
{
    $st = db()->prepare('SELECT name, email, ramadan_start FROM rp_users WHERE id = ?');
    $st->execute([$uid]);
    $u = $st->fetch();
    if (!$u) {
        fail('অ্যাকাউন্ট পাওয়া যায়নি।', 401);
    }
    return ['name' => $u['name'], 'email' => $u['email'], 'ramadanStart' => $u['ramadan_start']];
}

function encode_doc($data): string
{
    if (!is_array($data)) {
        fail('ডেটা সঠিক নয়।');
    }
    $json = json_encode($data, JSON_UNESCAPED_UNICODE);
    if ($json === false || strlen($json) > MAX_DOC_BYTES) {
        fail('ডেটা অনেক বড়।', 413);
    }
    return $json;
}

function decode_doc(?string $json)
{
    if ($json === null) {
        return null;
    }
    $d = json_decode($json, true);
    return is_array($d) ? (object)$d : null;
}

function html_page(string $title, string $body): void
{
    header('Content-Type: text/html; charset=utf-8');
    header('Cache-Control: no-store');
    header("Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; form-action 'self'");
    echo '<!doctype html><html lang="bn"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
        . '<title>' . htmlspecialchars($title) . '</title><style>'
        . 'body{font-family:SolaimanLipi,"Noto Sans Bengali",sans-serif;background:#F5FAF6;color:#1E2620;display:flex;justify-content:center;padding:40px 16px}'
        . '.card{background:#fff;border:1px solid #BFD6C6;border-radius:14px;padding:24px;max-width:420px;width:100%}'
        . 'h1{color:#1F5E3B;font-size:22px;margin:0 0 12px}label{display:block;margin:12px 0 4px}'
        . 'input{width:100%;box-sizing:border-box;padding:10px;border:1px solid #BFD6C6;border-radius:8px;font-size:16px}'
        . 'button{margin-top:16px;width:100%;padding:12px;background:#1F5E3B;color:#fff;border:0;border-radius:8px;font-size:16px;cursor:pointer}'
        . '.err{color:#B3261E}.ok{color:#1F5E3B}a{color:#1F5E3B}</style></head><body><div class="card">'
        . $body . '</div></body></html>';
    exit;
}
