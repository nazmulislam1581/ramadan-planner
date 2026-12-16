<?php
// রমাদান প্ল্যানার API
// সব অনুরোধ: index.php?action=<নাম>, JSON বডি, লগইনের পর X-Auth-Token হেডার।
declare(strict_types=1);
require __DIR__ . '/lib.php';

cors();
$action = (string)($_GET['action'] ?? '');

try {
    switch ($action) {
        case 'register':
            register();
            break;
        case 'login':
            login();
            break;
        case 'logout':
            logout();
            break;
        case 'me':
            out(['profile' => profile_of(require_user())]);
            break;
        case 'profile':
            update_profile();
            break;
        case 'day_get':
            day_get();
            break;
        case 'day_save':
            day_save();
            break;
        case 'days':
            days_all();
            break;
        case 'goals_get':
            goals_get();
            break;
        case 'goals_save':
            goals_save();
            break;
        case 'reset_request':
            reset_request();
            break;
        case 'reset_form':
            reset_form();
            break;
        case 'delete_account':
            delete_account();
            break;
        case 'health':
            db();
            out(['ok' => true]);
            break;
        default:
            fail('অজানা অনুরোধ।', 404);
    }
} catch (Throwable $e) {
    error_log('ramadan-planner api: ' . $e->getMessage());
    fail('সার্ভারে সমস্যা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।', 500);
}

function require_post(): array
{
    if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
        fail('POST অনুরোধ দরকার।', 405);
    }
    return body();
}

function register(): void
{
    $b = require_post();
    $name = str_param($b, 'name', 100);
    $email = norm_email(str_param($b, 'email', 190));
    $pass = is_string($b['password'] ?? null) ? $b['password'] : '';
    if ($name === '') {
        fail('নাম লিখুন।');
    }
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        fail('ইমেইল ঠিকানাটি সঠিক নয়।');
    }
    if (mb_strlen($pass) < 6 || strlen($pass) > 200) {
        fail('পাসওয়ার্ড অন্তত ৬ অক্ষরের হতে হবে।');
    }
    if (count_attempts('register', 'ip', client_ip(), 60) >= 20) {
        fail('অনেকবার চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।', 429);
    }
    record_attempt('register', $email);
    $st = db()->prepare('SELECT id FROM rp_users WHERE email = ?');
    $st->execute([$email]);
    if ($st->fetch()) {
        fail('এই ইমেইল দিয়ে আগেই অ্যাকাউন্ট খোলা আছে। লগইন করুন।', 409);
    }
    $st = db()->prepare('INSERT INTO rp_users (name, email, password_hash, created_at, updated_at) VALUES (?, ?, ?, ?, ?)');
    $st->execute([$name, $email, password_hash($pass, PASSWORD_DEFAULT), now(), now()]);
    $uid = (int)db()->lastInsertId();
    out(['token' => issue_token($uid), 'profile' => profile_of($uid)]);
}

function login(): void
{
    $b = require_post();
    $email = norm_email(str_param($b, 'email', 190));
    $pass = is_string($b['password'] ?? null) ? $b['password'] : '';
    if (count_attempts('login_fail', 'email', $email, 15) >= 8 || count_attempts('login_fail', 'ip', client_ip(), 15) >= 30) {
        fail('অনেকবার ভুল পাসওয়ার্ড দেওয়া হয়েছে। ১৫ মিনিট পর আবার চেষ্টা করুন।', 429);
    }
    $st = db()->prepare('SELECT id, password_hash FROM rp_users WHERE email = ?');
    $st->execute([$email]);
    $u = $st->fetch();
    if (!$u || !password_verify($pass, $u['password_hash'])) {
        record_attempt('login_fail', $email);
        fail('ইমেইল বা পাসওয়ার্ড ভুল হয়েছে।', 401);
    }
    $uid = (int)$u['id'];
    if (password_needs_rehash($u['password_hash'], PASSWORD_DEFAULT)) {
        db()->prepare('UPDATE rp_users SET password_hash = ? WHERE id = ?')->execute([password_hash($pass, PASSWORD_DEFAULT), $uid]);
    }
    out(['token' => issue_token($uid), 'profile' => profile_of($uid)]);
}

function logout(): void
{
    $t = (string)($_SERVER['HTTP_X_AUTH_TOKEN'] ?? '');
    if (preg_match('/^[a-f0-9]{64}$/', $t)) {
        db()->prepare('DELETE FROM rp_tokens WHERE token_hash = ?')->execute([hash('sha256', $t)]);
    }
    out(['ok' => true]);
}

function update_profile(): void
{
    $uid = require_user();
    $b = require_post();
    if (array_key_exists('name', $b)) {
        $name = str_param($b, 'name', 100);
        if ($name === '') {
            fail('নাম লিখুন।');
        }
        db()->prepare('UPDATE rp_users SET name = ?, updated_at = ? WHERE id = ?')->execute([$name, now(), $uid]);
    }
    if (array_key_exists('ramadanStart', $b)) {
        $d = $b['ramadanStart'];
        if ($d !== null) {
            if (!is_string($d) || !preg_match('/^\d{4}-\d{2}-\d{2}$/', $d) || !checkdate((int)substr($d, 5, 2), (int)substr($d, 8, 2), (int)substr($d, 0, 4))) {
                fail('তারিখটি সঠিক নয়।');
            }
        }
        db()->prepare('UPDATE rp_users SET ramadan_start = ?, updated_at = ? WHERE id = ?')->execute([$d, now(), $uid]);
    }
    out(['profile' => profile_of($uid)]);
}

function day_param(array $src): int
{
    $d = $src['day'] ?? null;
    $d = is_numeric($d) ? (int)$d : 0;
    if ($d < 1 || $d > 30) {
        fail('দিনের নম্বর ১ থেকে ৩০ এর মধ্যে হতে হবে।');
    }
    return $d;
}

function day_get(): void
{
    $uid = require_user();
    $day = day_param($_GET);
    $st = db()->prepare('SELECT data FROM rp_days WHERE user_id = ? AND day = ?');
    $st->execute([$uid, $day]);
    $row = $st->fetch();
    out(['day' => $day, 'data' => $row ? decode_doc($row['data']) : null]);
}

function day_save(): void
{
    $uid = require_user();
    $b = require_post();
    $day = day_param($b);
    $json = encode_doc($b['data'] ?? null);
    $st = db()->prepare('INSERT INTO rp_days (user_id, day, data, updated_at) VALUES (?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE data = VALUES(data), updated_at = VALUES(updated_at)');
    $st->execute([$uid, $day, $json, now()]);
    out(['ok' => true]);
}

function days_all(): void
{
    $uid = require_user();
    $st = db()->prepare('SELECT day, data FROM rp_days WHERE user_id = ? ORDER BY day');
    $st->execute([$uid]);
    $days = [];
    foreach ($st->fetchAll() as $r) {
        $days[(string)$r['day']] = decode_doc($r['data']);
    }
    out(['days' => (object)$days]);
}

function goals_get(): void
{
    $uid = require_user();
    $st = db()->prepare('SELECT data FROM rp_goals WHERE user_id = ?');
    $st->execute([$uid]);
    $row = $st->fetch();
    out(['data' => $row ? decode_doc($row['data']) : null]);
}

function goals_save(): void
{
    $uid = require_user();
    $b = require_post();
    $json = encode_doc($b['data'] ?? null);
    $st = db()->prepare('INSERT INTO rp_goals (user_id, data, updated_at) VALUES (?, ?, ?)
        ON DUPLICATE KEY UPDATE data = VALUES(data), updated_at = VALUES(updated_at)');
    $st->execute([$uid, $json, now()]);
    out(['ok' => true]);
}

function reset_link_base(): string
{
    $host = (string)($_SERVER['HTTP_HOST'] ?? 'batscompany.com');
    if (!preg_match('/^[A-Za-z0-9.\-]+(:\d+)?$/', $host)) {
        $host = 'batscompany.com';
    }
    $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') || ($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https';
    $dir = rtrim(str_replace('\\', '/', dirname((string)($_SERVER['SCRIPT_NAME'] ?? '/api/index.php'))), '/');
    return ($https ? 'https' : 'http') . '://' . $host . $dir . '/index.php';
}

function reset_request(): void
{
    $b = require_post();
    $email = norm_email(str_param($b, 'email', 190));
    $msg = 'এই ইমেইলে অ্যাকাউন্ট থাকলে পাসওয়ার্ড রিসেটের লিংক পাঠানো হয়েছে। Spam ফোল্ডারও দেখুন।';
    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        fail('ইমেইল ঠিকানাটি সঠিক নয়।');
    }
    if (count_attempts('reset', 'ip', client_ip(), 60) >= 10 || count_attempts('reset', 'email', $email, 60) >= 3) {
        out(['ok' => true, 'message' => $msg]);
    }
    record_attempt('reset', $email);
    $st = db()->prepare('SELECT id FROM rp_users WHERE email = ?');
    $st->execute([$email]);
    $u = $st->fetch();
    if ($u) {
        $t = new_token();
        db()->prepare('INSERT INTO rp_resets (token_hash, user_id, expires_at) VALUES (?, ?, ?)')
            ->execute([hash('sha256', $t), (int)$u['id'], gmdate('Y-m-d H:i:s', time() + 3600)]);
        $link = reset_link_base() . '?action=reset_form&t=' . $t;
        $host = preg_replace('/:\d+$/', '', (string)parse_url($link, PHP_URL_HOST));
        $subject = '=?UTF-8?B?' . base64_encode('রমাদান প্ল্যানার: পাসওয়ার্ড রিসেট') . '?=';
        $text = "আসসালামু আলাইকুম,\r\n\r\nআপনার রমাদান প্ল্যানার অ্যাকাউন্টের পাসওয়ার্ড রিসেট করতে নিচের লিংকে যান (১ ঘণ্টা কাজ করবে):\r\n\r\n"
            . $link . "\r\n\r\nআপনি এই অনুরোধ না করে থাকলে ইমেইলটি উপেক্ষা করুন।";
        $headers = "From: Ramadan Planner <noreply@{$host}>\r\nMIME-Version: 1.0\r\nContent-Type: text/plain; charset=UTF-8\r\nContent-Transfer-Encoding: 8bit";
        @mail($email, $subject, $text, $headers);
    }
    out(['ok' => true, 'message' => $msg]);
}

function reset_form(): void
{
    $t = (string)($_GET['t'] ?? $_POST['t'] ?? '');
    $valid = false;
    $uid = 0;
    if (preg_match('/^[a-f0-9]{64}$/', $t)) {
        $st = db()->prepare('SELECT user_id FROM rp_resets WHERE token_hash = ? AND expires_at > ?');
        $st->execute([hash('sha256', $t), now()]);
        $row = $st->fetch();
        if ($row) {
            $valid = true;
            $uid = (int)$row['user_id'];
        }
    }
    $app = '../';
    if (!$valid) {
        html_page('লিংকের মেয়াদ নেই', '<h1>লিংকটি কাজ করছে না</h1><p>লিংকের মেয়াদ শেষ হয়ে গেছে বা আগেই ব্যবহার করা হয়েছে। অ্যাপ থেকে আবার "পাসওয়ার্ড ভুলে গেছেন?" চাপুন।</p><p><a href="' . $app . '">অ্যাপে ফিরে যান</a></p>');
    }
    $error = '';
    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
        $p1 = (string)($_POST['p1'] ?? '');
        $p2 = (string)($_POST['p2'] ?? '');
        if (mb_strlen($p1) < 6 || strlen($p1) > 200) {
            $error = 'পাসওয়ার্ড অন্তত ৬ অক্ষরের হতে হবে।';
        } elseif ($p1 !== $p2) {
            $error = 'দুটি পাসওয়ার্ড মেলেনি।';
        } else {
            $pdo = db();
            $pdo->beginTransaction();
            $pdo->prepare('UPDATE rp_users SET password_hash = ?, updated_at = ? WHERE id = ?')->execute([password_hash($p1, PASSWORD_DEFAULT), now(), $uid]);
            $pdo->prepare('DELETE FROM rp_resets WHERE user_id = ?')->execute([$uid]);
            $pdo->prepare('DELETE FROM rp_tokens WHERE user_id = ?')->execute([$uid]);
            $pdo->commit();
            html_page('পাসওয়ার্ড বদলানো হয়েছে', '<h1>পাসওয়ার্ড বদলানো হয়েছে</h1><p class="ok">এখন নতুন পাসওয়ার্ড দিয়ে লগইন করুন।</p><p><a href="' . $app . '">অ্যাপ খুলুন</a></p>');
        }
    }
    $form = '<h1>নতুন পাসওয়ার্ড দিন</h1>'
        . ($error ? '<p class="err">' . htmlspecialchars($error) . '</p>' : '')
        . '<form method="post" action="?action=reset_form"><input type="hidden" name="t" value="' . htmlspecialchars($t) . '">'
        . '<label for="p1">নতুন পাসওয়ার্ড</label><input id="p1" name="p1" type="password" minlength="6" required autocomplete="new-password">'
        . '<label for="p2">আবার লিখুন</label><input id="p2" name="p2" type="password" minlength="6" required autocomplete="new-password">'
        . '<button type="submit">পাসওয়ার্ড বদলান</button></form>';
    html_page('নতুন পাসওয়ার্ড', $form);
}

function delete_account(): void
{
    $uid = require_user();
    $b = require_post();
    $pass = is_string($b['password'] ?? null) ? $b['password'] : '';
    $st = db()->prepare('SELECT password_hash FROM rp_users WHERE id = ?');
    $st->execute([$uid]);
    $u = $st->fetch();
    if (!$u || !password_verify($pass, $u['password_hash'])) {
        fail('পাসওয়ার্ড ভুল হয়েছে।', 403);
    }
    $pdo = db();
    $pdo->beginTransaction();
    foreach (['rp_days', 'rp_goals', 'rp_tokens', 'rp_resets'] as $t) {
        $pdo->prepare("DELETE FROM $t WHERE user_id = ?")->execute([$uid]);
    }
    $pdo->prepare('DELETE FROM rp_users WHERE id = ?')->execute([$uid]);
    $pdo->commit();
    out(['ok' => true]);
}
