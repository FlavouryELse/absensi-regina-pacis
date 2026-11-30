import 'package:geolocator/geolocator.dart';
import '../config.dart';

class LokasiException implements Exception {
  final String message;
  LokasiException(this.message);
  @override
  String toString() => message;
}

class LocationService {
  /// Ambil posisi GPS dengan akurasi tinggi, lengkap dengan penanganan izin.
  static Future<Position> ambilPosisi() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LokasiException('GPS tidak aktif. Nyalakan lokasi di pengaturan HP.');
    }

    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied) {
      throw LokasiException('Izin lokasi ditolak. Izinkan akses lokasi untuk absen.');
    }
    if (izin == LocationPermission.deniedForever) {
      throw LokasiException(
          'Izin lokasi diblokir permanen. Aktifkan lewat Pengaturan > Aplikasi.');
    }

    try {
    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.best,
      timeLimit: const Duration(seconds: 15),
);
      if (pos.isMocked) {
        throw LokasiException('Terdeteksi lokasi palsu (fake GPS). Matikan lalu coba lagi.');
      }
      return pos;
    } on LokasiException {
      rethrow;
    } catch (_) {
      throw LokasiException('GPS terlalu lama merespons. Coba lagi di tempat terbuka.');
    }
  }

  /// Jarak (meter) dari posisi ke sekolah. Hanya untuk tampilan awal;
  /// keputusan final tetap di backend.
  static double jarakKeSekolah(Position p) => Geolocator.distanceBetween(
        p.latitude,
        p.longitude,
        AppConfig.sekolahLat,
        AppConfig.sekolahLng,
      );
}
