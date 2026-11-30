import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'theme.dart';
import 'services/api_service.dart';
import 'pages/login_page.dart';
import 'pages/home_page.dart';
import 'pages/riwayat_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID'); // agar tanggal tampil dalam Bahasa Indonesia
  runApp(const AbsensiApp());
}

class AbsensiApp extends StatelessWidget {
  const AbsensiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Absensi Regina Pacis',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const SplashGate(),
      routes: {
        '/login': (_) => const LoginPage(),
        '/home': (_) => const HomePage(),
        '/riwayat': (_) => const RiwayatPage(),
      },
    );
  }
}

/// Cek token tersimpan: kalau ada langsung ke Beranda, kalau tidak ke Login.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key});

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  @override
  void initState() {
    super.initState();
    _cek();
  }

  Future<void> _cek() async {
    final token = await ApiService.getToken();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, token == null ? '/login' : '/home');
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
