import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const QWRApp());
}

class QWRApp extends StatelessWidget {
  const QWRApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'QWR Companion',
      home: const HomeScreen(),
    );
  }
}