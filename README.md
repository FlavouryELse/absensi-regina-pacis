# Absensi SMA Regina Pacis (Flutter)

## Menjalankan
```bash
flutter create . --project-name absensi_regina_pacis   # buat folder android/ios jika belum ada
flutter pub get
flutter run
```
Sebelum run, edit `lib/config.dart` (baseUrl backend dan koordinat sekolah).

## Izin lokasi

**Android** — `android/app/src/main/AndroidManifest.xml`, di dalam `<manifest>`:
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.INTERNET"/>
```

**iOS** — `ios/Runner/Info.plist`:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Lokasi dipakai untuk memastikan Anda berada di sekolah saat absen.</string>
```

## Struktur
```
lib/
├── main.dart                  # routes + cek login
├── config.dart                # URL backend, koordinat sekolah
├── services/
│   ├── api_service.dart       # HTTP + SharedPreferences (token, cache riwayat)
│   └── location_service.dart  # izin & GPS (geolocator)
└── pages/
    ├── login_page.dart        # Halaman 1: NIS + nama
    ├── home_page.dart         # Halaman 2: tombol Absen Hadir
    └── riwayat_page.dart      # Halaman 3: riwayat (online + cache offline)
```

## Backend
Tidak berubah dari rancangan sebelumnya (Node.js/Express + Supabase + Fonnte), endpoint:
`POST /api/login`, `POST /api/absen`, `GET /api/riwayat`.
Di `server.js` pasang: `app.use("/api", require("./routes/auth")); app.use("/api", require("./routes/absen"));`
dan aktifkan CORS jika diuji dari web (`app.use(require("cors")())`).
