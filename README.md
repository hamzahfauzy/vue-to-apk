# Panduan Penggunaan `vue-android-hybrid`

**Android WebView APK Builder untuk Proyek Vue.js**

Versi dokumentasi: 1.0  
Platform: Windows 10/11  
Build system: Gradle + Kotlin + Android SDK

---

# 1. Pengenalan

`vue-android-hybrid` adalah boilerplate Android berbasis Kotlin yang digunakan untuk mengubah hasil build aplikasi web Vue.js menjadi aplikasi Android (APK).

Aplikasi Vue.js tetap dikembangkan seperti biasa. Android WebView bertugas menampilkan aplikasi web tersebut, sedangkan boilerplate menyediakan integrasi fitur native Android.

Fitur yang didukung:

- Menampilkan aplikasi Vue.js melalui Android WebView.
- Menggunakan konfigurasi aplikasi melalui `app.json`.
- Mengatur nama aplikasi dan package ID.
- Menggunakan custom application icon.
- Menggunakan splash screen.
- Upload file melalui WebView.
- Akses kamera.
- Akses lokasi perangkat.
- Build APK Debug.
- Build APK Release.
- Signing APK Release menggunakan keystore.
- Build beberapa aplikasi dari satu boilerplate.

## 1.1. Konsep Penggunaan

Boilerplate ini dirancang untuk digunakan oleh banyak proyek Vue.js.

Setiap proyek memiliki konfigurasi Android masing-masing. Dengan demikian, satu boilerplate dapat digunakan untuk membangun beberapa aplikasi tanpa harus mengubah source code Android secara manual.

Contoh:

```text
C:\PROJECTS\
│
├── vue-android-hybrid\
│
└── your-android-app\
    ├── dist\
    └── android\
        └── app.json
```

Setiap proyek dapat memiliki nama aplikasi, package ID, icon, splash screen, versi, dan signing key yang berbeda.

---

# 2. Persyaratan Sistem

Sebelum menggunakan boilerplate, pastikan komputer sudah memiliki perangkat berikut.

| Komponen | Keterangan |
|---|---|
| Windows | Windows 10 atau Windows 11 |
| Java JDK | Java 17 |
| Android SDK | Android SDK dengan platform API 36 |
| Gradle Wrapper | Sudah tersedia di boilerplate |
| PowerShell | Windows PowerShell |
| Vue.js | Proyek Vue.js yang dapat menghasilkan folder `dist` |

## 2.1. Memeriksa Java

Buka PowerShell:

```powershell
java -version
```

Pastikan Java versi 17 tersedia.

Contoh:

```text
openjdk version "17.x.x"
```

## 2.2. Memeriksa Android SDK

Pastikan Android SDK sudah terpasang.

Contoh lokasi:

```text
C:\Android\Sdk
```

Atur environment variable:

```text
ANDROID_HOME=C:\Android\Sdk
ANDROID_SDK_ROOT=C:\Android\Sdk
```

Pastikan Android SDK memiliki komponen:

- Android SDK Platform API 36.
- Android SDK Build-Tools.
- Android SDK Platform-Tools.

## 2.3. Memeriksa Gradle Wrapper

Di dalam direktori boilerplate harus tersedia:

```text
gradlew.bat
gradle/
└── wrapper/
    ├── gradle-wrapper.jar
    └── gradle-wrapper.properties
```

Gradle Wrapper digunakan untuk menjalankan build tanpa harus menginstal Gradle secara global.

---

# 3. Struktur Direktori Boilerplate

Struktur utama boilerplate:

```text
vue-android-hybrid/
│
├── app/
│   ├── build.gradle.kts
│   └── src/
│       └── main/
│           ├── AndroidManifest.xml
│           ├── java/
│           │   └── com/
│           │       └── hybrid/
│           │           └── app/
│           │               └── MainActivity.kt
│           │
│           ├── assets/
│           │   └── www/
│           │
│           └── res/
│               ├── drawable/
│               ├── drawable-nodpi/
│               └── values/
│
├── gradle/
│   └── wrapper/
│
├── scripts/
│   ├── prepare.ps1
│   └── build-project.ps1
│
├── build.gradle.kts
├── settings.gradle.kts
├── gradle.properties
├── gradlew
├── gradlew.bat
└── make-apk.bat
```

## 3.1. Fungsi Direktori

| Direktori/File | Fungsi |
|---|---|
| `app/` | Source code aplikasi Android |
| `app/src/main/java/` | Source code Kotlin |
| `app/src/main/assets/www/` | Hasil build aplikasi Vue.js |
| `app/src/main/res/` | Resource Android seperti icon dan splash |
| `scripts/` | Script persiapan dan proses build |
| `gradle/` | Gradle Wrapper |
| `make-apk.bat` | Entry point perintah build |
| `build.gradle.kts` | Konfigurasi Gradle utama |
| `settings.gradle.kts` | Konfigurasi project Gradle |

**Catatan:** Pada mekanisme global, proses build menggunakan workspace sementara. Source boilerplate digunakan sebagai template, sedangkan konfigurasi dan hasil APK berasal dari proyek tujuan.

---

# 4. Menyiapkan Proyek Vue.js

Sebelum membuat APK, proyek Vue.js harus menghasilkan folder `dist`.

Contoh struktur proyek:

```text
your-android-app/
│
├── public/
├── src/
├── node_modules/
├── dist/
├── android/
│   ├── app.json
│   ├── icon.png
│   ├── splash.png
│   └── release.jks
│
├── package.json
└── vite.config.js
```

## 4.1. Build Vue.js

Masuk ke direktori proyek:

```powershell
cd C:\PROJECTS\your-android-app
```

Jalankan build:

```powershell
npm run build
```

Setelah berhasil, pastikan folder berikut tersedia:

```text
dist/
├── index.html
└── assets/
    ├── index-xxxx.js
    └── index-xxxx.css
```

Folder `dist` inilah yang nantinya dimasukkan ke dalam APK.

**Penting:** Setiap kali source Vue.js berubah, jalankan kembali `npm run build` sebelum membuat APK baru.

## 4.2. Konfigurasi Base URL Vue.js

Untuk aplikasi Vue.js berbasis Vite, pastikan konfigurasi `base` sesuai.

Contoh:

```javascript
import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue()],
  base: './'
})
```
Penggunaan `base: './'` membuat referensi asset menggunakan path relatif sehingga lebih aman ketika aplikasi dijalankan dari Android WebView.

Jika aplikasi menggunakan Vue Router dengan mode history, pastikan routing sudah memiliki fallback yang sesuai dengan cara aplikasi digunakan.

---

# 5. Konfigurasi Android Setiap Proyek

Setiap proyek wajib memiliki direktori `android`.

```text
project/
└── android/
    ├── app.json
    ├── icon.png
    ├── splash.png
    └── release.jks
```

File `app.json` merupakan konfigurasi utama untuk proses build.

## 5.1. Contoh `app.json`

Contoh konfigurasi:

```json
{
  "app_name": "Your Android App",
  "package_name": "com.example.main",
  "version": "1.0.0",
  "version_code": 1,
  "orientation": "portrait",
  "app_icon": "icon.png",
  "splash_logo": "splash.png",
  "signing": {
    "keystore": "release.jks",
    "alias": "example",
    "store_password_env": "ANDROID_STORE_PASSWORD",
    "key_password_env": "ANDROID_KEY_PASSWORD"
  }
}
```

Sesuaikan nilai konfigurasi dengan identitas masing-masing aplikasi.

### Penjelasan konfigurasi

| Properti | Fungsi |
|---|---|
| `app_name` | Nama aplikasi yang ditampilkan Android |
| `package_name` | Identitas unik aplikasi Android |
| `version` | Versi aplikasi |
| `version_code` | Nomor versi internal Android |
| `orientation` | Orientasi layar |
| `app_icon` | Lokasi file icon |
| `splash_logo` | Lokasi logo splash screen |
| `signing` | Konfigurasi signing APK Release |

### Ketentuan `package_name`

Package name harus unik untuk setiap aplikasi.

Contoh:

```text
com.google.maps
com.facebook.m
```

Gunakan huruf kecil, angka, dan titik sebagai pemisah segmen.

Jangan menggunakan package name yang sama untuk dua aplikasi berbeda apabila keduanya akan dipasang bersamaan di satu perangkat.

### Ketentuan `version`

Contoh:

```json
"version": "1.0.0",
"version_code": 1
```

Ketika merilis pembaruan:

```json
"version": "1.0.1",
"version_code": 2
```

`version_code` harus dinaikkan setiap kali merilis pembaruan aplikasi melalui mekanisme update Android.

### Ketentuan `orientation`

Gunakan salah satu nilai yang didukung konfigurasi boilerplate:

```json
"orientation": "portrait"
```

atau:

```json
"orientation": "landscape"
```

Pastikan nilai tersebut sesuai dengan validasi yang diterapkan pada script build.

---

# 6. Menyiapkan Icon dan Splash Screen

## 6.1. Application Icon

Simpan icon di:

```text
android/icon.png
```

Contoh:

```text
your-android-app/
└── android/
    ├── app.json
    └── icon.png
```

Kemudian konfigurasi:

```json
"app_icon": "icon.png"
```

Gunakan gambar PNG berkualitas baik, dengan desain sederhana dan latar belakang yang sesuai.

## 6.2. Splash Screen

Simpan logo splash di:

```text
android/splash.png
```

Kemudian konfigurasi:

```json
"splash_logo": "splash.png"
```

Gunakan gambar logo dengan area transparan apabila desain splash menggunakan logo di atas latar belakang warna.

Jika splash logo tidak disediakan, ikuti perilaku default yang diterapkan oleh script `prepare.ps1`.

**Catatan:** Path `app_icon` dan `splash_logo` dibaca relatif terhadap direktori `android/` milik proyek.

---

# 7. Signing APK Release

APK Debug dapat dibuat tanpa konfigurasi keystore khusus. Namun, untuk distribusi aplikasi, gunakan APK Release yang sudah ditandatangani.

## 7.1. Membuat Keystore

Buat keystore menggunakan `keytool` dari Java JDK.

Contoh:

```powershell
keytool -genkeypair -v `
  -keystore release.jks `
  -alias yourandroidapp `
  -keyalg RSA `
  -keysize 2048 `
  -validity 10000
```

Letakkan hasilnya di:

```text
android/release.jks
```

Simpan keystore dengan aman.

**Penting:** Jangan menghapus atau mengganti keystore yang digunakan untuk merilis aplikasi. Keystore dan alias yang sama diperlukan untuk menandatangani pembaruan aplikasi yang sudah terpasang.

## 7.2. Mengatur Password melalui Environment Variable

Konfigurasi `app.json` dapat menggunakan nama environment variable:

```json
"signing": {
  "keystore": "release.jks",
  "alias": "yourandroidapp",
  "store_password_env": "ANDROID_STORE_PASSWORD",
  "key_password_env": "ANDROID_KEY_PASSWORD"
}
```

Atur variabel pada PowerShell sebelum build:

```powershell
$env:ANDROID_STORE_PASSWORD = "password-keystore"
$env:ANDROID_KEY_PASSWORD = "password-key"
```

Kemudian jalankan build Release dari terminal yang sama.

Jangan menyimpan password asli ke dalam repository atau membagikan file konfigurasi yang berisi password.

Jika proses build tidak menemukan password atau keystore, periksa kembali nama environment variable, lokasi file, alias, dan konfigurasi signing di Gradle.

---

# 8. Menggunakan Perintah `make-apk`

Boilerplate menyediakan perintah:

```text
make-apk
```

Perintah ini digunakan untuk membangun APK dari proyek Vue.js yang ditentukan.

## 8.1. Format Perintah

```powershell
make-apk "PROJECT_PATH" [debug|release]
```

Keterangan:

| Parameter | Fungsi |
|---|---|
| `PROJECT_PATH` | Lokasi proyek Vue.js |
| `debug` | Membuat APK Debug |
| `release` | Membuat APK Release |
| Mode kosong | Default menggunakan Debug |

## 8.2. Build APK Debug

Contoh:

```powershell
make-apk "C:\PROJECTS\your-android-app"
```

Karena mode tidak ditentukan, proses build menggunakan mode Debug.

Bisa juga ditulis secara eksplisit:

```powershell
make-apk "C:\PROJECTS\your-android-app" debug
```

## 8.3. Build APK Release

Jalankan:

```powershell
make-apk "C:\PROJECTS\your-android-app" release
```

Pastikan konfigurasi signing sudah benar sebelum menjalankan build Release.

## 8.4. Build Proyek Lain

Misalnya proyek lainnya:

```powershell
make-apk "C:\PROJECTS\your-other-android-app"
```

Tidak perlu menyalin boilerplate Android ke setiap proyek. Cukup siapkan `android/app.json` dan resource yang diperlukan pada masing-masing proyek.

---

# 9. Instalasi Perintah `make-apk` Secara Global

Agar perintah `make-apk` bisa dipanggil dari direktori mana saja, daftarkan wrapper command ke Windows PATH.

## 9.1. Membuat Direktori Global

Buat direktori:

```text
C:\AndroidTools
```

## 9.2. Membuat File `make-apk.cmd`

Buat file:

```text
C:\AndroidTools\make-apk.cmd
```

Isi:

```bat
@echo off
call "C:\PROJECTS\vue-android-hybrid\make-apk.bat" %*
```

Sesuaikan path boilerplate apabila lokasi instalasinya berbeda.

## 9.3. Menambahkan ke Windows PATH

1. Buka Start Menu.
2. Cari `Environment Variables`.
3. Pilih **Edit the system environment variables**.
4. Klik **Environment Variables**.
5. Pada bagian User variables, pilih `Path`.
6. Klik **Edit**.
7. Klik **New**.
8. Masukkan:

```text
C:\AndroidTools
```

9. Simpan seluruh perubahan.

Tutup dan buka kembali PowerShell agar PATH terbaru terbaca.

## 9.4. Memeriksa Instalasi

Jalankan:

```powershell
where.exe make-apk
```

Hasil yang diharapkan:

```text
C:\AndroidTools\make-apk.cmd
```

Kemudian:

```powershell
make-apk
```

Jika muncul petunjuk penggunaan, perintah global sudah dapat dipanggil.

---

# 10. Alur Kerja Build

Secara umum, proses build dilakukan dengan urutan berikut:

1. Developer mengembangkan aplikasi Vue.js.
2. Developer menjalankan `npm run build`.
3. Hasil build tersedia di direktori `dist`.
4. Developer menyiapkan konfigurasi `android/app.json`.
5. Developer menjalankan perintah `make-apk`.
6. Script membaca konfigurasi proyek.
7. Script membuat workspace build sementara.
8. Source boilerplate Android disalin ke workspace.
9. Hasil `dist` disiapkan ke Android assets.
10. Resource icon, splash, dan konfigurasi aplikasi diproses.
11. Gradle menjalankan proses build APK.
12. APK hasil build disalin ke direktori `build` proyek tujuan.
13. Workspace sementara dibersihkan.

Ilustrasi alur:

```text
Vue.js Project
      |
      v
 npm run build
      |
      v
    dist/
      |
      +----------+
      |          |
      v          v
 android/      make-apk
 app.json         |
      |           |
      +-----+-----+
            |
            v
     Temporary Workspace
            |
            v
     Prepare Android Assets
            |
            v
       Gradle Build
            |
            v
         APK Output
            |
            v
       project/build/
```

---

# 11. Lokasi File APK

Setelah build berhasil, APK disimpan di direktori `build` pada proyek tujuan.

Contoh:

```text
your-android-app/
│
├── android/
├── dist/
└── build/
    └── your-android-app-v1.0.0-debug.apk
```

Untuk mode Release:

```text
build/
└── your-android-app-v1.0.0-release.apk
```

Nama file mengikuti konfigurasi aplikasi dan mode build pada script.

APK dapat dipindahkan ke perangkat Android untuk pengujian atau distribusi.

---

# 12. Penggunaan Fitur Native Android

Boilerplate menggunakan Android WebView dengan `WebViewAssetLoader`.

URL aplikasi lokal:

```text
https://appassets.androidplatform.net/assets/www/index.html
```

File Vue.js yang sudah dibuild akan dimuat dari Android assets, bukan dari server eksternal.

## 12.1. Upload File

Aplikasi web dapat menggunakan elemen HTML:

```html
<input type="file" />
```

Contoh dengan Vue:

```vue
<template>
  <input type="file" @change="handleFile" />
</template>

<script setup>
function handleFile(event) {
  const file = event.target.files?.[0]

  if (!file) return

  console.log(file.name)
}
</script>
```

WebView akan meneruskan permintaan pemilihan file ke mekanisme file chooser Android.

## 12.2. Kamera

Contoh penggunaan:

```html
<input type="file" accept="image/*" capture="environment" />
```

Akses kamera membutuhkan permission Android dan persetujuan pengguna.

Perlu diperhatikan bahwa dukungan `capture` mengikuti perilaku WebView dan perangkat. Implementasi file chooser tidak selalu berarti kamera native akan langsung terbuka pada semua perangkat.

## 12.3. Lokasi

Contoh penggunaan Geolocation API:

```javascript
navigator.geolocation.getCurrentPosition(
  (position) => {
    console.log(position.coords.latitude)
    console.log(position.coords.longitude)
  },
  (error) => {
    console.error(error.message)
  }
)
```

Pastikan pengguna memberikan izin lokasi ketika aplikasi memintanya.

## 12.4. API Backend dan CORS

Karena aplikasi web berjalan pada origin:

```text
https://appassets.androidplatform.net
```

Backend yang diakses harus mengizinkan origin tersebut melalui konfigurasi CORS.

Contoh header:

```http
Access-Control-Allow-Origin: https://appassets.androidplatform.net
```

Sesuaikan juga konfigurasi untuk method dan header yang digunakan API.

Jangan menganggap origin aplikasi Android sama dengan domain website asal proyek Vue.js.

---

# 13. Pengujian APK

Setelah APK berhasil dibuat, lakukan pengujian pada perangkat Android.

Hal yang perlu diperiksa:

- Aplikasi dapat dibuka.
- Nama aplikasi tampil dengan benar.
- Icon tampil dengan benar.
- Splash screen tampil.
- Halaman Vue.js berhasil dimuat.
- Asset JavaScript dan CSS tidak mengalami error.
- Login dan komunikasi API berjalan.
- Upload file berfungsi.
- Kamera berfungsi jika digunakan.
- Geolocation berfungsi jika digunakan.
- Navigasi dan tombol Back berfungsi.
- Aplikasi tetap berjalan setelah ditutup dan dibuka kembali.

Untuk menginstal APK melalui ADB:

```powershell
adb install -r "build\your-android-app-v1.0.0-debug.apk"
```

Pastikan perangkat sudah terhubung dan USB Debugging aktif.

---

# 14. Troubleshooting

## 14.1. `make-apk is not recognized`

Penyebab:
- Direktori `C:\AndroidTools` belum masuk PATH.
- File `make-apk.cmd` belum tersedia.
- Terminal belum dibuka ulang.

Solusi:

```powershell
where.exe make-apk
```

Periksa kembali lokasi file dan konfigurasi PATH.

## 14.2. `dist folder not found`

Penyebab:
- Proyek Vue.js belum dibuild.
- Direktori `dist` tidak berada di root proyek.
- Proses build Vue.js gagal.

Solusi:

```powershell
cd C:\PROJECTS\your-android-app
npm run build
```

## 14.3. `android/app.json not found`

Penyebab:
- File konfigurasi belum dibuat.
- Nama direktori tidak sesuai.
- File tersimpan di lokasi yang salah.

Struktur yang benar:

```text
project/
└── android/
    └── app.json
```

## 14.4. Gradle Build Failed

Periksa:
- Java versi 17.
- Android SDK API 36.
- Koneksi internet ketika Gradle membutuhkan dependency.
- Konfigurasi `build.gradle.kts`.
- Log error Gradle.

Untuk melihat proses build lebih detail, jalankan Gradle dengan opsi:

```powershell
.\gradlew.bat assembleDebug --stacktrace
```

Perintah tersebut dijalankan dari direktori workspace Gradle yang sedang digunakan.

## 14.5. APK Tidak Dapat Mengakses API

Periksa:
- CORS backend.
- URL API.
- Sertifikat HTTPS backend.
- Koneksi internet perangkat.
- Konfigurasi permission INTERNET.

Pastikan backend mengizinkan origin WebView.

## 14.6. Kamera atau Lokasi Tidak Berfungsi

Periksa:
- Permission pada AndroidManifest.xml.
- Permission runtime Android.
- Implementasi `WebChromeClient`.
- Permission yang diberikan pengguna.
- Konteks HTTPS WebViewAssetLoader.

## 14.7. APK Release Gagal Signing

Periksa:
- File keystore tersedia.
- Path keystore benar.
- Alias sesuai.
- Environment variable password sudah tersedia.
- Konfigurasi signing pada `app/build.gradle.kts`.

---

# 15. Praktik Terbaik

Untuk menjaga proses pengembangan dan distribusi aplikasi tetap aman, gunakan praktik berikut.

1. Selalu jalankan `npm run build` sebelum membuat APK.
2. Gunakan `package_name` unik untuk setiap aplikasi.
3. Naikkan `version_code` setiap merilis pembaruan.
4. Jangan mengganti keystore aplikasi yang sudah dipublikasikan.
5. Simpan password signing di environment variable.
6. Jangan memasukkan password ke repository Git.
7. Gunakan APK Debug untuk pengujian.
8. Gunakan APK Release untuk distribusi.
9. Uji kamera, lokasi, dan upload pada perangkat fisik.
10. Simpan salinan keystore dan password di tempat yang aman.

---

# 16. Contoh Penggunaan Lengkap

Misalnya terdapat proyek:

```text
C:\PROJECTS\your-android-app
```

Langkah pertama, masuk ke proyek:

```powershell
cd C:\PROJECTS\your-android-app
```

Build Vue.js:

```powershell
npm run build
```

Pastikan konfigurasi Android tersedia:

```text
android/
├── app.json
├── icon.png
├── splash.png
└── release.jks
```

Kemudian buat APK Debug:

```powershell
make-apk "C:\PROJECTS\your-android-app"
```

Setelah selesai, periksa:

```text
C:\PROJECTS\your-android-app\build\
```

Untuk membuat APK Release:

```powershell
$env:ANDROID_STORE_PASSWORD = "password-keystore"
$env:ANDROID_KEY_PASSWORD = "password-key"

make-apk "C:\PROJECTS\your-android-app" release
```

Hasilnya akan berada di:

```text
C:\PROJECTS\your-android-app\build\
```

---

# 17. Ringkasan Perintah

| Kebutuhan | Perintah |
|---|---|
| Build Vue.js | `npm run build` |
| Build APK Debug | `make-apk "C:\PROJECTS\project"` |
| Build APK Debug eksplisit | `make-apk "C:\PROJECTS\project" debug` |
| Build APK Release | `make-apk "C:\PROJECTS\project" release` |
| Memeriksa command global | `where.exe make-apk` |
| Memeriksa Java | `java -version` |
| Memeriksa ADB | `adb devices` |
| Instal APK | `adb install -r "file.apk"` |

---

# 18. Penutup

`vue-android-hybrid` dirancang agar proses pembuatan aplikasi Android dari proyek Vue.js menjadi lebih sederhana dan dapat digunakan berulang kali.

Developer cukup mengembangkan aplikasi web, menjalankan build Vue.js, menyiapkan konfigurasi Android pada masing-masing proyek, lalu menjalankan `make-apk`.

Dengan pendekatan ini, satu boilerplate Android dapat digunakan untuk membangun banyak aplikasi tanpa perlu memelihara source code Android secara terpisah untuk setiap proyek.

**Prinsip utama:**

```text
Satu Boilerplate
       |
       +---- Vue Project A
       |        |
       |        +---- APK A
       |
       +---- Vue Project B
       |        |
       |        +---- APK B
       |
       +---- Vue Project C
                |
                +---- APK C
```

