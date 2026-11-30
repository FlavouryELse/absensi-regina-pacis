/// Konfigurasi aplikasi. Ganti nilai sesuai kondisi sebenarnya.
class AppConfig {
  /// URL backend (hasil deploy Vercel/Render). Harus HTTPS saat produksi.
  /// Emulator Android ke localhost: http://10.0.2.2:3000
  static const String baseUrl = 'http://localhost:3000';

  /// Koordinat SMA Regina Pacis (Google Maps: klik kanan > salin koordinat).
  static const double sekolahLat = -6.593;
  static const double sekolahLng = 106.797;

  /// Radius toleransi (meter). Validasi resmi tetap di backend.
  static const double radiusMeter = 100;

  /// Batas akurasi GPS (meter).
  static const double akurasiMaks = 1000;

  /// Jam masuk (WIB). Setelah jam ini status menjadi "terlambat".
  /// Harus sama dengan JAM_MASUK di backend (.env). Hanya untuk tampilan.
  static const String jamMasuk = '07:00';
}
