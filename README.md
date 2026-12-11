# KASIRKU — Mobile POS untuk Warung & UMKM Indonesia

**KASIRKU** adalah aplikasi Point-of-Sale (POS) mobile berbasis Flutter dengan arsitektur **offline-first** yang dirancang khusus untuk pemilik warung dan UMKM Indonesia. Aplikasi ini menggabungkan kemudahan transaksi kasir cepat, pemindaian barcode kamera dual-mode, manajemen stok dengan peringatan stok menipis otomatis, cetak/berbagi struk PDF thermal, serta laporan penjualan harian yang tetap berjalan meski tanpa koneksi internet.

---

## Fitur Utama

1. **Autentikasi Persisten (`firebase_auth`)**
   - Masuk akun & pendaftaran pemilik warung (menyimpan nama warung di Firestore).
   - Sesi login otomatis bertahan saat aplikasi ditutup dan langsung mengarahkan ke halaman kasir (`/pos`).
2. **Halaman Kasir & Keranjang Checkout (`PosView` & `CartCheckoutView`)**
   - Katalog produk dengan pencarian cepat, filter kategori, tombol **+ Tambah** yang berubah menjadi stepper `- qty +`, serta validasi agar qty tidak melebihi stok.
   - Pembayaran tunai dengan tombol cepat (*Uang Pas*, *Rp 20.000*, *Rp 50.000*, *Rp 100.000*), kalkulasi kembalian otomatis, dan validasi uang kurang.
   - Transaksi disimpan terlebih dahulu ke SQLite lokal (`isSynced = 0`), lalu otomatis diunggah ke Firestore (`isSynced = 1`) jika perangkat online.
3. **CRUD Produk & Filter Stok Menipis (`ProductListView` & `ProductFormView`)**
   - Tambah, ubah, dan hapus produk (dengan dialog konfirmasi) tersinkronisasi antara SQLite lokal dan Cloud Firestore (`users/{uid}/products`).
   - Filter khusus **Stok Menipis** (`stok <= minStok`) dan badge indikator stok.
4. **Dual-Mode Barcode Scanner (`mobile_scanner`)**
   - Mode `'input'`: memindai barcode untuk langsung mengisi kolom kode barcode pada form produk atau pencarian.
   - Mode `'cart'`: memindai barcode kemasan untuk langsung menambahkan produk ke keranjang kasir, dilengkapi input manual, toggle flashlight, fallback izin kamera, dan pintasan *+ Tambah sebagai Produk Baru* jika barcode belum terdaftar.
5. **Notifikasi Stok Menipis (`flutter_local_notifications` & `firebase_messaging`)**
   - Memicu notifikasi lokal instan setiap kali stok produk mencapai batas minimum (`stok <= minStok`) setelah checkout atau penyimpanan produk.
   - Mendukung pesan push FCM foreground serta tombol uji notifikasi di tab **Akun**.
6. **Struk Digital PDF Thermal & Laporan Harian (`pdf`, `printing`, `share_plus`)**
   - Pratinjau struk bergaya thermal 80mm yang dapat dihasilkan penuh secara offline.
   - Berbagi struk PDF via WhatsApp/share sheet dan pratinjau cetak lewat `printing`.
   - Laporan harian menampilkan KPI (*Total Omzet*, *Transaksi*, *Item Terjual*, *Belum Sync*), pemilih tanggal, tombol sinkronisasi transaksi offline, dan riwayat struk yang dapat dibuka kembali.

---

## Design System — Soft Neubrutalism + Retro-Pop Flat UI

- **Palet Warna:** Marigold Yellow (`#F7C325`), Cerulean Blue (`#48B5E0`), Coral Orange (`#EF7D4B`), Success Green (`#6ECB63`), Surface (`#FFFFFF`), Background (`#F7F7F7`), dan Ink/Border (`#1A1A1A`).
- **Aksesibilitas (WCAG AA):** Seluruh teks dan ikon di atas warna cerah menggunakan tinta hitam `#1A1A1A`.
- **Strictly Flat:** Tanpa `BoxShadow` blur dan tanpa gradient; kedalaman dibentuk oleh border solid `1.5px–2.0px #1A1A1A`, nested framing, `DashedDivider`, dan aksen lip kuning `3px`.
- **Tipografi:** `Plus Jakarta Sans` (UI) & `JetBrains Mono` (barcode/metadata struk) dengan `FontFeature.tabularFigures()` pada semua nominal Rupiah.

---

## Arsitektur GetX Modular

```text
lib/
├── main.dart                 # Bootstrap Firebase, Services, & GetMaterialApp
├── firebase_options.dart     # Hasil generate FlutterFire CLI
├── theme/                    # app_colors.dart, app_theme.dart (design tokens)
├── helpers/                  # currency_formatter, date_formatter, form_validator
├── routes/                   # app_routes.dart, app_pages.dart (named GetPage)
├── bindings/                 # auth_binding, pos_binding, product_binding, report_binding
├── models/                   # user_model, product_model, cart_item_model, transaction_model
├── services/                 # auth_service, firestore_service, local_db_service,
│                             # receipt_service, notification_service
├── controllers/              # auth_controller, product_controller,
│                             # cart_controller, report_controller
└── views/
    ├── widgets/              # NeubrutalCard, NeubrutalButton, NeubrutalTextField,
    │                         # DashedDivider, KasirkuBottomNav, Loading/Empty/ErrorState
    ├── auth/                 # login_view, register_view, account_view
    ├── pos/                  # pos_view, cart_checkout_view, scanner_view
    ├── product/              # product_list_view, product_form_view
    └── report/               # daily_report_view, receipt_detail_view
```

**Prinsip Utama:**
- **Zero Business Logic di Views:** Seluruh file di `lib/views/` hanya merender UI dan meneruskan aksi pengguna ke GetX Controller.
- **Explicit UI States:** Setiap layar data menangani `LoadingState`, `EmptyState`, dan `ErrorState`.
- **Offline-First:** SQLite (`sqflite`) menjadi cache & antrean transaksi lokal agar POS tetap operasional tanpa koneksi internet.

---

## Panduan Setup Firebase

1. Buat proyek baru di [Firebase Console](https://console.firebase.google.com/).
2. Aktifkan layanan berikut di Firebase Console:
   - **Authentication** → *Sign-in method* → aktifkan **Email/Password**.
   - **Cloud Firestore** → buat database dan atur Security Rules agar setiap pengguna hanya dapat mengakses dokumen miliknya (`users/{uid}/...`):
     ```js
     rules_version = '2';
     service cloud.firestore {
       match /databases/{database}/documents {
         match /users/{userId}/{document=**} {
           allow read, write: if request.auth != null && request.auth.uid == userId;
         }
       }
     }
     ```
   - **Cloud Messaging (FCM)** (opsional untuk push notification jarak jauh).
3. Jalankan FlutterFire CLI di root proyek untuk menghasilkan `lib/firebase_options.dart` dan `android/app/google-services.json`:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
4. Pastikan file berikut tersedia sebelum menjalankan build Android:
   - `android/app/google-services.json`
   - `lib/firebase_options.dart`

---

## Menjalankan & Build Aplikasi

### 1. Instalasi Dependencies
```bash
flutter pub get
```

### 2. Menjalankan di Emulator / Perangkat Android
```bash
flutter run
```

### 3. Analisis Kode & Pengujian Otomatis
```bash
flutter analyze
flutter test
```

### 4. Build Android Release APK
```bash
flutter build apk --release
```
Hasil APK siap pasang akan tersedia di:
`build/app/outputs/flutter-apk/app-release.apk`
