# Renungan Harian 2.0

### AFL-2 — Mobile Application Development

### Implementing MVVM Architectural Design Pattern in Flutter

---

## 1. Project Overview

Renungan Harian 2.0 merupakan aplikasi mobile berbasis Flutter yang
dikembangkan untuk membantu pengguna membaca renungan harian,
mempelajari firman Tuhan, dan mencatat refleksi pribadi.

Aplikasi ini merupakan kelanjutan dari Final Project Application
Proposal pada AFL-1 mata kuliah Mobile Application Development.

Pada AFL-2, pengembangan aplikasi difokuskan pada penerapan
arsitektur Model-View-ViewModel (MVVM) dengan menggunakan Provider
sebagai state management.

Penerapan arsitektur tersebut bertujuan untuk memisahkan antarmuka
pengguna, logika aplikasi, dan pengelolaan data sehingga aplikasi
lebih terstruktur, mudah diuji, dipelihara, dan dikembangkan.

## 2. Application Features

Fitur yang telah diimplementasikan pada tahap AFL-2 meliputi:

| User Story | Fitur               | Status      |
| ---------- | ------------------- | ----------- |
| US-01      | Renungan Harian     | Implemented |
| US-02      | Renungan Sebelumnya | Implemented |
| US-03      | Tumbuh dalam Kasih  | Implemented |
| US-04      | Jurnal Refleksi     | Implemented |

### US-01 — Renungan Harian

- Menampilkan renungan berdasarkan tanggal hari ini.
- Mengambil data renungan melalui REST API.
- Menampilkan judul, referensi ayat, isi ayat, dan isi renungan.
- Menangani kondisi loading, empty, success, dan error.
- Menyediakan mekanisme pengambilan ulang data ketika terjadi kesalahan.

### US-02 — Renungan Sebelumnya

- Menampilkan daftar renungan sebelumnya.
- Mengelompokkan tampilan renungan berdasarkan periode bulan.
- Menampilkan detail renungan yang dipilih pengguna.
- Menangani kondisi data kosong dan kegagalan pengambilan data.

### US-03 — Tumbuh dalam Kasih

- Menampilkan galeri berisi 53 postingan refleksi rohani.
- Menampilkan gambar, referensi ayat, dan isi refleksi.
- Menggunakan sumber data JSON dan gambar lokal.
- Dapat diakses tanpa koneksi internet.

### US-04 — Jurnal Refleksi

- Menulis refleksi pribadi berdasarkan renungan yang dibaca.
- Melakukan validasi judul dan isi refleksi.
- Menyimpan refleksi ke database SQLite.
- Memberikan notifikasi keberhasilan atau kegagalan penyimpanan.
- Mempertahankan data jurnal setelah aplikasi ditutup.

### Supporting Feature — Alkitab AYT

Aplikasi juga menyediakan fitur pembacaan Alkitab Yang Terbuka
(AYT) secara offline menggunakan database SQLite yang disertakan
dalam repository.

Database tersebut berisi:

- 66 kitab.
- 1.189 pasal.
- 31.102 ayat.

## 3. MVVM Architectural Design Pattern

Model-View-ViewModel (MVVM) merupakan pola arsitektur perangkat
lunak yang memisahkan pengelolaan data, antarmuka pengguna,
dan logika presentasi aplikasi.

Pemisahan tanggung jawab tersebut membantu mengurangi
ketergantungan antarkomponen dan mempermudah pengembangan
serta pengujian aplikasi.

### Model

Model bertanggung jawab merepresentasikan struktur data
yang digunakan oleh aplikasi.

Entity classes yang digunakan antara lain:

| Entity           | Tanggung Jawab                              |
| ---------------- | ------------------------------------------- |
| Devotional       | Merepresentasikan data renungan             |
| TumbuhDalamKasih | Merepresentasikan postingan refleksi rohani |
| JournalEntry     | Merepresentasikan data jurnal pribadi       |
| BibleBook        | Merepresentasikan informasi kitab Alkitab   |

Model juga menyediakan mekanisme konversi data sesuai kebutuhan,
seperti fromJson(), toJson(), fromMap(), dan toMap().

### View

View merupakan bagian antarmuka pengguna yang dibangun
menggunakan Flutter Widgets.

View bertanggung jawab untuk:

- Menampilkan informasi kepada pengguna.
- Menerima interaksi pengguna.
- Memanggil fungsi yang disediakan ViewModel.
- Memperbarui tampilan berdasarkan perubahan state.

Pada fitur yang menerapkan MVVM, View menggunakan Consumer
dari package Provider untuk mendengarkan perubahan ViewModel.

### ViewModel

ViewModel bertanggung jawab mengelola state dan logika
presentasi yang diperlukan oleh View.

ViewModel pada aplikasi ini meliputi:

- DevotionalViewModel
- DevotionalListViewModel
- TumbuhDalamKasihViewModel
- JournalViewModel

Setiap ViewModel tersebut menggunakan ChangeNotifier untuk
memberitahukan perubahan state kepada View melalui
notifyListeners().

State yang digunakan meliputi:

| State   | Keterangan                             |
| ------- | -------------------------------------- |
| Initial | Kondisi awal sebelum proses dijalankan |
| Loading | Proses pengambilan data                |
| Saving  | Proses penyimpanan jurnal              |
| Success | Operasi berhasil                       |
| Empty   | Data tidak tersedia                    |
| Error   | Terjadi kesalahan                      |

State Saving digunakan secara khusus pada pengelolaan jurnal.

### Repository

Repository berfungsi sebagai penghubung antara ViewModel
dan sumber data melalui Service.

Repository membantu memisahkan logika pengelolaan data
dari logika presentasi.

Repository yang digunakan meliputi:

- DevotionalRepository
- TumbuhDalamKasihRepository
- JournalRepository

### Service

Service bertanggung jawab melakukan akses langsung terhadap
sumber data aplikasi, seperti REST API, SQLite, dan JSON.

Service yang digunakan meliputi:

- DevotionalService
- TumbuhDalamKasihService
- JournalService
- BibleDatabaseService

## 4. Architecture Diagram

Diagram berikut menggambarkan aliran data pada fitur
yang telah menerapkan arsitektur MVVM.

```mermaid
flowchart TD
    U[User] --> V[View - Flutter Widgets]
    V --> VM[ViewModel - ChangeNotifier]
    VM --> R[Repository]
    R --> S[Service]
    S --> D[Data Sources]
    D --> API[REST API]
    D --> DB[SQLite]
    D --> JSON[JSON Assets]
    S --> M[Model / Entity]
    M --> R
    R --> VM
    VM -->|notifyListeners| P[Provider / Consumer]
    P --> V
```

Alur kerja aplikasi:

1. Pengguna melakukan interaksi melalui View.
2. View memanggil fungsi pada ViewModel.
3. ViewModel meminta data atau operasi melalui Repository.
4. Repository menggunakan Service untuk mengakses sumber data.
5. Data hasil operasi dikembalikan kepada ViewModel.
6. ViewModel memperbarui state melalui notifyListeners().
7. Consumer mendengarkan perubahan state dan memperbarui View.

## 5. Project Structure

```text
renungan-harian-2.0/
|
|-- android/
|-- assets/
|   |-- database/
|   |   |-- alkitab_ayt.db
|   |   |-- tumbuh_dalam_kasih_flutter.json
|   |   |-- ATTRIBUTION_AYT.md
|   |   `-- LICENSE_AYT.html
|   `-- images/
|
|-- lib/
|   |-- models/
|   |-- repositories/
|   |-- screens/
|   |-- services/
|   |-- theme/
|   |-- viewmodels/
|   |-- widgets/
|   `-- main.dart
|
|-- test/
|-- pubspec.yaml
|-- pubspec.lock
`-- README.md
```

| Directory    | Tanggung Jawab                                  |
| ------------ | ----------------------------------------------- |
| models       | Struktur data dan entity classes                |
| repositories | Pengelolaan operasi data                        |
| screens      | Antarmuka pengguna                              |
| services     | Akses API, database, dan aset lokal             |
| theme        | Konfigurasi tampilan aplikasi                   |
| viewmodels   | Pengelolaan state dan logika presentasi         |
| widgets      | Komponen antarmuka yang dapat digunakan kembali |
| assets       | Gambar, JSON, dan database lokal                |
| test         | Automated testing                               |

## 6. Repository and CRUD Operations

Operasi Create, Read, Update, dan Delete (CRUD) diterapkan
sesuai kebutuhan dan karakteristik sumber data.

| Repository                 | Create | Read | Update | Delete |
| -------------------------- | ------ | ---- | ------ | ------ |
| DevotionalRepository       | -      | Yes  | -      | -      |
| TumbuhDalamKasihRepository | -      | Yes  | -      | -      |
| JournalRepository          | Yes    | Yes  | Yes    | Yes    |

Data renungan dan Tumbuh dalam Kasih bersifat read-only
karena pengguna aplikasi tidak memiliki kebutuhan untuk
mengubah sumber data tersebut.

Operasi CRUD jurnal telah tersedia pada lapisan Service,
Repository, dan ViewModel.

| Method           | Operation |
| ---------------- | --------- |
| saveJournal()    | Create    |
| getJournals()    | Read      |
| getJournalById() | Read      |
| updateJournal()  | Update    |
| deleteJournal()  | Delete    |

Pada tahap AFL-2, antarmuka jurnal difokuskan pada pembuatan
dan penyimpanan refleksi sesuai US-04.

Antarmuka daftar, perubahan, dan penghapusan jurnal merupakan
bagian dari pengembangan US-05 berikutnya.

## 7. Technology Stack

| Technology       | Purpose                      |
| ---------------- | ---------------------------- |
| Flutter          | Mobile application framework |
| Dart             | Programming language         |
| MVVM             | Architectural design pattern |
| Provider         | State management             |
| ChangeNotifier   | State notification           |
| Consumer         | Reactive user interface      |
| HTTP             | REST API communication       |
| SQLite / sqflite | Local database               |
| JSON             | Local data source            |
| Railway          | REST API hosting             |
| Git              | Version control              |
| GitHub           | Source code repository       |
| Flutter Test     | Automated testing            |

### Main Dependencies

| Package  | Version |
| -------- | ------- |
| provider | 6.1.5+1 |
| http     | 1.6.0   |
| sqflite  | 2.4.6   |
| path     | 1.9.1   |

### Development Environment

- Flutter SDK: 3.47.8
- Dart SDK: 3.13.7
- Visual Studio Code
- Android Studio
- Git
- Android SDK
- Android physical device

## 8. Installation and Running Instructions

### Prerequisites

Pastikan perangkat komputer telah memiliki:

- Git.
- Flutter SDK yang kompatibel dengan konfigurasi pubspec.yaml.
- Android SDK.
- Android Emulator atau smartphone Android.
- Koneksi internet untuk mengunduh dependencies dan
  mengakses REST API.

### Step 1 — Clone Repository

```bash
git clone https://github.com/suradi-learn/renungan-harian-2.0.git
```

### Step 2 — Open Project Directory

```bash
cd renungan-harian-2.0
```

### Step 3 — Install Dependencies

```bash
flutter pub get
```

### Step 4 — Check Development Environment

```bash
flutter doctor
```

### Step 5 — Check Available Devices

```bash
flutter devices
```

### Step 6 — Run Application

```bash
flutter run
```

Apabila terdapat beberapa perangkat yang terhubung,
jalankan aplikasi menggunakan device ID yang dipilih.

```bash
flutter run -d DEVICE_ID
```

Seluruh aset yang diperlukan, termasuk gambar, JSON, dan
database Alkitab AYT, telah disertakan dalam repository.

Database jurnal akan dibuat secara otomatis oleh aplikasi
ketika diperlukan.

Proyek ini dirancang untuk dijalankan secara mandiri tanpa
memerlukan repository proyek Flutter lainnya.

## 9. Data Sources

| Feature             | Data Source           | Access  |
| ------------------- | --------------------- | ------- |
| Renungan Harian     | REST API Railway      | Online  |
| Renungan Sebelumnya | REST API Railway      | Online  |
| Tumbuh dalam Kasih  | JSON dan gambar lokal | Offline |
| Jurnal Refleksi     | SQLite                | Offline |
| Alkitab AYT         | SQLite asset          | Offline |

Ketersediaan fitur renungan online bergantung pada koneksi
internet dan ketersediaan layanan REST API.

## 10. Automated Testing

Pengujian dilakukan untuk memastikan setiap komponen aplikasi
berjalan sesuai dengan tanggung jawabnya.

Jenis pengujian yang dilakukan meliputi:

- Model testing.
- Service testing.
- Repository testing.
- ViewModel testing.
- Widget testing.
- Navigation testing.
- Application integration testing.
- SQLite database testing.

### Static Analysis

```bash
flutter analyze
```

### Automated Tests

```bash
flutter test
```

### Latest Test Results

Hasil pengujian pada 30 November 2026:

| Testing Indicator      | Result |
| ---------------------- | ------ |
| Static Analysis Issues | 0      |
| Total Automated Tests  | 181    |
| Passed Tests           | 181    |
| Failed Tests           | 0      |
| Test Pass Rate         | 100%   |
| SQLite Integrity Check | Passed |

Hasil tersebut diperoleh dari lingkungan pengembangan lokal
dan tidak menunjukkan persentase code coverage.

Pengujian juga dilakukan menggunakan smartphone Android
untuk memeriksa navigasi, tampilan, penyimpanan jurnal,
dan persistensi data.

## 11. Current Scope and Limitations

Pengembangan AFL-2 difokuskan pada implementasi US-01
sampai US-04 menggunakan arsitektur MVVM.

Beberapa fitur dalam proposal AFL-1 masih menjadi bagian
dari pengembangan berikutnya, antara lain:

- Antarmuka pengelolaan jurnal secara lengkap.
- Program Baca Alkitab 365 Hari.
- Penyimpanan dan pemantauan progres pembacaan Alkitab.
- Pengelolaan favorit renungan secara persisten.

Fitur pembacaan Alkitab offline yang telah tersedia masih
menggunakan struktur implementasi awal dan belum sepenuhnya
direfaktor ke dalam arsitektur MVVM.

Pengujian aplikasi difokuskan pada platform Android.

## 12. Reflection

Melalui pengerjaan AFL-2 ini, saya memahami bahwa pengembangan
aplikasi tidak hanya berfokus pada tampilan dan fungsi, tetapi
juga pada bagaimana kode program disusun agar mudah dipelihara
dan dikembangkan. Penerapan arsitektur MVVM membantu saya
memahami pemisahan tanggung jawab antara Model, View, dan
ViewModel.

Salah satu tantangan yang saya hadapi adalah memisahkan logika
pengambilan data dari antarmuka pengguna. Sebelumnya, proses
tersebut dapat dilakukan langsung pada halaman aplikasi.
Dengan menggunakan Repository, Service, dan ViewModel, saya
belajar membuat alur pengelolaan data yang lebih terstruktur.

Penggunaan Provider dan ChangeNotifier juga membantu saya
memahami bagaimana perubahan data dapat memperbarui tampilan
secara otomatis. Selain itu, saya belajar menangani kondisi
loading, error, data kosong, dan kegagalan penyimpanan agar
aplikasi tetap dapat memberikan informasi kepada pengguna.

Melalui automated testing, saya dapat memeriksa fungsi setiap
komponen secara lebih terarah. Pengalaman ini memberikan
pemahaman bahwa arsitektur yang baik dapat mempermudah
pengujian, mengurangi ketergantungan antarkomponen, dan
mendukung pengembangan aplikasi secara bertahap.

## 13. Attribution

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

AFL-2 — Mobile Application Development
