import 'package:chobo_yeo/nonsan/dong_nonsan_page.dart';
import 'package:flutter/material.dart';

import 'cheonan/dong_cheonan_page.dart';
import 'asan/dong_asan_page.dart';
import 'gongju/dong_gongju_page.dart';
import 'seosan/dong_seosan_page.dart';
import 'dangjin/dong_dangjin_page.dart';
import 'gyeryong/dong_gyeryong_page.dart';
import 'boryeong/dong_boryeong_page.dart';

class ZiyeokPage extends StatelessWidget {
  const ZiyeokPage({super.key});

  // 지역 페이지 이동 함수
  void _navigateToDongPage(BuildContext context, String item) {
    Widget targetPage;
    if (item == '천안') {
      targetPage = const DongPage();
    } else if (item == '아산') {
      targetPage = const DongAsanPage();
    } else if (item == '공주') {
      targetPage = const DongGongjuPage();
    } else if (item == '보령') {
      targetPage = const DongBoryeongPage();
    } else if (item == '당진') {
      targetPage = const DongDangjinPage();
    } else if (item == '논산') {
      targetPage = const DongNonsanPage();
    } else if (item == '서산') {
      targetPage = const DongSeosanPage();
    } else if (item == '계룡') {
      targetPage = const DongGyeryongPage();
    } else {
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => targetPage),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff5f7fa),
      appBar: AppBar(
        title: const Text(
          '충청도',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
            color: Color(0xff1e293b),
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xfff5f7fa),
        elevation: 0,
        automaticallyImplyLeading: false, // 👈 뒤로 가기 버튼 자동 생성 방지 및 완전 삭제
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 지도 섹션 타이틀 영역
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.map_rounded, color: Color(0xff3b82f6), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    '지역 선택하기',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xff1e293b).withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),

            // 인터랙티브 지도 컨테이너
            Container(
              height: 420, // 👈 하단 카드가 사라진 만큼 지도를 더 시원하게 볼 수 있도록 세로폭을 키웠습니다.
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  )
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: InteractiveViewer(
                  maxScale: 3.5,
                  minScale: 1.0,
                  boundaryMargin: EdgeInsets.zero,
                  child: Stack(
                    children: [
                      // 1. 배경 지도 이미지
                      Positioned.fill(
                        child: Image.asset(
                          'assets/chungnam_map.png',
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.blue.shade50, Colors.green.shade50],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  '지도 이미지를 등록해 주세요\n(assets/chungnam_map.png)',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      Positioned.fill(
                        child: Container(color: Colors.white.withOpacity(0.02)),
                      ),

                      // 2. 지도 위 입체 마커 매핑 (투명도 20% 적용 상태)
                      _buildMapPin(context, '당진', top: 100, left: 80),
                      _buildMapPin(context, '서산', top: 130, left: 40),
                      _buildMapPin(context, '보령', top: 235, left: 65),

                      _buildMapPin(context, '아산', top: 120, left: 130),
                      _buildMapPin(context, '천안', top: 120, left: 170),
                      _buildMapPin(context, '공주', top: 190, left: 140),

                      _buildMapPin(context, '계룡', top: 230, left: 170),
                      _buildMapPin(context, '논산', top: 260, left: 160),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24), // 깔끔한 하단 여백 연출
          ],
        ),
      ),
    );
  }

  // 지도 위에 고정될 세련된 3D 핀 스타일 마커 위젯 (투명도 20% 포함)
  Widget _buildMapPin(BuildContext context, String label,
      {required double top, required double left, bool isCenter = false}) {
    return Positioned(
      top: top,
      left: left,
      child: GestureDetector(
        onTap: () => _navigateToDongPage(context, label),
        child: Opacity(
          opacity: 0.8, // 투명도 20% 첨가 (80% 불투명도)
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isCenter
                        ? [const Color(0xff2563eb), const Color(0xff1d4ed8)]
                        : [const Color(0xffffffff), const Color(0xfff8fafc)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: isCenter ? Colors.transparent : const Color(0xffe2e8f0),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 7,
                      color: isCenter ? Colors.white : const Color(0xff3b82f6),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        color: isCenter ? Colors.white : const Color(0xff0f172a),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 2,
                height: 5,
                color: isCenter ? const Color(0xff1d4ed8) : const Color(0xffcbd5e1),
              ),
              Container(
                width: 6,
                height: 2,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}