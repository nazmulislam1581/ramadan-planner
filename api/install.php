<?php
// ডেইলি প্ল্যানার - একবারের ডেটাবেস সেটআপ
// cPanel > MySQL Databases এ একটি ডেটাবেস ও ইউজার খুলে, ইউজারকে ডেটাবেসে ALL PRIVILEGES দিন।
// তারপর ব্রাউজারে এই পাতা খুলে তথ্যগুলো দিন। সেটআপ শেষ হলে এই পাতা আর কিছু বদলাতে পারে না।
declare(strict_types=1);
require __DIR__ . '/lib.php';

if (is_file(config_path())) {
    try {
        create_schema(db()); // নতুন সংস্করণে টেবিল যোগ হলে তৈরি করে নেয়
        html_page('সেটআপ সম্পন্ন', '<h1>সেটআপ আগেই সম্পন্ন হয়েছে</h1><p class="ok">ডেটাবেস সংযোগ ঠিক আছে। অ্যাপ ব্যবহার করতে পারেন।</p><p><a href="../">অ্যাপ খুলুন</a></p>');
    } catch (Throwable $e) {
        error_log('ramadan-planner install: ' . $e->getMessage());
        html_page('সমস্যা', '<h1>ডেটাবেসে সংযোগ হচ্ছে না</h1><p class="err">api/config.php ফাইলের তথ্য আর cPanel এর ডেটাবেস মিলিয়ে দেখুন। নতুন করে সেটআপ করতে File Manager থেকে api/config.php মুছে এই পাতা আবার খুলুন।</p>');
    }
}

$error = '';
$vals = ['name' => '', 'user' => ''];
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $name = trim((string)($_POST['name'] ?? ''));
    $user = trim((string)($_POST['user'] ?? ''));
    $pass = (string)($_POST['pass'] ?? '');
    $vals = ['name' => $name, 'user' => $user];
    if (!preg_match('/^[A-Za-z0-9_]{1,64}$/', $name) || !preg_match('/^[A-Za-z0-9_]{1,64}$/', $user)) {
        $error = 'ডেটাবেস ও ইউজারের নামে শুধু ইংরেজি অক্ষর, সংখ্যা আর _ থাকতে পারে (যেমন cpanelইউজার_dailyplanner)।';
    } else {
        try {
            // নিরাপত্তার জন্য শুধু এই সার্ভারের নিজের MySQL (localhost) ব্যবহার করা যায়
            $pdo = connect('localhost', $name, $user, $pass);
            create_schema($pdo);
            $cfg = "<?php\n// সেটআপ পাতা থেকে তৈরি। এই ফাইল কাউকে দেখাবেন না।\nreturn " . var_export(['host' => 'localhost', 'name' => $name, 'user' => $user, 'pass' => $pass], true) . ";\n";
            if (@file_put_contents(config_path(), $cfg, LOCK_EX) === false) {
                $error = 'api ফোল্ডারে config.php লেখা যায়নি। File Manager থেকে api ফোল্ডারের permission 755 করে আবার চেষ্টা করুন।';
            } else {
                @chmod(config_path(), 0640);
                html_page('সেটআপ সম্পন্ন', '<h1>সেটআপ সম্পন্ন হয়েছে</h1><p class="ok">ডেটাবেসে টেবিলগুলো তৈরি হয়েছে। এখন অ্যাপে গিয়ে অ্যাকাউন্ট খুলুন।</p><p><a href="../">অ্যাপ খুলুন</a></p>');
            }
        } catch (Throwable $e) {
            error_log('ramadan-planner install: ' . $e->getMessage());
            $error = 'ডেটাবেসে সংযোগ করা যায়নি। ডেটাবেসের নাম, ইউজার আর পাসওয়ার্ড মিলিয়ে দেখুন, আর ইউজারকে ডেটাবেসে ALL PRIVILEGES দেওয়া আছে কিনা দেখুন।';
        }
    }
}

$h = fn($s) => htmlspecialchars((string)$s);
html_page('ডেইলি প্ল্যানার সেটআপ', '<h1>ডেটাবেস সেটআপ</h1>'
    . '<p>cPanel &gt; MySQL Databases এ যে ডেটাবেস আর ইউজার খুলেছেন, তার তথ্য দিন। পুরো নাম দিন (সাধারণত cPanel ইউজারনেম_ দিয়ে শুরু হয়)।</p>'
    . ($error ? '<p class="err">' . $h($error) . '</p>' : '')
    . '<form method="post">'
    . '<label for="name">ডেটাবেসের নাম</label><input id="name" name="name" required value="' . $h($vals['name']) . '" placeholder="cpaneluser_dailyplanner" autocomplete="off">'
    . '<label for="user">ডেটাবেস ইউজার</label><input id="user" name="user" required value="' . $h($vals['user']) . '" placeholder="cpaneluser_dailyplanner" autocomplete="off">'
    . '<label for="pass">ডেটাবেস ইউজারের পাসওয়ার্ড</label><input id="pass" name="pass" type="password" required autocomplete="new-password">'
    . '<button type="submit">সেটআপ করুন</button></form>');
