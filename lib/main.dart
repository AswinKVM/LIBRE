import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const SugarDashApp());
}

class SugarDashApp extends StatelessWidget {
  const SugarDashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SugarDash',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF15141F),
        colorScheme: ThemeData.dark().colorScheme.copyWith(
              primary: const Color(0xFFB37FEB),
            ),
      ),
      home: const LoginScreen(),
    );
  }
}
