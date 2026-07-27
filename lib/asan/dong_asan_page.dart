import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'result_baebang.dart';
import 'result_dunpo.dart';
import 'result_onyang.dart';
import 'result_sinchang.dart';
import 'result_tangjung.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class DongAsanPage extends StatefulWidget {
  const DongAsanPage({super.key});

  @override
  State<DongAsanPage> createState() => _DongAsanPageState();
}

class _DongAsanPageState extends State<DongAsanPage> {

  bool isLoading = true;

  Map<String, String> weatherStateMap = {};
  Map<String, String> temperatureMap = {};
  Map<String, int> childCountMap = {};
  Map<String, int> silverCountMap = {};
  Map<String, int> gyoCountMap = {};

  final List<Map<String, dynamic>> dongMeta = [
    {
      'dong': '탕정면',
      'tag': '🔬 디스플레이 시티',
      'desc': '첨단 기술과 트렌디한 신도시가 공존하는 곳',
      'colors': [const Color(0xff6366f1), const Color(0xffa855f7)],
    },
    {
      'dong': '온양온천',
      'tag': '♨️ 힐링 온천수',
      'desc': '역사와 전통이 살아 숨 쉬는 국내 최고의 온천 휴양지',
      'colors': [const Color(0xfff43f5e), const Color(0xfffb923c)],
    },
    {
      'dong': '배방읍',
      'tag': '📈 눈부신 성장',
      'desc': '교통의 중심지이자 젊은 활력이 넘치는 대규모 주거지',
      'colors': [const Color(0xff0ea5e9), const Color(0xff22c55e)],
    },
    {
      'dong': '신창면',
      'tag': '🎓 캠퍼스 라이프',
      'desc': '대학가가 주는 활기참과 다문화의 매력이 가득한 동네',
      'colors': [const Color(0xff3b82f6), const Color(0xff6366f1)],
    },
    {
      'dong': '둔포면',
      'tag': '🏭 테크노밸리',
      'desc': '산업 발전을 선도하는 활기차고 스마트한 거점 밸리',
      'colors': [const Color(0xffeab308), const Color(0xfff97316)],
    },
  ];

  @override
  void initState() {
    super.initState();
    fetchAllData();
  }

  Future<void> fetchAllData() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    final Uri staticUrl = Uri.parse('${baseUrl}asan_static_data.php');
    final Uri weatherUrl = Uri.parse('${baseUrl}asan_weather.php');

    try {
      final responses = await Future.wait([
        http.get(staticUrl),
        http.get(weatherUrl),
      ]);

      final staticRes = responses[0];
      final weatherRes = responses[1];

      // 어린이 / 노인 보호구역
      if (staticRes.statusCode == 200) {
        final staticData = jsonDecode(staticRes.body);
        final silverMap = staticData['silver1'] as Map<String, dynamic>? ?? {};
        final childMap = staticData['child1'] as Map<String, dynamic>? ?? {};
        for (final meta in dongMeta) {
          final dong = meta['dong'] as String;
          silverCountMap[dong] = silverMap[dong] ?? 0;
          childCountMap[dong] = childMap[dong] ?? 0;
          gyoCountMap[dong] = 0; // 교차로 데이터 없음 (추후 추가 대비 0 유지)
        }
      }

      // 날씨
      if (weatherRes.statusCode == 200) {
        final weatherData = jsonDecode(weatherRes.body);
        final weatherMap = weatherData['weather'] as Map<String, dynamic>? ?? {};
        for (final meta in dongMeta) {
          final dong = meta['dong'] as String;
          final w = weatherMap[dong] as Map<String, dynamic>? ?? {};
          final rainType = w['rainType']?.toString() ?? '0';
          temperatureMap[dong] = w['temperature']?.toString() ?? '-';

          if (rainType == '1') {
            weatherStateMap[dong] = '비';
          } else if (rainType == '2') {
            weatherStateMap[dong] = '비/눈';
          } else if (rainType == '3') {
            weatherStateMap[dong] = '눈';
          } else if (rainType == '4') {
            weatherStateMap[dong] = '소나기';
          } else {
            weatherStateMap[dong] = '맑음';
          }
        }
      }

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
    }
  }

  IconData _getWeatherIcon(String state) {
    switch (state) {
      case '비': return Icons.umbrella_rounded;
      case '비/눈': return Icons.grain_rounded;
      case '눈': return Icons.ac_unit_rounded;
      case '소나기': return Icons.thunderstorm_rounded;
      default: return Icons.wb_sunny_rounded;
    }
  }

  Color _getWeatherColor(String state) {
    switch (state) {
      case '비':
      case '소나기': return const Color(0xff2563eb);
      case '비/눈':
      case '눈': return const Color(0xff38bdf8);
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
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: Color(0xff2563eb),
          strokeWidth: 3,
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        physics: const BouncingScrollPhysics(),
        itemCount: dongMeta.length,
        itemBuilder: (context, index) {
          final item = dongMeta[index];
          final String dong = item['dong'] as String;
          final List<Color> gradientColors = item['colors'] as List<Color>;
          final String state = weatherStateMap[dong] ?? '맑음';
          final String temp = temperatureMap[dong] ?? '-';
          final int child = childCountMap[dong] ?? 0;
          final int silver = silverCountMap[dong] ?? 0;
          final int gyo = gyoCountMap[dong] ?? 0;

          return Container(
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: gradientColors[0].withOpacity(0.08),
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
                  if (dong == '배방읍') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultBaebangPage(
                            region: 'asan',
                            phpPrefix: 'bd'
                        )));
                  } else if (dong == '온양온천') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultOnyangPage(
                            region: 'asan',
                            phpPrefix: 'oy'
                        )));
                  } else if (dong == '탕정면') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultTangjungPage(
                            region: 'asan',
                            phpPrefix: 'tg'
                        )));
                  } else if (dong == '신창면') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultSinchangPage(
                            region: 'asan',
                            phpPrefix: 'sc'
                        )));
                  } else if (dong == '둔포면') {
                    Navigator.push(context, MaterialPageRoute(
                        builder: (context) => const ResultDunpoPage(
                            region: 'asan',
                            phpPrefix: 'dp'
                        )));
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      // 상단: 아이콘 + 태그 + 동 이름 + 날씨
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
                                    item['tag'] as String,
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: gradientColors[0]),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  dong,
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xff0f172a), letterSpacing: -0.5),
                                ),
                              ],
                            ),
                          ),
                          // 날씨 인디케이터
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: _getWeatherColor(state).withOpacity(0.06),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(_getWeatherIcon(state), size: 18, color: _getWeatherColor(state)),
                                const SizedBox(width: 6),
                                Text(
                                  '$temp°C',
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xff0f172a), letterSpacing: -0.3),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),
                      Text(
                        item['desc'] as String,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade500, fontWeight: FontWeight.w500),
                      ),

                      // 구분선
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Divider(color: Colors.grey.shade100, height: 1),
                      ),

                      // 하단 칩
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildDashboardChip(Icons.loop_rounded, '교차로', '${gyo}개', const Color(0xff64748b)),
                          _buildDashboardChip(Icons.elderly_rounded, '노인 보호구역', '${silver}개', const Color(0xffe11d48)),
                          _buildDashboardChip(Icons.child_care_rounded, '어린이 보호구역', '${child}개', const Color(0xff16a34a)),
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