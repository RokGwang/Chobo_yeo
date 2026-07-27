import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'result_geumhak.dart';
import 'result_okryong.dart';
import 'result_shingwan.dart';
import 'result_wolsong.dart';
import 'result_woongjin.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DongGongjuPage extends StatefulWidget {
  const DongGongjuPage({super.key});

  @override
  State<DongGongjuPage> createState() => _DongGongjuPageState();
}

class _DongGongjuPageState extends State<DongGongjuPage> {
  List<Map<String, dynamic>> dongList = [];

  // 화면에 표시할 동 목록
  final List<String> targetDongList = [
    '웅진동',
    '신관동',
    '금학동',
    '옥룡동',
    '월송동',
  ];

  // 🎨 각 동의 로컬 매력을 살릴 미학적 메타데이터 정의
  final Map<String, Map<String, dynamic>> gongjuMeta = {
    '웅진동': {
      'tag': '👑 백제 유적 중심',
      'desc': '무령왕릉과 공산성을 품은 역사의 숨결',
      'colors': [const Color(0xff6366f1), const Color(0xffa855f7)], // 인디고 -> 퍼플
    },
    '신관동': {
      'tag': '🔥 대학가 & 중심가',
      'desc': '공주대 중심의 활기찬 문화와 젊음의 거리',
      'colors': [const Color(0xfff43f5e), const Color(0xfffb923c)], // 로즈 -> 오렌지
    },
    '금학동': {
      'tag': '🌿 청정 생태 힐링',
      'desc': '금학생태공원과 맑은 자연이 함께하는 곳',
      'colors': [const Color(0xff0ea5e9), const Color(0xff22c55e)], // 스카이 -> 그린
    },
    '옥룡동': {
      'tag': '🏡 정겨운 로컬 동네',
      'desc': '전통적인 따뜻함과 여유로운 일상이 흐르는 곳',
      'colors': [const Color(0xff3b82f6), const Color(0xff6366f1)], // 블루 -> 인디고
    },
    '월송동': {
      'tag': '📈 신흥 주거 밸리',
      'desc': '깔끔한 신도시 인프라로 도약하는 스마트 스팟',
      'colors': [const Color(0xffeab308), const Color(0xfff97316)], // 옐로우 -> 오렌지
    },
  };

  @override
  void initState() {
    super.initState();
    fetchDongData();
  }

  // ⚙️ 백엔드 API 연동 로직 (점수 제거 및 날씨 상태 추출 고도화)
  Future<void> fetchDongData() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    final weatherUrl = Uri.parse('${baseUrl}gongju_weather.php');
    final staticUrl = Uri.parse('${baseUrl}gongju_static_data.php');

    final weatherResponse = await http.get(weatherUrl);
    final staticResponse = await http.get(staticUrl);

    if (weatherResponse.statusCode == 200 && staticResponse.statusCode == 200) {
      final weatherData = jsonDecode(weatherResponse.body);
      final staticData = jsonDecode(staticResponse.body);

      Map<String, dynamic> weatherMap = Map<String, dynamic>.from(weatherData['weather']);

      Map<String, dynamic> childMap = {};
      if (staticData['child5'] != null) {
        childMap = Map<String, dynamic>.from(staticData['child5']);
      }

      Map<String, dynamic> silverMap = {};
      if (staticData['silver5'] != null) {
        silverMap = Map<String, dynamic>.from(staticData['silver5']);
      }

      List<Map<String, dynamic>> temp = [];

      for (String dong in targetDongList) {
        int gyoCount = 0;
        int silverCount = silverMap[dong] ?? 0;
        int childCount = childMap[dong] ?? 0;

        Map<String, dynamic>? weather;
        if (dong == '웅진동') weather = weatherMap['웅진동'];
        else if (dong == '신관동') weather = weatherMap['신관동'];
        else if (dong == '금학동') weather = weatherMap['금학동'];
        else if (dong == '옥룡동') weather = weatherMap['옥룡동'];
        else if (dong == '월송동') weather = weatherMap['월송동'];

        String weatherState = '맑음';
        String tempValue = '--';

        if (weather != null) {
          String rainType = weather['rainType'];
          if (rainType == '1') weatherState = '비';
          else if (rainType == '2') weatherState = '비/눈';
          else if (rainType == '3') weatherState = '눈';
          else if (rainType == '4') weatherState = '소나기';

          tempValue = '${weather['temperature']}';
        }

        temp.add({
          'dong': dong,
          'count': gyoCount,
          'silver': silverCount,
          'child': childCount,
          'tempValue': tempValue,       // 기온 숫자값만 따로 분리 분배
          'weatherState': weatherState, // 실시간 상태 텍스트 분배
        });
      }

      setState(() {
        dongList = temp;
      });
    }
  }

  // ☀️ 날씨 텍스트에 매칭되는 트렌디 아이콘 및 색상 추출기
  IconData _getWeatherIcon(String state) {
    switch (state) {
      case '비': return Icons.umbrella_rounded;
      case '비/눈': return Icons.grain_rounded;
      case '눈': return Icons.ac_unit_rounded;
      case '소나기': return Icons.thunderstorm_rounded;
      case '맑음':
      default: return Icons.wb_sunny_rounded;
    }
  }

  Color _getWeatherColor(String state) {
    switch (state) {
      case '비':
      case '소나기': return const Color(0xff2563eb);
      case '비/눈':
      case '눈': return const Color(0xff38bdf8);
      case '맑음':
      default: return const Color(0xffea580c);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8fafc),
      appBar: AppBar(
        title: const Text(
          '드라이브 동네 선택!',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.0,
            color: Color(0xff0f172a),
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xfff8fafc),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Color(0xff334155),
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: dongList.isEmpty
          ? const Center(
        child: CircularProgressIndicator(
          color: Color(0xff2563eb),
          strokeWidth: 3,
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        physics: const BouncingScrollPhysics(),
        itemCount: dongList.length,
        itemBuilder: (context, index) {
          final item = dongList[index];
          final String dongName = item['dong'];
          final String state = item['weatherState'];

          final meta = gongjuMeta[dongName] ?? {
            'tag': '📍 공주시 지역',
            'desc': '아름다운 공주의 매력적인 동네',
            'colors': [const Color(0xff64748b), const Color(0xff475569)],
          };
          final List<Color> gradientColors = meta['colors'];

          return Container(
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: gradientColors[0].withOpacity(0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(32),
                onTap: () {
                  if (item['dong'] == '웅진동') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultWoongjinPage(
                            region: 'gongju',
                            phpPrefix: 'wj'
                        )));
                  } else if (item['dong'] == '신관동') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultShingwanPage(
                            region: 'gongju',
                            phpPrefix: 'sk'
                        )));
                  } else if (item['dong'] == '금학동') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultGeumhakPage(
                            region: 'gongju',
                            phpPrefix: 'gh'
                        )));
                  } else if (item['dong'] == '옥룡동') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultOkryongPage(
                            region: 'gongju',
                            phpPrefix: 'ok'
                        )));
                  } else if (item['dong'] == '월송동') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultWolsongPage(
                            region: 'gongju',
                            phpPrefix: 'ws'
                        )));
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 상단부 : 메인 정보 바 (점수판 삭제 후 실시간 날씨 위젯 대체 적용)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: gradientColors,
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(Icons.explore_rounded, size: 24, color: Colors.white),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: gradientColors[0].withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    meta['tag'],
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: gradientColors[0]),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  dongName,
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xff0f172a), letterSpacing: -0.5),
                                ),
                              ],
                            ),
                          ),
                          // 🌤️ 실시간 날씨 통합 인디케이터 (우측 상단 앵커링)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: _getWeatherColor(state).withOpacity(0.06),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _getWeatherIcon(state),
                                  size: 18,
                                  color: _getWeatherColor(state),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${item['tempValue']}°C',
                                  style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xff0f172a),
                                      letterSpacing: -0.3
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),
                      Text(meta['desc'], style: TextStyle(fontSize: 13, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),

                      // 중간 분리선
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Divider(color: Colors.grey.shade100, height: 1),
                      ),

                      // 하단 대시보드 메트릭스 (날씨 칩 제외, 원형 교차로 및 보호구역 배치)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildDashboardChip(Icons.loop_rounded, '교차로', '${item['count']}개', const Color(0xff64748b)),
                          _buildDashboardChip(Icons.elderly_rounded, '노인 보호구역', '${item['silver']}개', const Color(0xffe11d48)),
                          _buildDashboardChip(Icons.child_care_rounded, '어린이 보호구역', '${item['child']}개', const Color(0xff16a34a)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // 내부 인포그래픽 대시보드 칩 빌더
  Widget _buildDashboardChip(IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xfff8fafc),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xffe2e8f0), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text('$label ', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xff64748b))),
          Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xff0f172a))),
        ],
      ),
    );
  }
}