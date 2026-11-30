import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../theme.dart';

enum _Fase { idle, loading, sukses, error }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  _Fase _fase = _Fase.idle;
  String _pesan = 'Tekan tombol saat sudah berada di sekolah.';
  String _nama = '';
  String _nis = '';
  String? _statusHariIni; // 'hadir' | 'terlambat' | null
  String? _jamHariIni;
  DateTime _now = DateTime.now();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    ApiService.getProfil().then((p) {
      if (!mounted) return;
      setState(() {
        _nama = p['nama'] ?? '';
        _nis = p['nis'] ?? '';
      });
    });
    _cekAbsenHariIni();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Jika murid sudah absen hari ini, tampilkan langsung statusnya.
  Future<void> _cekAbsenHariIni() async {
    try {
      final data = await ApiService.riwayat();
      if (data.isEmpty) return;
      final w = DateTime.parse(data.first['waktu']).toLocal();
      final n = DateTime.now();
      if (w.year == n.year && w.month == n.month && w.day == n.day && mounted) {
        setState(() {
          _fase = _Fase.sukses;
          _statusHariIni = data.first['status'] ?? 'hadir';
          _jamHariIni = DateFormat('HH:mm').format(w);
          _pesan = 'Kamu sudah absen hari ini.';
        });
      }
    } catch (_) {/* abaikan, tombol tetap bisa dipakai */}
  }

  Future<void> _absen() async {
    if (_fase == _Fase.sukses) return;
    setState(() {
      _fase = _Fase.loading;
      _pesan = 'Mengambil lokasi...';
    });
    try {
      final pos = await LocationService.ambilPosisi();
      if (pos.accuracy > AppConfig.akurasiMaks) {
        throw LokasiException(
            'Akurasi GPS rendah (${pos.accuracy.round()} m). Pindah ke tempat terbuka lalu coba lagi.');
      }
      setState(() => _pesan = 'Mengirim absen...');
      final hasil = await ApiService.absen(
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracy: pos.accuracy,
      );
      final telat = hasil['status'] == 'terlambat';
      setState(() {
        _fase = _Fase.sukses;
        _statusHariIni = hasil['status'] ?? 'hadir';
        _jamHariIni = hasil['jam'] ?? DateFormat('HH:mm').format(DateTime.now());
        _pesan = telat
            ? 'Absen tercatat, kamu terlambat. Orangtua sudah diberi tahu.'
            : 'Absen berhasil. Orangtua sudah diberi tahu.';
        if (hasil['notif'] != true) {
          _pesan = 'Absen tercatat. Notifikasi orangtua tertunda.';
        }
      });
    } on LokasiException catch (e) {
      setState(() {
        _fase = _Fase.error;
        _pesan = e.message;
      });
    } on ApiException catch (e) {
      setState(() {
        // "sudah absen" dianggap sukses, bukan error
        final sudah = e.message.toLowerCase().contains('sudah absen');
        _fase = sudah ? _Fase.sukses : _Fase.error;
        _pesan = e.message;
      });
    } catch (_) {
      setState(() {
        _fase = _Fase.error;
        _pesan = 'Terjadi kesalahan. Coba lagi.';
      });
    }
  }

  Future<void> _keluar() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  Color get _warnaTombol {
    if (_fase == _Fase.error) return AppColors.error;
    if (_fase == _Fase.sukses) {
      return _statusHariIni == 'terlambat' ? AppColors.telat : AppColors.hadir;
    }
    return AppColors.blue;
  }

  @override
  Widget build(BuildContext context) {
    final jam = DateFormat('HH:mm:ss').format(_now);
    final tanggal = DateFormat('EEEE, d MMMM y', 'id_ID').format(_now);
    final inisial = _nama.isEmpty ? '?' : _nama.trim()[0].toUpperCase();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.navy, AppColors.blue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(children: [
                Row(children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: Colors.white.withOpacity(.2),
                    child: Text(inisial,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_nama.isEmpty ? '-' : _nama,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16)),
                          Text('NIS $_nis',
                              style: TextStyle(
                                  color: Colors.white.withOpacity(.75),
                                  fontSize: 13)),
                        ]),
                  ),
                  IconButton(
                      tooltip: 'Keluar',
                      onPressed: _keluar,
                      icon: const Icon(Icons.logout, color: Colors.white)),
                ]),
                const SizedBox(height: 16),
                Text(jam,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1)),
                Text(tanggal,
                    style: TextStyle(
                        color: Colors.white.withOpacity(.8), fontSize: 14)),
              ]),
            ),
            const Spacer(),
            // Tombol absen
            GestureDetector(
              onTap: _fase == _Fase.loading ? null : _absen,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _warnaTombol.withOpacity(.14)),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 208,
                  height: 208,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _warnaTombol,
                    boxShadow: [
                      BoxShadow(
                          color: _warnaTombol.withOpacity(.4),
                          blurRadius: 28,
                          offset: const Offset(0, 12))
                    ],
                  ),
                  child: Center(
                    child: _fase == _Fase.loading
                        ? const CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 3)
                        : Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(
                                _fase == _Fase.sukses
                                    ? Icons.check_circle_rounded
                                    : _fase == _Fase.error
                                        ? Icons.refresh_rounded
                                        : Icons.touch_app_rounded,
                                size: 60,
                                color: Colors.white),
                            const SizedBox(height: 6),
                            Text(
                                _fase == _Fase.sukses
                                    ? (_statusHariIni == 'terlambat'
                                        ? 'Terlambat'
                                        : 'Sudah Hadir')
                                    : _fase == _Fase.error
                                        ? 'Coba Lagi'
                                        : 'Absen Hadir',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800)),
                            if (_jamHariIni != null && _fase == _Fase.sukses)
                              Text('pukul $_jamHariIni WIB',
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(.9))),
                          ]),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(_pesan,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 15,
                      color: _fase == _Fase.error
                          ? AppColors.error
                          : AppColors.text)),
            ),
            const Spacer(),
            // Info aturan
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE6EAF2))),
              child: Row(children: [
                _info(Icons.access_time_rounded, 'Batas masuk',
                    '${AppConfig.jamMasuk} WIB'),
                Container(width: 1, height: 36, color: const Color(0xFFE6EAF2)),
                _info(Icons.my_location_rounded, 'Radius',
                    '${AppConfig.radiusMeter.round()} m'),
              ]),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: OutlinedButton.icon(
                onPressed: () async {
                  await Navigator.pushNamed(context, '/riwayat');
                  _cekAbsenHariIni();
                },
                icon: const Icon(Icons.history_rounded),
                label: const Text('Lihat Riwayat Absensi'),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _info(IconData ikon, String label, String nilai) => Expanded(
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(ikon, size: 22, color: AppColors.blue),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            Text(nilai, style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ]),
      );
}
