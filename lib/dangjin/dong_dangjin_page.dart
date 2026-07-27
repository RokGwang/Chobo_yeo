import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'result_dangsinae.dart';
import 'result_songak.dart';
import 'result_songsan.dart';
import 'result_sinpyeong.dart';
import 'result_hapdeok.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DongDangjinPage extends StatefulWidget {
  const DongDangjinPage({super.key});

  @override
  State<DongDangjinPage> createState() => _DongDangjinPageState();
}

class _DongDangjinPageState extends State<DongDangjinPage> {
  List<Map<String, dynamic>> dongList = [];

  // 화면에 표시할 동 목록
  final List<String> targetDongList = [
    '당진시내',
    '송악읍',
    '송산면',
    '신평면',
    '합덕읍',
  ];

  // 🎨 각 동의 로컬 매력을 살릴 미학적 메타데이터 정의 (당진 맞춤형 크리에이티브)
  final Map<String, Map<String, dynamic>> dangjinMeta = {
    '당진시내': {
      'tag': '🏢 행정 & 상권 중심',
      'desc': '당진시의 트렌디한 인프라와 라이프스타일의 중심',
      'colors': [const Color(0xff6366f1), const Color(0xffa855f7)], // 인디고 -> 퍼플
    },
    '송악읍': {
      'tag': '⚓ 황해 경제의 관문',
      'desc': '서해대교와 당진항을 중심으로 도약하는 산업 스팟',
      'colors': [const Color(0xfff43f5e), const Color(0xfffb923c)], // 로즈 -> 오렌지
    },
    '송산면': {
      'tag': '🏭 첨단 정밀 산업밸리',
      'desc': '현대제철 인프라와 친환경 산단이 공존하는 곳',
      'colors': [const Color(0xff0ea5e9), const Color(0xff22c55e)], // 스카이 -> 그린
    },
    '신평면': {
      'tag': '🌾 삽교호 관광명소',
      'desc': '바다와 호수, 정겨운 해어름 공원이 반기는 힐링 존',
      'colors': [const Color(0xff3b82f6), const Color(0xff6366f1)], // 블루 -> 인디고
    },
    '합덕읍': {
      'tag': '⛪ 역사 문화 제방',
      'desc': '합덕제 연꽃과 솔뫼성지가 품은 깊고 고요한 여정',
      'colors': [const Color(0xffeab308), const Color(0xfff97316)], // 옐로우 -> 오렌지
    },
  };

  @override
  void initState() {
    super.initState();
    fetchDongData();
  }

  // ⚙️ 백엔드 API 연동 로직 (기준점에 맞춰 점수 제거 및 기온·상태 추출 일치화)
  Future<void> fetchDongData() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    final staticUrl = Uri.parse('${baseUrl}dangjin_static_data.php');
    final weatherUrl = Uri.parse('${baseUrl}dangjin_weather.php');

    final staticResponse = await http.get(staticUrl);
    final weatherResponse = await http.get(weatherUrl);

    if (staticResponse.statusCode == 200 && weatherResponse.statusCode == 200) {
      final staticData = jsonDecode(staticResponse.body);
      final weatherData = jsonDecode(weatherResponse.body);

      Map<String, dynamic> childMap = {};
      if (staticData['child1'] != null) {
        childMap = Map<String, dynamic>.from(staticData['child1']);
      }

      Map<String, dynamic> silverMap = {};
      if (staticData['silver1'] != null) {
        silverMap = Map<String, dynamic>.from(staticData['silver1']);
      }

      Map<String, dynamic> weatherMap = {};
      if (weatherData['weather'] != null) {
        weatherMap = Map<String, dynamic>.from(weatherData['weather']);
      }

      List<Map<String, dynamic>> temp = [];

      for (String dong in targetDongList) {
        int gyoCount = 0;
        int silverCount = silverMap[dong] ?? 0;
        int childCount = childMap[dong] ?? 0;

        dynamic weatherRaw = weatherMap[dong];
        String weatherState = '맑음';
        String tempValue = '--';

        if (weatherRaw != null && weatherRaw is Map) {
          Map<String, dynamic> weather = Map<String, dynamic>.from(weatherRaw);
          String rainType = weather['rainType'].toString();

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
          'tempValue': tempValue,
          'weatherState': weatherState,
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

          final meta = dangjinMeta[dongName] ?? {
            'tag': '📍 당진시 지역',
            'desc': '아름다운 당진의 매력적인 동네',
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
                  if (item['dong'] == '당진시내') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultDangjinSinaePage(
                            region: 'dangjin',
                            phpPrefix: 'dj'
                        )));
                  } else if (item['dong'] == '송악읍') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultSongakPage(
                            region: 'dangjin',
                            phpPrefix: 's'
                        )));
                  } else if (item['dong'] == '송산면') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultSongsanPage(
                            region: 'dangjin',
                            phpPrefix: 'san'
                        )));
                  } else if (item['dong'] == '신평면') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultSinpyeongPage(
                            region: 'dangjin',
                            phpPrefix: 'sin'
                        )));
                  } else if (item['dong'] == '합덕읍') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultHapdeokPage(
                            region: 'dangjin',
                            phpPrefix: 'hap'
                        )));
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 상단부 : 메인 정보 바 (기본 구조 표준화 적용)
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

                      // 하단 대시보드 메트릭스 (날씨 칩 제외, 인포그래픽 칩 정렬 적용)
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