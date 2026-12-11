import 'package:flutter/material.dart';
import 'package:local_eye/Pages/onboarding_scaffold.dart';

import 'Pages/home_page.dart';
import 'Pages/initial_page.dart';
import 'Pages/scan_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final cameraUrl = prefs.getString('camera_url');
  final token = prefs.getString('token');
  final isPaired = (cameraUrl?.isNotEmpty ?? false) && (token?.isNotEmpty ?? false);

  runApp(MyApp(isPaired: isPaired));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.isPaired});
  final bool isPaired;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'LocalEye',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: isPaired ? const HomePage() : const InitialPage(),
      routes: {
        '/initial': (context) => InitialPage(),
        '/home' :(context) => const HomePage(),
        '/onboarding-scaffold' :(context) => OnboardingScaffold(initialIndex: 0,),
        '/first-Page' :(context) => OnboardingScaffold(initialIndex: 1,),
        '/second-page' :(context) => OnboardingScaffold(initialIndex: 2,),
        '/third-page' :(context) => OnboardingScaffold(initialIndex: 3,),
        '/Scan-QR' :(context) => const ScanPage(),
      },
    );
    return app;
  }
}
