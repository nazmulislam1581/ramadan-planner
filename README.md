# প্রোডাক্টিভ রমাদান প্ল্যানার (Web App)

প্রোডাক্টিভ রমাদান প্ল্যানারের অনলাইন সংস্করণ। **Flutter Web + Firebase** দিয়ে বানানো, আর Firebase-এর **ফ্রি (Spark) প্ল্যানেই** চলে।

- যে কেউ **ইমেইল দিয়ে অ্যাকাউন্ট খুলে** নিজের প্ল্যানার ব্যবহার করতে পারবে। প্রত্যেকের ডেটা আলাদা থাকে, একজন আরেকজনেরটা দেখতে পারে না।
- **আজ:** দিনের আয়াত, দোয়া আর হাদিস দেখা যায়। পাশাপাশি রোজা, চ্যালেঞ্জ, সালাত (ফরজ/সুন্নাত/জামাত), নফল, কুরআন তিলাওয়াত, ১২টি আমল আর কৃতজ্ঞতার নোট পূরণ করা যায়। সবকিছু নিজে থেকেই সংরক্ষণ হয়।
- **৩০ দিন:** ক্যালেন্ডারে প্রতিটি দিন কতটা পূর্ণ হয়েছে, তা রঙে দেখা যায়। যেকোনো দিনে ক্লিক করে সেই দিনের পাতা খোলা যায়।
- **অগ্রগতি:** রোজার সংখ্যা, টানা কত দিন ৫ ওয়াক্ত ফরজ হয়েছে, কুরআন খতমের হিসাব, প্রতিদিনের পূর্ণতার চার্ট, আর সালাত ও আমলের শতকরা হার।
- **লক্ষ্য:** লক্ষ্য লেখা, ৩০ পারা খতম ট্র্যাকার, দোয়ার তালিকা, আর "রমাদান শেষে" অংশ (শাওয়ালের ৬ রোজাসহ)।
- **প্রোফাইল:** নাম আর প্রথম রোজার তারিখ দেওয়ার জায়গা। এই তারিখ থেকেই "আজ" ট্যাব বুঝে নেয় আজ কততম রমাদান।

---

## ১. Firebase সেটআপ (একবারই করতে হবে)

1. <https://console.firebase.google.com> এ গিয়ে **Add project** চাপুন। নাম দিন `ramadan-planner`। Analytics লাগবে না।
2. **Build > Authentication > Get started > Sign-in method** এ গিয়ে **Email/Password** চালু করুন।
3. **Build > Firestore Database > Create database** এ যান। Location দিন `asia-south1`, আর **production mode** বেছে নিন।
4. **Firestore > Rules** ট্যাবে এই repo-র [`firestore.rules`](firestore.rules) ফাইলের পুরো লেখা পেস্ট করে **Publish** চাপুন।
5. **Project settings > Your apps > Web (`</>`)** এ গিয়ে একটা web app রেজিস্টার করুন। যে `firebaseConfig` দেখাবে, তার মানগুলো [`lib/firebase_options.dart`](lib/firebase_options.dart) ফাইলে বসান।
6. **Authentication > Settings > Authorized domains** এ **`naaj.com.bd`** যোগ করুন। এটা না করলে সাইটে লগইন কাজ করবে না।

## ২. অনলাইনে চালু করা

### GitHub Pages (চালু আছে)
`main` ব্রাঞ্চে push করলেই অ্যাপ বিল্ড হয়ে প্রকাশ হয়: <https://nazmulislam1581.github.io/ramadan-planner/>
(একবারের সেটআপ: repo Settings > Pages > Source = **GitHub Actions**। Firebase এর Authorized domains এ `nazmulislam1581.github.io` যোগ করা আছে।)

### ঐচ্ছিক: naaj.com.bd/ramadan এ চালু করা (cPanel)

`main` ব্রাঞ্চে কোড push করলেই GitHub Actions নিজে থেকে অ্যাপ বিল্ড ও টেস্ট করে। অ্যাপটা `/ramadan/` ঠিকানার জন্য বিল্ড হয়।

### অটোমেটিক (FTP দিয়ে)
1. cPanel-এর **FTP Accounts** থেকে একটা FTP অ্যাকাউন্ট নিন বা নতুন খুলুন।
2. GitHub repo-তে যান: **Settings > Secrets and variables > Actions > Secrets**। সেখানে এই তিনটি secret যোগ করুন:
   - `FTP_SERVER`: যেমন `ftp.naaj.com.bd`
   - `FTP_USERNAME`: FTP ইউজারনেম
   - `FTP_PASSWORD`: FTP পাসওয়ার্ড
3. কিছু জিনিস দরকার হলে **Variables** ট্যাবে বদলানো যায়:
   - `FTP_SERVER_DIR`: ফাইল কোন ফোল্ডারে যাবে। ডিফল্ট `public_html/ramadan/`। FTP অ্যাকাউন্টটা যদি সরাসরি `public_html`-এর ভেতরে খোলে, তাহলে এখানে `ramadan/` দিন।
   - `FTP_PROTOCOL`: ডিফল্ট `ftps`। কাজ না করলে `ftp` দিন।
   - `BASE_HREF`: ডিফল্ট `/ramadan/`। অন্য ঠিকানায় চালাতে চাইলে এটা বদলান।
4. **Actions > Build and deploy > Run workflow** চাপুন। কাজ শেষ হলে সাইট পাওয়া যাবে: <https://naaj.com.bd/ramadan/>

### হাতে করে
1. **Actions** এ গিয়ে সর্বশেষ সফল run খুলুন। **Artifacts** থেকে `ramadan-web` zip ডাউনলোড করুন।
2. cPanel **File Manager** এ `public_html/ramadan` ফোল্ডার খুলে zip আপলোড করুন, তারপর **Extract** করুন।
   `.htaccess` ফাইলও থাকতে হবে। এটা দেখতে File Manager-এর Settings থেকে "Show Hidden Files" চালু করুন।

## ৩. ডেটা কোথায় থাকে (Firestore)

```
users/{uid}               নাম, ইমেইল, প্রথম রোজার তারিখ
users/{uid}/days/01..30   প্রতিদিনের পাতা (সালাত, নফল, কুরআন, আমল, রোজা, চ্যালেঞ্জ, নোট)
users/{uid}/meta/goals    লক্ষ্য, পারা খতম, দোয়ার তালিকা, রমাদান শেষের অংশ
```
`firestore.rules` অনুযায়ী প্রত্যেক ইউজার শুধু নিজের `users/{uid}` পড়তে ও লিখতে পারে।

প্রতিদিনের আয়াত, দোয়া, হাদিস আর চ্যালেঞ্জ রাখা আছে [`assets/content.json`](assets/content.json) ফাইলে।

## ৪. নিজের কম্পিউটারে চালানো

```
flutter pub get
flutter run -d chrome
flutter test
```

## ফন্ট

বাংলার জন্য SolaimanLipi আর আরবির জন্য Amiri ফন্ট `assets/fonts` ফোল্ডারে আছে। Amiri ফন্ট SIL Open Font License-এর আওতায়। লাইসেন্স ফাইলগুলো একই ফোল্ডারে রাখা আছে।
