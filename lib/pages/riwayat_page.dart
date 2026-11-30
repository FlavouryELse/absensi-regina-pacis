import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../theme.dart';

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  List<dynamic> _data = [];
  bool _loading = true;
  String? _error;
  bool _dariCache = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
      _dariCache = false;
    });
    try {
      final hasil = await ApiService.riwayat();
      setState(() => _data = hasil);
    } on ApiException catch (e) {
      final cache = await ApiService.riwayatCache();
      setState(() {
        _data = cache;
        _dariCache = cache.isNotEmpty;
        _error = cache.isEmpty ? e.message : null;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _telat(dynamic item) => item['status'] == 'terlambat';

  @override
  Widget build(BuildContext context) {
    final total = _data.length;
    final telat = _data.where(_telat).length;
    final tepat = total - telat;

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Absensi')),
      body: RefreshIndicator(
        onRefresh: _muat,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(children: [
                    const SizedBox(height: 120),
                    Icon(Icons.cloud_off_rounded,
                        size: 56, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    Center(
                        child: FilledButton(
                            style: FilledButton.styleFrom(
                                minimumSize: const Size(160, 48)),
                            onPressed: _muat,
                            child: const Text('Coba Lagi'))),
                  ])
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      if (_dariCache)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: AppColors.telatBg,
                              borderRadius: BorderRadius.circular(12)),
                          child: const Row(children: [
                            Icon(Icons.wifi_off_rounded,
                                size: 18, color: AppColors.telat),
                            SizedBox(width: 8),
                            Expanded(
                                child: Text(
                                    'Offline: menampilkan data tersimpan terakhir.')),
                          ]),
                        ),
                      // Ringkasan
                      Row(children: [
                        _ringkas('Total', '$total', AppColors.blue,
                            const Color(0xFFE6EEFC)),
                        const SizedBox(width: 10),
                        _ringkas('Tepat waktu', '$tepat', AppColors.hadir,
                            AppColors.hadirBg),
                        const SizedBox(width: 10),
                        _ringkas('Terlambat', '$telat', AppColors.telat,
                            AppColors.telatBg),
                      ]),
                      const SizedBox(height: 18),
                      if (_data.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 80),
                          child: Center(
                              child: Text('Belum ada riwayat absensi.',
                                  style: TextStyle(color: AppColors.muted))),
                        )
                      else
                        ..._data.map(_baris),
                    ],
                  ),
      ),
    );
  }

  Widget _ringkas(String label, String nilai, Color warna, Color bg) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration:
              BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Text(nilai,
                style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800, color: warna)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(fontSize: 12, color: warna.withOpacity(.9))),
          ]),
        ),
      );

  Widget _baris(dynamic item) {
    final w = DateTime.parse(item['waktu']).toLocal();
    final telat = _telat(item);
    final warna = telat ? AppColors.telat : AppColors.hadir;
    final terkirim = item['notif_status'] == 'sent';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          // kotak tanggal
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
                color: telat ? AppColors.telatBg : AppColors.hadirBg,
                borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text(DateFormat('d').format(w),
                  style: TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800, color: warna)),
              Text(DateFormat('MMM', 'id_ID').format(w).toUpperCase(),
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: warna)),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(DateFormat('EEEE', 'id_ID').format(w),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                  'Tiba ${DateFormat('HH:mm').format(w)} WIB · ${item['jarak_meter']} m',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: telat ? AppColors.telatBg : AppColors.hadirBg,
                  borderRadius: BorderRadius.circular(20)),
              child: Text(telat ? 'Terlambat' : 'Tepat waktu',
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700, color: warna)),
            ),
            const SizedBox(height: 6),
            Icon(
                terkirim
                    ? Icons.mark_chat_read_outlined
                    : Icons.error_outline_rounded,
                size: 18,
                color: terkirim ? AppColors.muted : AppColors.telat),
          ]),
        ]),
      ),
    );
  }
}
