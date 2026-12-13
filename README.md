# Renungan Harian 2.0

### AFL-3 — Mobile Application Development
### Flutter Unit & Widget Testing

## 1. Project Overview

Renungan Harian 2.0 merupakan aplikasi mobile berbasis Flutter untuk membaca renungan harian, mempelajari Alkitab, dan mencatat refleksi pribadi. Pengembangan dilakukan secara bertahap berdasarkan user story dalam proposal AFL-1 dengan menerapkan arsitektur MVVM dan Provider pada AFL-2.

Pada AFL-3, pengembangan dilanjutkan dengan pengelolaan Jurnal Refleksi (US-05), daftar bacaan Alkitab 365 Hari (US-06), serta unit testing dan widget testing.

## 2. Development Progress

| User Story | Fitur | Status |
| --- | --- | --- |
| US-01 | Renungan Harian | Implemented |
| US-02 | Renungan Sebelumnya | Implemented |
| US-03 | Tumbuh dalam Kasih | Implemented |
| US-04 | Menulis Jurnal Refleksi | Implemented |
| US-05 | Pengelolaan Jurnal Refleksi | Implemented |
| US-06 | Daftar Bacaan Alkitab 365 Hari | Implemented |
| US-07 | Detail Bacaan Alkitab Harian | Planned |
| US-08 | Penyimpanan Status Bacaan | Planned |
| US-09 | Pemantauan Progres Bacaan | Planned |
| US-13 | Favorit Renungan Harian | Planned |

**MVP Progress: 6 dari 10 user story (60%).**

### US-05 — Pengelolaan Jurnal Refleksi

Pengguna dapat membuka, mengubah, dan menghapus jurnal refleksi yang tersimpan dalam database SQLite. Tampilan jurnal diperbarui setelah operasi CRUD.

### US-06 — Daftar Bacaan Alkitab 365 Hari

Aplikasi menampilkan 365 sesi bacaan dalam 12 periode, beserta jumlah pasal dan ayat setiap sesi. Dataset lokal mencakup 66 kitab, 1.189 pasal, dan 31.102 ayat. Tampilan detail referensi bacaan dan navigasi ke pasal akan dilanjutkan pada US-07.

Aplikasi juga menyediakan pembacaan Alkitab Yang Terbuka (AYT) secara offline.

## 3. Application Architecture

Fitur yang dikembangkan menggunakan MVVM dengan Provider dan ChangeNotifier. Model merepresentasikan data, View menampilkan antarmuka, ViewModel mengelola state, Repository menghubungkan ViewModel dengan Service, dan Service mengakses REST API, SQLite, atau JSON lokal.

```mermaid
flowchart LR
    V[View] --> VM[ViewModel]
    VM --> R[Repository]
    R --> S[Service]
    S --> D[Data Sources]
    VM -->|notifyListeners| V
```

Struktur utama proyek:

```text
lib/
  models/
  repositories/
  screens/
  services/
  viewmodels/
  widgets/
  theme/
  main.dart
assets/
test/
pubspec.yaml
```

## 4. Flutter Unit & Widget Testing

Fitur yang dipilih untuk AFL-3 adalah **Baca Alkitab 365 Hari (US-06)**. Pengujian menggunakan package `flutter_test` yang tersedia pada `dev_dependencies`.

### Unit Testing

Unit test memeriksa logika perhitungan jumlah pasal pada model `BibleReadingPlan` tanpa membutuhkan API atau database.

```dart
int get totalChapters => oldTestament.length + newTestament.length;
```

Pola Arrange–Act–Assert diterapkan dengan menyiapkan data dua pasal PL dan satu pasal PB (Arrange), membaca getter `totalChapters` (Act), dan memeriksa hasilnya sama dengan tiga menggunakan `expect()` (Assert).

File: [bible_reading_plan_model_test.dart](test/bible_reading_plan_model_test.dart).

### Widget Testing

Widget test memeriksa tampilan `ReadingPlanScreen` pada kondisi loading, success, empty, error, serta interaksi membuka dan menutup periode bacaan. Fake repository digunakan untuk mengendalikan data pengujian.

File: [bible_reading_plan_widget_test.dart](test/bible_reading_plan_widget_test.dart).

### Test Results

Hasil pengujian lokal pada 10 Desember 2026 sebelum commit `4841185`:

| Indikator | Hasil |
| --- | ---: |
| Unit test model US-06 | 26 lulus |
| Widget test US-06 | 37 lulus |
| Seluruh test US-06 | 231 lulus |
| Seluruh automated tests aplikasi | 509/509 lulus |
| Static analysis issues | 0 |
| Line coverage aplikasi (39 file LCOV) | 90,76% |

## 5. Installation and Running Instructions

Pastikan Git, Flutter SDK, Android SDK, serta emulator atau smartphone Android telah tersedia.

```bash
git clone https://github.com/suradi-learn/renungan-harian-2.0.git
cd renungan-harian-2.0
flutter pub get
flutter run
```

Menjalankan pengujian:

```bash
flutter analyze
flutter test test/bible_reading_plan_model_test.dart
flutter test test/bible_reading_plan_widget_test.dart
flutter test --coverage
```

Renungan harian menggunakan REST API dan membutuhkan koneksi internet. Galeri, jurnal, Alkitab AYT, dan daftar bacaan menggunakan data lokal.

## 6. Current Scope and Next Development

Pengembangan berikutnya mencakup US-07, US-08, US-09, dan US-13 sesuai planning MVP. Fitur pembacaan Alkitab offline yang sudah tersedia belum sepenuhnya direfaktor ke MVVM. Penggunaan database AYT berlisensi merupakan perluasan dari proposal awal yang mengutamakan tautan bacaan. Pengujian difokuskan pada Android.

## 7. Attribution

### Alkitab Yang Terbuka (AYT)

Copyright © YLSA-AYT 2011, 2024.

Database Alkitab Yang Terbuka digunakan untuk tujuan
pendidikan dan nonkomersial dengan memperhatikan ketentuan
penggunaan dan distribusi dari pemegang hak cipta.

Sumber:

- https://ayt.co/
- https://ylsa.org/
- https://github.com/sabdacode/ayt

Dokumentasi lisensi dan atribusi:

- [AYT License](assets/database/LICENSE_AYT.html)
- [AYT Attribution](assets/database/ATTRIBUTION_AYT.md)

### Tumbuh dalam Kasih

Gambar dan konten refleksi Tumbuh dalam Kasih merupakan
karya yang dikembangkan sendiri oleh pengembang aplikasi.

---

Renungan Harian 2.0

AFL-3 — Mobile Application Development
