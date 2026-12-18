# Technotopia

> Permainan simulasi pengelolaan sumber daya dan pengelolaan risiko.

Pada permainan ini, pemain akan berperan sebagai sebuah organisasi **Keeper** di kota yang perekonomiannya digerakkan oleh perusahaan-perusahaan teknologi. Setiap perusahaan memiliki satu informasi rahasia (*Secret*) yang perlu dilindungi dari kelompok kriminal siber.

Pemain bersaing dengan dua Keeper yang dikendalikan sistem, **Altos** dan **Prion**, untuk mendapatkan kontrak perlindungan Secret. Pemain harus menentukan harga layanan, mengelola pendapatan dan biaya, meningkatkan kapasitas organisasi, serta mempertimbangkan risiko dari tindakan ilegal. Permainan berlangsung hingga salah satu kondisi akhir tercapai atau maksimal 20 putaran.

---

## Daftar Isi

- [Gambaran Permainan](#gambaran-permainan)
- [Alur Permainan](#alur-permainan)
- [Aturan dan Mekanisme Penting](#aturan-dan-mekanisme-penting)
- [Glosarium](#glosarium)
- [Teknologi](#teknologi)
- [Menjalankan Proyek untuk Pengembangan](#menjalankan-proyek-untuk-pengembangan)
- [Menggunakan Versi Rilis Android](#menggunakan-versi-rilis-android)
- [Struktur Proyek](#struktur-proyek)

---

## Gambaran Permainan

### Tujuan

Menjadi Keeper yang paling berhasil bertahan dan mengelola sumber daya di tengah persaingan. Keputusan pemain memengaruhi jumlah Secret yang dikelola, pendapatan, Reputation, kapasitas, dan kemungkinan organisasi mengalami kebangkrutan.

### Entitas utama

| Entitas | Peran |
|---|---|
| **Player** | Keeper yang dikendalikan pemain. |
| **Altos** | Keeper NPC yang mengutamakan optimasi keuntungan dan menjaga cadangan keuangan. |
| **Prion** | Keeper NPC yang lebih agresif dalam merebut pasar dan meningkatkan kapasitas. |
| **Company** | Perusahaan yang menghasilkan Coin dan menawarkan satu Secret untuk dikelola Keeper. |
| **Threats** | Kelompok kriminal siber yang menjadi ancaman kebocoran Secret. |

### Kondisi awal

| Komponen | Kondisi awal |
|---|---:|
| Perusahaan | 8 |
| Keeper | 3 |
| Coin setiap perusahaan | 500 |
| Coin setiap Keeper | 500 |
| Kapasitas setiap Keeper | 3 Secret |
| Infrastructure Level | 1 |
| Reputation | 0 |
| Jumlah putaran maksimum | 20 |

Permainan menggunakan tiga kategori perusahaan. Pendapatan setiap perusahaan diacak satu kali pada setiap putaran selama perusahaan tersebut masih aktif.

| Kategori perusahaan | Jumlah | Pendapatan per putaran |
|---|---:|---:|
| Small | 3 | 25–32 Coin |
| Medium | 3 | 35–45 Coin |
| Large | 2 | 55–70 Coin |

Dengan seluruh perusahaan masih aktif, produksi kota berada pada rentang **290–371 Coin per putaran**. Nilai aktual berubah mengikuti hasil pengacakan masing-masing perusahaan.

---

## Alur Permainan

1. **Membuka aplikasi dan masuk/daftar akun**
   - Aplikasi menampilkan splash screen, kemudian layar masuk.
   - Masukkan email dan kata sandi.
   - Jika email belum terdaftar, aplikasi meminta nama Keeper untuk membuat akun baru.
   - Nama Keeper harus terdiri atas 3–20 karakter dan tidak boleh menggunakan nama NPC `Altos` atau `Prion`.
   - Kata sandi harus terdiri atas 6–20 karakter.

2. **Melihat overview permainan**
   - Setelah autentikasi, pemain masuk ke layar overview.
   - Layar ini memperlihatkan kondisi awal atau progres permainan yang tersimpan, termasuk Keeper dan kondisi kota.
   - Pemain dapat memulai permainan baru, melanjutkan progres, atau membuka statistik.

3. **Menjalani sesi persiapan**
   - Atur harga pengelolaan Secret yang akan ditawarkan kepada perusahaan.
   - Pemain dapat meningkatkan infrastruktur jika Coin mencukupi dan belum melakukan upgrade pada putaran tersebut.
   - Pemain juga dapat menjual satu Secret secara ilegal jika sedang mengelola setidaknya satu Secret dan belum melakukan tindakan tersebut pada putaran yang sama.
   - Tekan tombol untuk memulai pemrosesan putaran.

4. **Sistem memproses putaran**
   - Perusahaan aktif memperoleh pendapatan Coin.
   - Perusahaan membayar Keeper sesuai kontrak yang berlaku dan kemampuan membayarnya.
   - Keeper membayar biaya operasional.
   - Sistem memeriksa risiko kebocoran setiap Secret.
   - Reputation, kompensasi, saldo, dan status perusahaan maupun Keeper diperbarui.

5. **Meninjau hasil putaran**
   - Layar hasil menampilkan ringkasan pendapatan, pengeluaran, biaya operasional, kompensasi, kebocoran, serta kondisi kota dan Keeper.
   - Sistem juga menampilkan tawaran Secret yang dapat diterima pemain untuk putaran berikutnya.

6. **Menentukan jumlah Secret**
   - Pemain memilih **jumlah** tawaran Secret yang ingin diterima.
   - Tawaran yang tidak diterima akan dialihkan kepada Keeper lain apabila masih memenuhi ketentuan pemilihan dan kapasitas.
   - Lanjutkan ke putaran berikutnya.

7. **Mengulangi siklus atau mengakhiri permainan**
   - Siklus persiapan, pemrosesan, dan peninjauan hasil berlangsung hingga permainan berakhir.
   - Permainan berakhir ketika hanya satu Keeper tersisa, seluruh Keeper tereliminasi, tidak ada perusahaan tersisa, pemain tereliminasi, atau putaran maksimum tercapai.

### Timer sesi

- Putaran pertama tidak menggunakan timer, baik pada sesi persiapan maupun sesi hasil.
- Mulai putaran kedua, sesi persiapan dan sesi hasil masing-masing memiliki batas waktu **20 detik**.
- Timer mulai berjalan setelah layar sesi siap ditampilkan.
- Ketika aplikasi berpindah ke latar belakang, timer dijeda dan sisa waktunya disimpan untuk dilanjutkan.
- Jika timer sesi persiapan habis, harga terakhir yang telah dimasukkan digunakan. Upgrade dan penjualan ilegal tidak dijalankan secara otomatis.
- Jika timer sesi hasil habis, jumlah Secret terakhir yang dipilih pemain digunakan.

---

## Aturan dan Mekanisme Penting

Bagian ini merangkum rumus dan parameter yang diterapkan oleh kode permainan saat ini.

### 1. Harga pengelolaan Secret

Harga awal setiap Keeper:

| Keeper | Harga awal |
|---|---:|
| Player | 30 Coin |
| Altos | 30 Coin |
| Prion | 25 Coin |

- Perubahan harga dilakukan dengan kelipatan 5 Coin.
- Batas minimum harga dalam implementasi adalah **0 Coin**.
- Kode saat ini tidak menetapkan batas maksimum harga.
- Harga berlaku untuk setiap Secret yang dikelola Keeper pada putaran tersebut.

### 2. Pemilihan Keeper oleh perusahaan

Perusahaan menilai Keeper berdasarkan Reputation dan harga layanan.

\[
A = R - \frac{P}{5}
\]

Keterangan:

- \(A\): nilai daya tarik Keeper.
- \(R\): Reputation Keeper.
- \(P\): harga pengelolaan Secret.

Pada pemilihan normal, perusahaan memilih Keeper dengan nilai daya tarik tertinggi yang masih dapat dibayar. Pembayaran normal mensyaratkan harga tidak melebihi pendapatan perusahaan pada putaran itu dan tidak melebihi saldo perusahaan setelah pendapatan ditambahkan.

Jika tidak ada Keeper yang dapat dipilih secara normal dan risiko Secret tidak terlindungi telah mencapai minimal **40%**, perusahaan dapat memilih Keeper termurah yang masih dapat dibayar menggunakan saldo. Dalam kondisi darurat ini, Reputation tidak menjadi prioritas. Jika terdapat harga termurah yang sama, sistem memilih salah satunya secara acak.

### 3. Pendapatan dan biaya operasional Keeper

Pendapatan kontrak Keeper berasal dari pembayaran perusahaan untuk setiap Secret yang dikelola.

Biaya operasional setiap putaran:

\[
O = 30 + (15 \times S)
\]

Keterangan:

- \(O\): biaya operasional.
- \(S\): jumlah Secret yang dikelola pada putaran tersebut.

Artinya, Keeper selalu memiliki biaya dasar 30 Coin, ditambah 15 Coin untuk setiap Secret yang dikelola. Biaya dasar tetap berlaku meskipun Keeper tidak memperoleh Secret.

Biaya operasional dibayar dari saldo Keeper. Jika saldo tidak mencukupi, saldo yang tersedia digunakan seluruhnya. Keeper yang saldonya habis berhenti beroperasi.

### 4. Reputation

- Keeper memperoleh **+1 Reputation** untuk setiap Secret yang berhasil dilindungi selama satu putaran.
- Secret yang bocor tidak memberikan tambahan Reputation.
- Upgrade infrastruktur memberikan bonus Reputation sesuai level tujuan upgrade.
- Kebocoran Secret yang sedang dikelola mengurangi Reputation Keeper berdasarkan rumus penalti kebocoran.

### 5. Peningkatan infrastruktur

Upgrade meningkatkan kapasitas maksimum Secret yang dapat dikelola sekaligus memberikan bonus Reputation.

| Level tujuan | Kapasitas Secret | Biaya upgrade | Bonus Reputation |
|---:|---:|---:|---:|
| 1 | 3 | — | — |
| 2 | 4 | 350 Coin | +2 |
| 3 | 5 | 450 Coin | +2 |
| 4 | 6 | 600 Coin | +3 |
| 5 | 7 | 800 Coin | +3 |
| 6 | 8 | 1.000 Coin | +5 |

Ketentuan:

- Maksimal satu upgrade pada setiap putaran.
- Upgrade hanya dapat dilakukan jika Keeper masih aktif dan saldo mencukupi.
- Biaya dibayar langsung dari saldo Keeper.
- Upgrade tidak menambah biaya operasional tetap maupun biaya pemeliharaan per Secret.

### 6. Penjualan Secret secara ilegal

Keeper dapat melakukan maksimal **satu tindakan penjualan ilegal per putaran**, dengan syarat masih mengelola setidaknya satu Secret.

Imbalan dihitung berdasarkan kontrak Secret yang memberikan imbalan tertinggi:

\[
B = 2P + \left\lfloor \frac{C}{10} \right\rfloor
\]

Keterangan:

- \(B\): imbalan penjualan ilegal.
- \(P\): harga kontrak Secret yang dipilih sistem.
- \(C\): saldo perusahaan setelah pendapatan putaran ditambahkan dan sebelum pembayaran kontrak.
- \(\lfloor \ \rfloor\): pembulatan ke bawah.

Imbalan menambah saldo dan pendapatan Keeper. Namun, setiap tindakan ilegal meningkatkan risiko kebocoran permanen yang berlaku terhadap seluruh Secret yang sedang dikelola Keeper tersebut.

| Total tindakan ilegal Keeper | Risiko kebocoran |
|---:|---:|
| 0 | 0% |
| 1 | 2% |
| 2 | 4% |
| 3 | 8% |
| 4 | 16% |
| 5 | 32% |
| 6 | 64% |
| 7 atau lebih | 80% |

Risiko baru langsung berlaku pada pemeriksaan kebocoran putaran ketika tindakan ilegal dilakukan.

### 7. Risiko Secret tidak terlindungi

Secret yang tidak memperoleh Keeper memiliki risiko kebocoran yang meningkat setiap putaran berturut-turut tanpa perlindungan.

| Putaran berturut-turut tanpa perlindungan | Risiko kebocoran |
|---:|---:|
| 1 | 10% |
| 2 | 20% |
| 3 | 40% |
| 4 | 80% |
| 5 atau lebih | 100% |

Jika Secret kembali memperoleh perlindungan, penghitung putaran tanpa perlindungan direset. Risiko ini terpisah dari risiko akibat tindakan ilegal Keeper.

### 8. Kebocoran Secret dan kompensasi

Pada akhir putaran, setiap Secret diperiksa secara acak dan independen menggunakan risiko yang berlaku.

- Jika Secret tidak terlindungi bocor, perusahaan pemiliknya berhenti beroperasi.
- Jika Secret yang sedang dikelola Keeper bocor, perusahaan berhenti beroperasi dan Keeper menerima penalti berupa pembayaran kompensasi serta pengurangan Reputation.
- Sisa Coin perusahaan yang berhenti beroperasi tidak lagi masuk ke perhitungan ekonomi aktif kota.

Kompensasi kebocoran:

\[
G = P \times \left(5 + \left\lfloor \frac{t-1}{4} \right\rfloor\right)
\]

Pengali kompensasi berdasarkan putaran:

| Putaran | Pengali harga |
|---|---:|
| 1–4 | 5 kali |
| 5–8 | 6 kali |
| 9–12 | 7 kali |
| 13–16 | 8 kali |
| 17–20 | 9 kali |

Pengurangan Reputation:

\[
L = 2 + \left\lfloor \frac{P}{25} \right\rfloor
+ \left\lfloor \frac{t-1}{5} \right\rfloor
\]

Keterangan:

- \(G\): kompensasi yang harus dibayar Keeper.
- \(L\): pengurangan Reputation.
- \(P\): harga kontrak Secret yang bocor.
- \(t\): nomor putaran saat kebocoran terjadi.

Jika saldo Keeper tidak cukup untuk membayar kompensasi, seluruh saldo yang tersedia digunakan. Kekurangan pembayaran tidak menjadi utang dan Keeper berhenti beroperasi.

### 9. Strategi Keeper NPC

Altos dan Prion menggunakan strategi berbasis aturan (*rule-based*), bukan model AI generatif atau layanan AI eksternal.

**Altos — Strategic Profit Optimizer**
- Menurunkan harga 5 Coin jika pemanfaatan kapasitas di bawah 50% selama dua putaran.
- Menaikkan harga 5 Coin jika kapasitas penuh selama dua putaran dan masih ada permintaan.
- Mempertimbangkan upgrade setelah pemanfaatan kapasitas minimal 75% selama dua putaran.
- Menjaga cadangan minimal 150 Coin setelah upgrade.
- Mempertimbangkan penjualan ilegal ketika kondisi keuangan tertekan dan imbalannya memadai.

**Prion — Aggressive Market Competitor**
- Jika mengelola kurang dari dua Secret, menurunkan harga 5 Coin hingga minimum 20 Coin.
- Menaikkan harga 5 Coin jika kapasitas penuh dan masih ada permintaan.
- Memprioritaskan upgrade ketika kapasitas penuh dan saldo memungkinkan, dengan cadangan minimal 100 Coin setelah pembayaran.
- Mempertimbangkan penjualan ilegal secara oportunistis.

Kedua NPC tetap mengikuti aturan kapasitas, pembayaran, biaya, dan risiko permainan.

### 10. Kondisi akhir permainan

Permainan dapat berakhir karena:

1. **Last Keeper Standing** — hanya satu Keeper yang masih aktif; Keeper tersebut menjadi pemenang.
2. **All Keepers Eliminated** — tidak ada Keeper yang tersisa; seluruh Keeper kalah.
3. **Economic Collapse** — seluruh perusahaan berhenti beroperasi.
4. **Player Keeper Stopped** — Keeper pemain berhenti beroperasi sehingga permainan pemain berakhir.
5. **Maximum Rounds Reached** — permainan mencapai putaran ke-20. Peringkat ditentukan berdasarkan Reputation tertinggi, kemudian jumlah Coin jika Reputation sama.

---

## Glosarium

| Istilah | Pengertian |
|---|---|
| **Keeper** | Organisasi yang menawarkan layanan pengelolaan dan perlindungan Secret perusahaan. |
| **Player** | Keeper yang dikendalikan oleh pemain. |
| **Altos** | NPC dengan strategi optimasi keuntungan dan pengelolaan cadangan keuangan. |
| **Prion** | NPC dengan strategi agresif untuk merebut pasar dan meningkatkan kapasitas. |
| **Perusahaan** | Perusahaan teknologi yang menghasilkan Coin dan memiliki satu Secret. |
| **Secret** | Informasi rahasia milik perusahaan yang harus dilindungi Keeper. |
| **Koin** | Mata uang dalam permainan untuk transaksi, biaya operasional, dan upgrade. |
| **Reputasi** | Nilai reputasi Keeper yang memengaruhi daya tariknya bagi perusahaan. |
| **Kapasitas** | Jumlah maksimum Secret yang dapat dikelola Keeper pada satu putaran. |
| **Harga Pengelolaan** | Harga yang diminta Keeper untuk mengelola satu Secret. |
| **Biaya Operasional** | Biaya operasional Keeper, dihitung dari biaya dasar dan jumlah Secret yang dikelola. |
| **Penjualan Ilegal** | Tindakan menjual Secret secara ilegal untuk memperoleh Coin tambahan dengan konsekuensi peningkatan risiko kebocoran. |
| **Kebocoran** | Peristiwa ketika Secret berhasil dibobol sehingga perusahaan berhenti beroperasi. |

---

## Teknologi

Technotopia dikembangkan sebagai aplikasi Flutter dengan bahasa Dart. Backend Firebase digunakan untuk autentikasi dan penyimpanan data permainan.

### Teknologi utama

| Teknologi | Kegunaan |
|---|---|
| **Flutter** | Framework untuk membangun antarmuka aplikasi. |
| **Dart** | Bahasa pemrograman untuk UI, state, dan logika permainan. |
| **Firebase Authentication** | Registrasi dan autentikasi akun menggunakan email dan kata sandi. |
| **Cloud Firestore** | Penyimpanan progres permainan dan riwayat hasil permainan. |
| **Provider** | Dependensi state management yang tersedia pada proyek. |
| **Shared Preferences** | Dependensi penyimpanan preferensi lokal yang tercantum pada proyek. |
| **audioplayers** | Memuat dan memutar efek suara aplikasi. |

### Dependensi Dart utama

Versi berikut mengikuti batas versi yang tercantum pada `pubspec.yaml`.

- `provider: ^6.1.6`
- `firebase_core: ^5.2.0`
- `firebase_auth: ^7.1.0`
- `cloud_firestore: ^7.2.0`
- `shared_preferences: ^2.5.6`
- `audioplayers: ^6.1.0`
- `characters: ^1.4.1`
- `cupertino_icons: ^1.0.8`
- `flutter_lints: ^6.0.0` (development dependency)
- `flutter_test` (Flutter SDK, development dependency)

Versi Dart SDK yang disyaratkan pada `pubspec.yaml` adalah **3.13.2 atau kompatibel dengan batas `^3.13.2`**. Versi Flutter yang digunakan harus mendukung persyaratan Dart tersebut.

`provider` dan `shared_preferences` tercantum sebagai dependensi proyek, tetapi tidak ditemukan pemanggilan API keduanya pada kode di direktori `lib/` dalam snapshot yang diperiksa. Keduanya dicatat sebagai dependensi, bukan diklaim sebagai bagian aktif dari alur permainan.

### Penyimpanan data

- **Akun Keeper:** Firebase Authentication menyimpan identitas autentikasi; profil Keeper disimpan pada koleksi `users`.
- **Progres permainan aktif:** disimpan per akun pada `users/{userId}/game_progress/current`.
- **Riwayat permainan selesai:** disimpan pada koleksi `game_records`.
- **Statistik:** dibentuk dari catatan permainan yang telah selesai, dengan tampilan statistik seluruh pemain atau statistik akun yang sedang masuk.

Progres permainan aktif dan riwayat hasil merupakan dua jenis data yang berbeda. Progres digunakan untuk melanjutkan permainan, sedangkan riwayat digunakan untuk statistik.

---

## Menjalankan Proyek untuk Pengembangan

### Prasyarat

Siapkan perangkat pengembangan berikut:

1. [Flutter SDK](https://docs.flutter.dev/get-started/install) dengan Dart SDK yang memenuhi `^3.13.2`.
2. Android Studio dan Android SDK untuk menjalankan aplikasi pada emulator atau perangkat Android.
3. Java Development Kit (JDK) 17 untuk konfigurasi Gradle Android pada proyek.
4. VS Code atau Android Studio dengan plugin Flutter dan Dart.
5. Akun/proyek Firebase yang telah dikonfigurasi untuk aplikasi.

Periksa instalasi Flutter dan perangkat:

```bash
flutter --version
dart --version
flutter doctor
flutter devices
```

### 1. Clone repositori

```bash
git clone https://github.com/JonaldyBensharon/Technotopia.git
cd Technotopia
```

### 2. Siapkan konfigurasi Firebase

Repositori mengabaikan berkas konfigurasi Firebase Android dan iOS melalui `.gitignore`. Karena itu, siapkan konfigurasi aplikasi dari Firebase Console sebelum menjalankan proyek.

Untuk Android:

1. Buka proyek Firebase yang digunakan atau buat proyek Firebase baru.
2. Daftarkan aplikasi Android dengan application ID yang sesuai dengan konfigurasi proyek, yaitu `com.example.technotopia`.
3. Aktifkan metode masuk **Email/Password** pada Firebase Authentication.
4. Buat atau aktifkan Cloud Firestore.
5. Unduh `google-services.json` dan letakkan pada:

   ```text
   android/app/google-services.json
   ```

6. Pastikan konfigurasi Firebase pada `lib/firebase_options.dart` sesuai dengan proyek Firebase yang digunakan.
7. Terapkan aturan keamanan dari `firestore.rules` melalui Firebase Console pada bagian Firestore Database → Rules.

Jangan mengunggah berkas konfigurasi privat, service account, password, atau kredensial signing ke repositori publik. Jika menggunakan proyek Firebase yang berbeda, pastikan konfigurasi aplikasi dan aturan Firestore disesuaikan dengan proyek tersebut.

### 3. Unduh dependensi

Dari direktori utama proyek:

```bash
flutter pub get
```

### 4. Jalankan aplikasi

Lihat perangkat yang tersedia:

```bash
flutter devices
```

Jalankan pada perangkat yang terdeteksi:

```bash
flutter run
```

Atau pilih perangkat tertentu:

```bash
flutter run -d <device_id>
```

### 5. Pemeriksaan kode

```bash
flutter analyze
flutter test
```

Perintah `flutter test` menjalankan pengujian yang tersedia pada direktori `test/`. Jika belum ada pengujian, perintah tersebut tidak berarti seluruh mekanik permainan telah tervalidasi.

Saat aplikasi berjalan melalui terminal, tekan `r` untuk *hot reload* atau `R` untuk *hot restart*.

---

## Menggunakan Versi Rilis Android

Versi rilis Android didistribusikan dalam format **APK**. Pengguna tidak perlu memasang Flutter, Dart, Android Studio, atau mengunduh kode sumber untuk memainkan APK yang sudah dibangun.

### 1. Mendapatkan file APK

Unduh file APK rilis yang disediakan pada bagian **Releases** repositori GitHub, apabila rilis telah dipublikasikan:

[Technotopia — GitHub Releases](https://github.com/JonaldyBensharon/Technotopia/releases)

Pastikan file yang diunduh merupakan APK rilis Technotopia dari sumber repositori resmi.

### 2. Memasang APK pada Android

1. Pindahkan atau unduh APK ke perangkat Android.
2. Buka file APK melalui File Manager.
3. Jika diminta, izinkan pemasangan aplikasi dari sumber tersebut melalui pengaturan Android.
4. Lanjutkan proses instalasi.
5. Setelah selesai, buka aplikasi Technotopia dari daftar aplikasi.

Nama menu izin instalasi dapat berbeda tergantung versi Android dan produsen perangkat.

### 3. Menggunakan aplikasi

1. Pastikan perangkat terhubung ke internet karena autentikasi, progres, dan riwayat permainan menggunakan layanan Firebase.
2. Buka Technotopia.
3. Masuk menggunakan email dan kata sandi yang telah terdaftar, atau gunakan email baru untuk membuat akun.
4. Jika membuat akun baru, masukkan nama Keeper sesuai ketentuan aplikasi.
5. Pada layar overview, pilih untuk memulai permainan baru atau melanjutkan progres yang tersedia.
6. Ikuti sesi persiapan dan sesi hasil hingga permainan berakhir.

---
