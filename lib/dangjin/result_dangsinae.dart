import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'test4.dart';
import '../fullscreen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ResultDangjinSinaePage extends StatefulWidget {
  final String region;
  final String phpPrefix;

  const ResultDangjinSinaePage({
    super.key,
    this.region = 'dangjin',
    this.phpPrefix = 'dj'
  });

  @override
  State<ResultDangjinSinaePage> createState() => _ResultDangjinSinaePageState();
}

class _ResultDangjinSinaePageState extends State<ResultDangjinSinaePage> {
  NaverMapController? _mapController;
  List<Map<String, dynamic>> zoneList = [];
  bool isLoading = true;
  String? errorMessage;
  String? lastUpdateTime;

  String weatherState = '';
  String temperature = '';
  int childCount = 0;
  int silverCount = 0;
  int gyoCount = 0;

  static const double _dangjinLat = 36.8904;
  static const double _dangjinLng = 126.6454;

  @override
  void initState() {
    super.initState();
    fetchAllData();
  }

  Future<void> fetchAllData() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    // 공통 score.php 호출로 변경 (dangjin 경로)
    final Uri scoreUrl = Uri.parse('${baseUrl}score.php?region=${widget.region}&php_prefix=${widget.phpPrefix}');
    final Uri staticUrl = Uri.parse('${baseUrl}dangjin_static_data.php');
    final Uri weatherUrl = Uri.parse('${baseUrl}dangjin_weather.php');

    try {
      final results = await Future.wait([
        http.get(scoreUrl),
        http.get(staticUrl),
        http.get(weatherUrl),
      ]);

      final scoreRes = results[0];
      final staticRes = results[1];
      final weatherRes = results[2];

      if (scoreRes.statusCode == 200) {
        final scoreData = jsonDecode(scoreRes.body);
        if (scoreData['success'] == true) {
          zoneList = List<Map<String, dynamic>>.from(scoreData['data']);
        } else {
          throw Exception("데이터 로드 실패");
        }
      }

      if (staticRes.statusCode == 200) {
        final staticData = jsonDecode(staticRes.body);
        final silverMap = staticData['silver1'] as Map<String, dynamic>? ?? {};
        final childMap = staticData['child1'] as Map<String, dynamic>? ?? {};
        silverCount = silverMap['당진시내'] ?? silverMap['당진동'] ?? 0;
        childCount = childMap['당진시내'] ?? childMap['당진동'] ?? 0;
      }

      if (weatherRes.statusCode == 200) {
        final weatherData = jsonDecode(weatherRes.body);
        final weatherMap = weatherData['weather'] as Map<String, dynamic>? ?? {};
        final dangjinWeather = weatherMap['당진시내'] ?? weatherMap['당진동'] ?? {};
        final rainType = dangjinWeather['rainType']?.toString() ?? '0';
        temperature = dangjinWeather['temperature']?.toString() ?? '-';

        if (rainType == '1') {
          weatherState = '비';
        } else if (rainType == '2') {
          weatherState = '비/눈';
        } else if (rainType == '3') {
          weatherState = '눈';
        } else if (rainType == '4') {
          weatherState = '소나기';
        } else {
          weatherState = '맑음';
        }
      }

      setState(() {
        isLoading = false;
        lastUpdateTime = DateFormat('HH:mm:ss').format(DateTime.now());
      });
    } catch (e) {
      setState(() {
        errorMessage = "데이터를 불러올 수 없습니다: $e";
        isLoading = false;
      });
    }
  }

  bool _isGood(double score) => score < 7.5;

  double _getScore(Map<String, dynamic> z) =>
      double.tryParse(z['current_risk_score']?.toString() ?? '0.0') ?? 0.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          '당진시내',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () {
              setState(() {
                isLoading = true;
                errorMessage = null;
              });
              fetchAllData();
            },
          )
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 15), textAlign: TextAlign.center),
        ),
      );
    }

    // 불당동 표준 스펙인 GOOD / BAD 리스트 분할 및 위험 점수 기준 오름차순 정렬 적용
    final goodList = zoneList
        .where((z) => _isGood(_getScore(z)))
        .toList()
      ..sort((a, b) => _getScore(a).compareTo(_getScore(b)));

    final badList = zoneList
        .where((z) => !_isGood(_getScore(z)))
        .toList()
      ..sort((a, b) => _getScore(a).compareTo(_getScore(b)));

    final Color weatherColor = weatherState == '맑음' ? Colors.green : const Color(0xFFF9A825);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Live 연동 배너
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 20),
            color: Colors.green.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.radar, color: Colors.green, size: 16),
                    SizedBox(width: 6),
                    Text(
                      "공공데이터 Live 연동 중",
                      style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ],
                ),
                Text(
                  "최근 갱신: $lastUpdateTime",
                  style: const TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ),

          // 🛠️ [지도 영역 변경]: 가짜 회색 뷰를 완전 제거하고 네이버 미니 지도 인터페이스 및 확장 액션 버튼 배치
          Container(
            margin: const EdgeInsets.all(16),
            height: 220,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Stack(
              children: [
                NaverMap(
                  options: const NaverMapViewOptions(
                    initialCameraPosition: NCameraPosition(
                      target: NLatLng(_dangjinLat, _dangjinLng), // 당진시내 기준 중심점 바인딩
                      zoom: 13.2,
                    ),
                    activeLayerGroups: [
                      NLayerGroup.traffic, // 실시간 교통 혼잡 흐름 레이어 활성화
                    ],
                    indoorEnable: false,
                    locationButtonEnable: false,
                    compassEnable: false,
                  ),
                  onMapReady: (controller) {
                    _mapController = controller;
                  },
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: FloatingActionButton.small(
                    heroTag: "btn_zoom_full_dangjin",
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                    elevation: 4,
                    tooltip: '전체화면으로 당진시내 혼잡도 보기',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FullScreenMapPage(dongName: "당진시내"),
                        ),
                      );
                    },
                    child: const Icon(Icons.fullscreen_rounded, size: 26),
                  ),
                ),
              ],
            ),
          ),

          // 어린이 / 노인 보호 구역 정보 결합 뷰
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('🧒 어린이 보호 구역 : $childCount개', style: const TextStyle(fontSize: 14, color: Colors.orange, fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text('👴 노인 보호 구역 : $silverCount개', style: const TextStyle(fontSize: 14, color: Colors.teal, fontWeight: FontWeight.w500)),
              ],
            ),
          ),

          // 날씨 알리미
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 4),
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
                children: [
                  const TextSpan(text: '당진시내 현재 날씨 "'),
                  TextSpan(
                    text: weatherState,
                    style: TextStyle(color: weatherColor),
                  ),
                  const TextSpan(text: '"입니다.'),
                ],
              ),
            ),
          ),

          // 오늘의 기온
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 4),
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                children: [
                  const TextSpan(text: '오늘의 기온은 "', style: TextStyle(color: Colors.black87)),
                  TextSpan(
                    text: '$temperature°C',
                    style: const TextStyle(color: Colors.green),
                  ),
                  const TextSpan(text: '"입니다.', style: TextStyle(color: Colors.black87)),
                ],
              ),
            ),
          ),

          // 날씨 조건 텍스트
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 30),
            child: Text(
              weatherState == '맑음' ? '드라이브하기 좋은 날씨입니다!' : '안전운전 하세요!',
              style: TextStyle(
                fontSize: 14,
                color: weatherState == '맑음' ? Colors.blue : Colors.redAccent,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          // ───── GOOD 섹션 ─────
          if (goodList.isNotEmpty) ...[
            _buildSectionHeader(
              icon: Icons.check_circle,
              label: '도로위험지수 GOOD',
              count: goodList.length,
              color: Colors.green,
              bgColor: Colors.green.shade50,
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: goodList.length,
              itemBuilder: (context, index) {
                return _buildZoneCard(goodList[index]);
              },
            ),
            const SizedBox(height: 8),
          ],

          // ───── BAD 섹션 ─────
          if (badList.isNotEmpty) ...[
            _buildSectionHeader(
              icon: Icons.warning_rounded,
              label: '도로위험지수 BAD',
              count: badList.length,
              color: Colors.red,
              bgColor: Colors.red.shade50,
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: badList.length,
              itemBuilder: (context, index) {
                return _buildZoneCard(badList[index]);
              },
            ),
            const SizedBox(height: 8),
          ],

          if (goodList.isEmpty && badList.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('데이터가 없습니다.', style: TextStyle(color: Colors.grey))),
            ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count개 구역',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
            ),
          ),
        ],
      ),
    );
  }

  // 🛠️ [구역 카드 변경]: 불당동 표준 규격 설계 매핑 (ListView 외부 분리 및 구조 고도화)
  Widget _buildZoneCard(Map<String, dynamic> zone) {
    final name = zone['name'] ?? '알 수 없는 구역';
    final double score =
        double.tryParse(zone['current_risk_score']?.toString() ?? '0.0') ?? 0.0;

    // 각 백엔드 데이터 테이블 내 위도/경도 파싱 추출 (오류 유스케이스 발생 시 당진 중심좌표 자동 대입)
    final double lat = double.tryParse(zone['lat']?.toString() ?? '36.8904') ?? 36.8904;
    final double lng = double.tryParse(zone['lng']?.toString() ?? '126.6454') ?? 126.6454;

    Color statusColor;
    String statusText;
    String statusIcon;

    if (score >= 20.0) {
      statusColor = Colors.red;
      statusText = "사고 다발 지역 (우회 권장)";
      statusIcon = "🚨";
    } else if (score >= 7.5) {
      statusColor = Colors.orange;
      statusText = "주의 (서행)";
      statusIcon = "⚠️";
    } else {
      statusColor = Colors.green;
      statusText = "안전 (원활)";
      statusIcon = "✨";
    }

    return InkWell(
      onTap: () {
        // 🛠️ [수정]: 기존 컨테이너를 누르면 정방향 파라미터(이름, 위도, 경도)를 적재하여 test.dart(TestPage)로 라우팅 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Test4Page(
              name: name,
              lat: lat,
              lng: lng,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border(left: BorderSide(color: statusColor, width: 6)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(statusIcon, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 6),
                  Text(
                    statusText,
                    style: TextStyle(fontSize: 16, color: statusColor, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  Text(
                    "${score.toStringAsFixed(2)} 점",
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}