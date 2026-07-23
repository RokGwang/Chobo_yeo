import 'dart:async';
import 'package:flutter/material.dart';
import 'main.dart';

class LoadingPage extends StatefulWidget {
  const LoadingPage({super.key});

  @override
  State<LoadingPage> createState() => _LoadingPageState();
}

class _LoadingPageState extends State<LoadingPage> {

  @override
  void initState() {
    super.initState();

    // 3초 후 메인 페이지로 이동
    Timer(const Duration(seconds: 3), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const SplitButtonPage(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // ✅ 배경색 변경
      body: Center(
        child: Image.asset(
          'assets/logo.png',
          width: 300, // ✅ 20% 증가 (150 → 180)
        ),
      ),
    );
  }
}