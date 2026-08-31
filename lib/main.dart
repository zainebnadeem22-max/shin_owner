import 'package:flutter/material.dart';

import 'core/supabase_config.dart';
import 'screens/login/owner_login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SupabaseConfig.initialize();

  runApp(const ShinOwnerApp());
}

class ShinOwnerApp extends StatelessWidget {
  const ShinOwnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SHIN Owner',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090909),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6A00),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const OwnerLoginScreen(),
    );
  }
}

class OwnerHomeScreen extends StatelessWidget {
  const OwnerHomeScreen({super.key});

  static const Color orange = Color(0xFFFF6A00);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090909),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090909),
        elevation: 0,
        title: Row(
          children: [
            Image.asset(
              'assets/images/shin_logo.png',
              height: 38,
            ),
            const SizedBox(width: 12),
            const Text(
              'OWNER',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
      body: const Center(
        child: Text(
          'SHIN OWNER DASHBOARD',
          style: TextStyle(
            color: orange,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}