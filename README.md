<div align="center">

<img src="assets/images/dashboard/IconHP.png" width="120" alt="Renungan Harian 2.0 Logo">

# Renungan Harian 2.0

**Bertumbuh dalam iman, hidup dalam kasih.**

Mobile Application Development — Academic Learning Project (ALP)

![Flutter](https://img.shields.io/badge/Flutter-3.47.8-02569B)
![Dart](https://img.shields.io/badge/Dart-3.13.7-0175C2)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84)
![Architecture](https://img.shields.io/badge/Architecture-MVVM-blue)
![Version](https://img.shields.io/badge/Version-1.0.0-blue)
![MVP](https://img.shields.io/badge/MVP-100%25-success)
![Tests](https://img.shields.io/badge/Tests-933%2F933-success)
![Static Analysis](https://img.shields.io/badge/Static%20Analysis-No%20Issues-success)

</div>

---

## 1. Project Overview

Renungan Harian 2.0 merupakan aplikasi mobile berbasis Flutter
yang dikembangkan untuk membantu pengguna membaca renungan
harian, mempelajari Alkitab, mencatat refleksi pribadi, serta
membangun kebiasaan membaca Alkitab secara teratur.

Aplikasi mengintegrasikan layanan REST API, database SQLite,
dataset JSON lokal, serta pengelolaan state menggunakan Provider
dan ChangeNotifier.

Pengembangan dilakukan secara bertahap dalam mata kuliah
Mobile Application Development, mulai dari perencanaan user
story, implementasi arsitektur MVVM, pengujian aplikasi,
hingga penyelesaian seluruh fitur Minimum Viable Product (MVP).

### Project Objectives

- Menyediakan akses terhadap renungan harian.
- Mendukung pembacaan Alkitab secara offline.
- Membantu pengguna mencatat refleksi pribadi.
- Membangun kebiasaan membaca Alkitab selama 365 hari.
- Menyediakan pemantauan progres pembacaan Alkitab.
- Memungkinkan pengguna menyimpan renungan favorit.
- Menghasilkan aplikasi yang terstruktur, mudah dipelihara,
  dan telah melalui proses pengujian.

## 2. Development Journey

| Tahapan | Fokus Pengembangan | Hasil |
| --- | --- | --- |
| AFL-1 | Perencanaan aplikasi dan user stories | Perencanaan MVP |
| AFL-2 | Implementasi MVVM dan Provider | Arsitektur aplikasi |
| AFL-3 | Pengembangan fitur dan automated testing | Unit dan widget testing |
| ALP | Penyelesaian MVP dan finalisasi aplikasi | 10 user stories selesai |

## 3. Application Features

### 3.1. Renungan Harian

- Menampilkan renungan berdasarkan tanggal.
- Menampilkan judul, referensi ayat, isi renungan, dan penutup.
- Mengambil data melalui REST API.
- Menyediakan akses menuju Alkitab dan jurnal refleksi.
- Menyimpan renungan ke dalam daftar favorit.

### 3.2. Renungan Sebelumnya

- Menampilkan daftar renungan sebelumnya.
- Membuka detail renungan yang dipilih.
- Menampilkan warna tematik berdasarkan bulan.
- Menyimpan renungan pilihan sebagai favorit.

### 3.3. Tumbuh dalam Kasih

- Menampilkan galeri berisi 53 konten refleksi.
- Menyediakan tampilan detail konten.
- Menggunakan dataset dan gambar lokal.
- Dapat diakses tanpa koneksi internet.

### 3.4. Jurnal Refleksi

- Membuat catatan refleksi pribadi.
- Menampilkan daftar dan detail jurnal.
- Mengubah dan menghapus jurnal.
- Menyimpan data menggunakan SQLite.
- Mempertahankan data setelah aplikasi ditutup.

### 3.5. Alkitab Digital AYT

- Menyediakan Alkitab Yang Terbuka (AYT) secara offline.
- Mencakup 66 kitab, 1.189 pasal, dan 31.102 ayat.
- Mengelompokkan kitab berdasarkan Perjanjian Lama
  dan Perjanjian Baru.
- Menyediakan pemilihan pasal.
- Menampilkan teks ayat Alkitab.
- Menyediakan navigasi antar pasal.

### 3.6. Baca Alkitab 365 Hari

- Menampilkan 365 sesi bacaan dalam 12 periode.
- Menampilkan jumlah pasal dan ayat setiap sesi.
- Menampilkan detail bacaan Perjanjian Lama
  dan Perjanjian Baru.
- Menyediakan navigasi langsung menuju pasal Alkitab.
- Menyimpan status penyelesaian bacaan secara lokal.

### 3.7. Pemantauan Progres Bacaan

- Menampilkan jumlah hari yang telah diselesaikan.
- Menampilkan persentase dan progress bar.
- Memberikan rekomendasi hari bacaan berikutnya.
- Menampilkan jumlah penyelesaian pada setiap periode.
- Menampilkan pencapaian ketika seluruh 365 hari selesai.
- Menyediakan reset progres dengan dialog konfirmasi.
- Mempertahankan progres setelah aplikasi ditutup.

### 3.8. Renungan Favorit

- Menambahkan dan menghapus renungan favorit.
- Menampilkan daftar renungan yang telah disimpan.
- Menyinkronkan status favorit antar halaman.
- Mencegah penyimpanan data favorit duplikat.
- Menyimpan seluruh isi renungan menggunakan SQLite.
- Membaca kembali renungan yang telah disimpan
  tanpa koneksi internet.

## 4. MVP Development Progress

| User Story | Fitur | Status |
| --- | --- | --- |
| US-01 | Renungan Harian | Completed |
| US-02 | Renungan Sebelumnya | Completed |
| US-03 | Tumbuh dalam Kasih | Completed |
| US-04 | Menulis Jurnal Refleksi | Completed |
| US-05 | Pengelolaan Jurnal Refleksi | Completed |
| US-06 | Daftar Bacaan Alkitab 365 Hari | Completed |
| US-07 | Detail Bacaan Alkitab Harian | Completed |
| US-08 | Penyimpanan Status Bacaan | Completed |
| US-09 | Pemantauan Progres Bacaan | Completed |
| US-13 | Favorit Renungan Harian | Completed |

**MVP Progress: 10 dari 10 user story (100%).**

Seluruh user story yang termasuk dalam ruang lingkup MVP
telah selesai diimplementasikan dan diuji.

## 5. Application Screenshots

Screenshot diambil langsung dari aplikasi yang berjalan
pada smartphone Android.

### 5.1. Renungan Harian

| Dashboard | Renungan Harian | Renungan Sebelumnya |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01_dashboard.png" width="240" alt="Dashboard"> | <img src="docs/screenshots/02_daily_devotional.png" width="240" alt="Renungan Harian"> | <img src="docs/screenshots/03_previous_devotionals.png" width="240" alt="Renungan Sebelumnya"> |

### 5.2. Pertumbuhan Rohani dan Jurnal Refleksi

| Tumbuh dalam Kasih | Editor Jurnal | Daftar Jurnal |
| :---: | :---: | :---: |
| <img src="docs/screenshots/04_growing_in_love.png" width="240" alt="Tumbuh dalam Kasih"> | <img src="docs/screenshots/05_journal_editor.png" width="240" alt="Editor Jurnal"> | <img src="docs/screenshots/06_journal_list.png" width="240" alt="Daftar Jurnal"> |

### 5.3. Alkitab Digital AYT

| Daftar Kitab | Pemilihan Pasal | Pembacaan Ayat |
| :---: | :---: | :---: |
| <img src="docs/screenshots/07_bible_books.png" width="240" alt="Daftar Kitab"> | <img src="docs/screenshots/08_bible_chapters.png" width="240" alt="Pemilihan Pasal"> | <img src="docs/screenshots/09_bible_reader.png" width="240" alt="Pembacaan Ayat"> |

### 5.4. Bacaan Alkitab dan Renungan Favorit

| Progres Bacaan | Detail Bacaan | Renungan Favorit |
| :---: | :---: | :---: |
| <img src="docs/screenshots/10_reading_progress.png" width="240" alt="Progres Bacaan"> | <img src="docs/screenshots/11_daily_reading.png" width="240" alt="Detail Bacaan"> | <img src="docs/screenshots/12_favorite_devotionals.png" width="240" alt="Renungan Favorit"> |

## 6. Technology Stack

### Development Environment

| Komponen | Versi |
| --- | --- |
| Flutter SDK | 3.47.8 Stable |
| Dart SDK | 3.13.7 |
| Java Compatibility | Java 17 |
| Kotlin JVM Target | JVM 17 |
| Python | 3.13.4 |
| Application Version | 1.0.0 |
| Build Number | 1 |
| Target Platform | Android |

### Application Dependencies

| Dependency | Version Constraint | Fungsi |
| --- | --- | --- |
| http | ^1.6.0 | REST API |
| provider | ^6.1.5+1 | State management |
| sqflite | ^2.4.6 | Database SQLite |
| path | ^1.9.1 | Pengelolaan lokasi file |
| cupertino_icons | ^1.0.8 | Komponen ikon |
| font_awesome_flutter | 11.0.0 | Komponen ikon tambahan |

### Development Dependencies

| Dependency | Version Constraint | Fungsi |
| --- | --- | --- |
| flutter_test | Flutter SDK | Automated testing |
| flutter_lints | ^6.0.0 | Static analysis |
| sqflite_common_ffi | ^2.4.7 | Pengujian database SQLite |

## 7. Application Architecture

Aplikasi menerapkan pola Model-View-ViewModel (MVVM)
pada fitur utama dengan Provider dan ChangeNotifier.

Pemisahan tanggung jawab membantu meningkatkan
maintainability, testability, dan pengelolaan state aplikasi.

### Architecture Diagram

```mermaid
flowchart LR
    V[View] --> VM[ViewModel]
    VM --> R[Repository]
    R --> S[Service]

    S --> API[REST API]
    S --> DB[SQLite]
    S --> JSON[Local JSON]

    VM -->|notifyListeners| V
```

### Architecture Components

| Layer | Responsibility |
| --- | --- |
| Model | Representasi dan struktur data |
| View | Menampilkan antarmuka pengguna |
| ViewModel | Mengelola state dan logika aplikasi |
| Repository | Menghubungkan ViewModel dengan Service |
| Service | Mengakses sumber data |
| Provider | Menyediakan dependency dan state management |

Arsitektur MVVM diterapkan pada fitur utama aplikasi.
Beberapa layar pembacaan Alkitab Digital AYT masih
mengakses database service secara langsung.

## 8. Project Structure

```text
renungan-harian-2.0/
|
+-- android/
+-- assets/
|   +-- database/
|   +-- images/
|
+-- docs/
|   +-- screenshots/
|
+-- lib/
|   +-- models/
|   +-- repositories/
|   +-- screens/
|   |   +-- bible/
|   |   +-- bible_reading_plan/
|   |   +-- dashboard/
|   |   +-- devotional/
|   |   +-- journal/
|   |   +-- tumbuh_dalam_kasih/
|   +-- services/
|   +-- theme/
|   +-- viewmodels/
|   +-- widgets/
|   +-- main.dart
|
+-- scripts/
|   +-- generate_bible_reading_plan.py
|
+-- test/
+-- pubspec.yaml
+-- pubspec.lock
+-- README.md
```

### Source Code Statistics

| Component | Files |
| --- | ---: |
| Models | 7 |
| Repositories | 7 |
| Screens | 15 |
| Services | 7 |
| ViewModels | 7 |
| Widgets | 5 |
| Theme | 1 |
| Root Dart Files | 3 |
| Total Dart Source Files | 52 |
| Automated Test Files | 56 |
| Python Scripts | 1 |

## 9. Data Management

| Fitur | Data Source | Availability |
| --- | --- | --- |
| Renungan Harian | REST API | Online |
| Renungan Sebelumnya | REST API | Online |
| Tumbuh dalam Kasih | Local JSON and images | Offline |
| Alkitab Digital AYT | SQLite | Offline |
| Jurnal Refleksi | SQLite | Offline |
| Jadwal Bacaan 365 Hari | Local JSON | Offline |
| Progres Bacaan | SQLite | Offline |
| Renungan Favorit | SQLite | Offline after saving |

### Local Bible Dataset

| Parameter | Jumlah |
| --- | ---: |
| Kitab | 66 |
| Pasal Perjanjian Lama | 929 |
| Pasal Perjanjian Baru | 260 |
| Total Pasal | 1.189 |
| Total Ayat | 31.102 |

Database Alkitab disimpan pada:

```text
assets/database/alkitab_ayt.db
```

Dataset bacaan harian disimpan pada:

```text
assets/database/bible_reading_plan.json
```

## 10. Bible Reading Plan Algorithm

Jadwal pembacaan Alkitab selama 365 hari disusun
menggunakan script Python:

[scripts/generate_bible_reading_plan.py](scripts/generate_bible_reading_plan.py)

Script membaca database Alkitab AYT, menghitung jumlah
ayat setiap pasal, menyusun distribusi bacaan berdasarkan
urutan pasal, dan menghasilkan dataset JSON.

### Dataset Validation Results

| Parameter | Hasil |
| --- | ---: |
| Total Hari | 365 |
| Total Pasal Perjanjian Lama | 929 |
| Total Pasal Perjanjian Baru | 260 |
| Total Pasal | 1.189 |
| Total Ayat | 31.102 |
| Minimum Ayat per Hari | 44 |
| Maximum Ayat per Hari | 197 |
| Average Ayat per Hari | 85,21 |

Script Python merupakan development utility untuk
menghasilkan dan memvalidasi dataset bacaan.

Python tidak diperlukan untuk menjalankan aplikasi
pada smartphone karena dataset JSON telah tersedia
sebagai local asset.

## 11. Testing Strategy

Pengujian dilakukan secara bertahap selama proses
pengembangan untuk memastikan setiap fitur berfungsi
sesuai acceptance criteria.

### Unit Testing

Memeriksa logika model, ViewModel, repository,
perhitungan data, validasi, dan perubahan state.

### Widget Testing

Memeriksa tampilan dan interaksi pengguna, termasuk
kondisi loading, success, empty, error, serta navigasi.

### Database Testing

Menggunakan SQLite FFI untuk memeriksa operasi CRUD,
persistensi data, pencegahan duplikasi, dan penanganan
kegagalan operasi database.

### Application Integration Testing

Memeriksa interaksi antar komponen aplikasi, navigasi,
dependency injection, dan konsistensi state.

Pengujian integrasi aplikasi dilakukan melalui Flutter
widget testing dengan komponen aplikasi yang terintegrasi.

### Manual Testing

Pengujian dilakukan pada smartphone Android untuk
memeriksa fungsi aplikasi, navigasi, tampilan,
akses offline, dan persistensi data.

### Regression Testing

Menjalankan seluruh automated tests untuk memastikan
pengembangan fitur baru tidak menyebabkan kegagalan
pada fitur yang telah tersedia.

## 12. AFL-3 Testing Documentation

Fitur yang dipilih untuk AFL-3 adalah Baca Alkitab
365 Hari (US-06).

### Unit Testing Example

Unit test memeriksa perhitungan jumlah pasal
pada model BibleReadingPlan.

```dart
int get totalChapters =>
    oldTestament.length + newTestament.length;
```

Pola Arrange-Act-Assert diterapkan dengan menyiapkan
dua pasal Perjanjian Lama dan satu pasal Perjanjian Baru,
membaca getter totalChapters, kemudian memeriksa
bahwa hasilnya sama dengan tiga.

Test file:

[bible_reading_plan_model_test.dart](test/bible_reading_plan_model_test.dart)

### Widget Testing Example

Widget test memeriksa ReadingPlanScreen pada kondisi
loading, success, empty, error, serta interaksi membuka
dan menutup periode bacaan.

Fake repository digunakan untuk mengendalikan
data pengujian.

Test file:

[bible_reading_plan_widget_test.dart](test/bible_reading_plan_widget_test.dart)

### Historical AFL-3 Test Results

Hasil pengujian lokal pada 10 Desember 2026
sebelum commit 4841185:

| Indikator | Hasil |
| --- | ---: |
| Unit Test Model US-06 | 26 lulus |
| Widget Test US-06 | 37 lulus |
| Seluruh Test US-06 | 231 lulus |
| Full Automated Tests | 509/509 lulus |
| Static Analysis Issues | 0 |
| Historical Line Coverage | 90,76% |

Line coverage tersebut merupakan hasil historis AFL-3
berdasarkan 39 file LCOV dan bukan pengukuran coverage
versi final aplikasi.

## 13. Final Quality Assurance

Final regression testing dilakukan pada 23 Desember 2026
setelah seluruh fitur MVP, penyempurnaan tampilan Alkitab,
dan pembaruan launcher icon Android selesai.

| Quality Indicator | Result |
| --- | --- |
| MVP User Stories | 10/10 Completed |
| MVP Completion | 100% |
| Automated Test Files | 56 |
| Automated Tests | 933/933 Passed |
| Test Failures | 0 |
| Test Pass Rate | 100% |
| Static Analysis | No Issues Found |
| Manual Testing | Passed |
| Test Device | Infinix X6879 |
| Android Version | Android 16 |

Hasil tersebut menunjukkan bahwa seluruh skenario
pengujian yang dijalankan berhasil diselesaikan.

Hasil pengujian tidak berarti aplikasi dijamin bebas
dari seluruh kemungkinan kesalahan di luar cakupan
pengujian.

## 14. Installation and Running Instructions

### Prerequisites

- Git
- Flutter SDK
- Dart SDK
- Android SDK
- Android Studio atau Visual Studio Code
- Android emulator atau smartphone Android

### Clone Repository

```bash
git clone https://github.com/suradi-learn/renungan-harian-2.0.git
cd renungan-harian-2.0
```

### Install Dependencies

```bash
flutter pub get
```

### Check Available Devices

```bash
flutter devices
```

### Run Application

```bash
flutter run
```

### Static Analysis

```bash
flutter analyze
```

### Run Automated Tests

```bash
flutter test
```

### Generate Test Coverage

```bash
flutter test --coverage
```

### Regenerate Bible Reading Plan

Langkah opsional untuk pengembangan dataset:

```bash
python scripts/generate_bible_reading_plan.py
```

## 15. Android APK Release

| Configuration | Value |
| --- | --- |
| Application Name | Renungan Harian 2.0 |
| Application ID | com.example.renungan_harian_2_0 |
| Version | 1.0.0 |
| Build Number | 1 |

APK release dapat dibangun menggunakan:

```bash
flutter build apk --release
```

Lokasi output APK:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Konfigurasi saat ini menggunakan debug signing
untuk kebutuhan pengembangan dan demonstrasi akademik.

Build dan validasi APK release merupakan bagian
dari tahapan finalisasi proyek.

## 16. Current Limitations

- Renungan Harian dan Renungan Sebelumnya membutuhkan
  koneksi internet untuk mengambil data dari REST API.
- Data jurnal, favorit, dan progres disimpan secara lokal.
- Sinkronisasi data antar perangkat belum tersedia.
- Menu Profil belum dikembangkan lebih lanjut.
- Beberapa layar Alkitab Digital AYT masih menggunakan
  database service secara langsung.
- Pengujian perangkat difokuskan pada Android.
- Production signing belum dikonfigurasi.

## 17. Future Development

Pengembangan berikutnya dapat mencakup:

- Pengembangan halaman Profil.
- Backup dan restore data pengguna.
- Sinkronisasi data antar perangkat.
- Pengingat jadwal membaca Alkitab.
- Peningkatan aksesibilitas.
- Penyempurnaan arsitektur aplikasi.
- Konfigurasi production signing dan distribusi aplikasi.

Pengembangan tersebut berada di luar ruang lingkup
MVP yang telah diselesaikan.

## 18. License and Attribution

### Alkitab Yang Terbuka (AYT)

Copyright © YLSA-AYT 2011, 2024.

Database Alkitab Yang Terbuka digunakan untuk
kepentingan pendidikan dan nonkomersial dengan
memperhatikan ketentuan penggunaan dan distribusi
dari pemegang hak cipta.

Sumber:

- https://ayt.co/
- https://ylsa.org/
- https://github.com/sabdacode/ayt

Dokumentasi lisensi dan atribusi:

- [AYT License](assets/database/LICENSE_AYT.html)
- [AYT Attribution](assets/database/ATTRIBUTION_AYT.md)

Ketentuan lisensi dataset AYT tidak dimaksudkan
untuk menetapkan lisensi bagi seluruh source code aplikasi.

Renungan Harian 2.0 merupakan proyek akademik independen
dan bukan aplikasi resmi Yayasan Lembaga SABDA.

### Tumbuh dalam Kasih

Gambar dan konten refleksi Tumbuh dalam Kasih merupakan
karya yang dikembangkan sendiri oleh pengembang aplikasi.

---

<div align="center">

**Renungan Harian 2.0**

Bertumbuh dalam iman, hidup dalam kasih.

Mobile Application Development

Academic Learning Project — 2026

</div>
