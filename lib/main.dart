import 'package:flutter/material.dart';
import 'ziyeok_page.dart';
import 'loading.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  /*
  await FlutterNaverMap().init(
    clientId: 'a5ipux8gmz',
  );
   */

  await dotenv.load(fileName: ".env");

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: LoadingPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class SplitButtonPage extends StatelessWidget {
  const SplitButtonPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 🤍 배경화면 전면 화이트 변경
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 🎯 화면 중앙 메인 타이틀 출력
              const Text(
                '초보여 서비스',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Color(0xff0f172a),
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(height: 24),

              // 📍 '지역 기반' 네비게이션 작은 컴팩트 버튼 배치
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ZiyeokPage(),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.map_rounded,
                  size: 18,
                  color: Colors.white,
                ),
                label: const Text(
                  '시작하기',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff2563eb), // 트렌디한 프리미엄 블루 컬러 토큰
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16), // 세련된 라운딩 처리
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}