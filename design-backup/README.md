# Design Backup — Technotopia

File SVG ini adalah salinan desain lokal yang bisa di-upload ke Figma
(Import / Drag-and-drop ke canvas), supaya desain splash screen dan ikon
aplikasi tersimpan di file desain yang sama dengan Welcome Screen
(file `5ctFDhvBZAFkAO9Q6OIY77`).

## Isi

| File | Ukuran | Deskripsi |
|---|---|---|
| `splash-screen.svg` | 390 × 844 | Layar pembuka: ikon, wordmark, info singkat, spinner + versi |
| `app-icon.svg` | 1024 × 1024 | Ikon launcher (latar krem, kotak navy, T putih, aksen oranye) |

## Cara upload ke Figma

1. Buka file Figma Technotopia.
2. Drag file SVG ke canvas, atau menu **File → Place image** (Ctrl/Cmd + Shift + K).
3. Untuk ikon: setelah di-import, klik kanan → **Flatten** bila perlu,
   lalu jadikan component (`Ctrl/Cmd + Alt + K`).
4. Rapikan: beri nama layer `Splash Screen` dan `App Icon`.

## Palet warna (dari `lib/utils/app_colors.dart`)

- Background krem: `#FFE5B4`
- Primary navy: `#192A3A`
- Teks sekunder: `#4A5866`
- Teks hint: `#8A939C`
- Aksen oranye (koin): `#F2B544`

## Spesifikasi animasi splash (tidak terekspor ke SVG)

- Durasi tampil: 2500 ms lalu `pushReplacement` ke WelcomeScreen (fade 400 ms).
- Animasi masuk: fade + scale 0.94 → 1 selama 600 ms.
