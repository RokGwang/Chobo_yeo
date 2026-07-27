import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AiZoneRoutePage extends StatefulWidget {
  final String zoneName;
  final String cityName;

  const AiZoneRoutePage({
    super.key,
    required this.zoneName,
    required this.cityName,
  });

  @override
  State<AiZoneRoutePage> createState() => _AiZoneRoutePageState();
}
class ZoneRouteInfo {
  final String name;
  final List<dynamic> guides;
  final int score;
  final String reason;
  final Color color;
  final String key;
  final List<dynamic> riskPoints; // [{index, lat, lng, risk_score, desc}]

  ZoneRouteInfo({
    required this.name,
    required this.guides,
    required this.score,
    required this.reason,
    required this.color,
    required this.key,
    required this.riskPoints,
  });
}

class _AiZoneRoutePageState extends State<AiZoneRoutePage> {
  NaverMapController? _mapController;
  List<ZoneRouteInfo> _recommendedRoutes = [];
  bool _isLoading = false;
  int _selectedRouteIndex = 0;
  String _currentSelectedZone = "";

  final Map<String, List<NLatLng>> _routeCoords = {};

  @override
  @override
  void initState() {
  super.initState();
  _currentSelectedZone = widget.zoneName;
  _fetchZoneRouteData(widget.zoneName, widget.cityName);
  }

  Future<void> _fetchZoneRouteData(String zoneName, String cityName) async {
    setState(() {
      _isLoading = true;
      _recommendedRoutes.clear();
      _routeCoords.clear();
    });

    final String aiServerUrl = dotenv.env['URL'] ?? 'http://127.0.0.1:8000/api/analyze-zone';
    debugPrint('🚀 AI 고도화 하이브리드 엔진 연산 요청: $zoneName 출발');

    try {
      final response = await http.post(
        Uri.parse(aiServerUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'zone_name': zoneName.trim(),'city_name': cityName.trim(),}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final routes = data['routes'] as Map<String, dynamic>;
          List<ZoneRouteInfo> tempRoutes = [];

          final options = {
            'traoptimal': {'name': '🏆 안심 1위 트랙', 'color': Colors.teal},
            'tracomfort': {'name': '🥈 안심 2위 트랙', 'color': Colors.blue},
            'trafast': {'name': '🥉 안심 도전 트랙', 'color': Colors.orange.shade800},
          };

          options.forEach((key, info) {
            if (routes[key] != null) {
              var aiRouteData = routes[key] as Map<String, dynamic>;

              List<NLatLng> coords = (aiRouteData['path'] as List)
                  .map((p) => NLatLng(p[1] as double, p[0] as double))
                  .toList();
              _routeCoords[key] = coords;

              tempRoutes.add(ZoneRouteInfo(
                name: aiRouteData['name'] ?? info['name'] as String,
                guides: aiRouteData['guide'] as List,
                score: aiRouteData['score'] as int,
                reason: aiRouteData['reason'] as String,
                color: info['color'] as Color,
                key: key,
                riskPoints: aiRouteData['risk_points'] ?? [],
              ));
            }
          });

          tempRoutes.sort((a, b) => b.score.compareTo(a.score));

          setState(() {
            _recommendedRoutes = tempRoutes;
            _selectedRouteIndex = 0;
            _currentSelectedZone = zoneName;
          });
        }
      } else {
        debugPrint('❌ 백엔드 분석 거절: ${response.body}');
      }
    } catch (e) {
      debugPrint('🚨 AI 네트워크 엔진 통신 오류: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
      _renderZoneMapOverlays();
    }
  }

  Future<void> _onMapReady(NaverMapController controller) async {
    _mapController = controller;
    _renderZoneMapOverlays();
  }

  Future<void> _renderZoneMapOverlays() async {
    if (_mapController == null) return;
    _mapController?.clearOverlays();
    if (_recommendedRoutes.isEmpty) return;

    final currentRoute = _recommendedRoutes[_selectedRouteIndex];
    final coords = _routeCoords[currentRoute.key];

    if (coords != null && coords.isNotEmpty) {
      // 1. 선택된 코스의 동적 안심 라인 드로잉
      await _mapController?.addOverlay(NPolylineOverlay(
        id: 'zone_route_${currentRoute.key}',
        coords: coords,
        color: currentRoute.color.withValues(alpha: 0.85),
        width: 8,
      ));

      // 2. 가상 동네 내부 고정 출발지 마커
      await _mapController?.addOverlay(NMarker(
        id: 'zone_start',
        position: coords.first,
        caption: const NOverlayCaption(text: '출발지', textSize: 11, color: Colors.black, haloColor: Colors.white),
        iconTintColor: Colors.green,
        size: const Size(35, 35),
      ));

      // 3. 천안 전역 확장 목적지 마커
      await _mapController?.addOverlay(NMarker(
        id: 'zone_goal',
        position: coords.last,
        caption: const NOverlayCaption(text: '목적지', textSize: 11, color: Colors.black, haloColor: Colors.white),
        iconTintColor: Colors.red,
        size: const Size(35, 35),
      ));

      // 4. 경로상 10개의 도로위험지수 점 스팟 오버레이 마킹 (조건별 필터링 기능 고도화)
      for (var point in currentRoute.riskPoints) {
        final int index = point['index'] ?? 0;
        final double lat = point['lat'] as double;
        final double lng = point['lng'] as double;
        final double riskScore = (point['risk_score'] is int)
            ? (point['risk_score'] as int).toDouble()
            : point['risk_score'] as double;

        final String? riskDesc = point['desc'];
        final bool isHighRisk = riskScore >= 10.0;

        final marker = NMarker(
          id: 'risk_spot_${currentRoute.key}_$index',
          position: NLatLng(lat, lng),
          // 📍 [조건 부여] 10점 미만은 크기를 0으로 하여 마커 이미지를 완전히 숨김
          size: isHighRisk ? const Size(16, 16) : const Size(1, 1),
          iconTintColor: Colors.orange.shade700,
          caption: NOverlayCaption(
            text: '$riskScore',
            textSize: 10,
            color: isHighRisk ? Colors.orange.shade900 : Colors.grey.shade700,
            haloColor: Colors.white,
          ),
        );

        // 📍 [조건 부여] 10점 이상 고위험군만 바텀시트 터치 이벤트 연동
        if (isHighRisk && riskDesc != null) {
          marker.setOnTapListener((clickedMarker) {
            showModalBottomSheet(
              context: context,
              backgroundColor: Colors.white,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              builder: (context) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '위험 스팟 #$index',
                              style: TextStyle(color: Colors.orange.shade900, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '위험지수 $riskScore점',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '🤖 AI 안심 코치 브리핑',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.teal),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        riskDesc,
                        style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.5, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                );
              },
            );
          });
        }

        await _mapController?.addOverlay(marker);
      }

      // 5. 📐 광역 지도 시야 확정 조정
      final midLat = (coords.first.latitude + coords.last.latitude) / 2;
      final midLng = (coords.first.longitude + coords.last.longitude) / 2;
      _mapController?.updateCamera(NCameraUpdate.scrollAndZoomTo(
        target: NLatLng(midLat, midLng),
        zoom: 11.8,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("동네별 AI 초보 안심루프 추천", style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
      ),
      body: Column(
        children: [
          const Divider(height: 1, color: Color(0xFFEEEEEE)),
          Expanded(
            child: _isLoading
                ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: Colors.teal),
                  const SizedBox(height: 16),
                  Text(
                    '📍 ${_currentSelectedZone} 내부 출발지 확보 완료\n🏎️ 코스 분석 중...20초정도 소요될 수 있습니다',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade800, fontWeight: FontWeight.bold, height: 1.5),
                  ),
                ],
              ),
            )
                : NaverMap(
              options: const NaverMapViewOptions(
                initialCameraPosition: NCameraPosition(target: NLatLng(36.7992, 127.1215), zoom: 12.0),
              ),
              onMapReady: _onMapReady,
            ),
          ),
          if (!_isLoading && _recommendedRoutes.isNotEmpty)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(_recommendedRoutes.length, (i) {
                  final r = _recommendedRoutes[i];
                  final isSelected = _selectedRouteIndex == i;

                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedRouteIndex = i);
                      _renderZoneMapOverlays();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected ? r.color.withValues(alpha: 0.05) : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isSelected ? r.color : Colors.grey.shade200, width: isSelected ? 2 : 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                i == 0 ? Icons.looks_one : i == 1 ? Icons.looks_two : Icons.looks_3,
                                color: isSelected ? r.color : Colors.grey,
                                size: 22,
                              ),
                              const SizedBox(width: 6),
                              Text(r.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isSelected ? r.color : Colors.black87)),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: isSelected ? r.color : Colors.grey.shade200, borderRadius: BorderRadius.circular(20)),
                                child: Text('${r.score}점', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isSelected ? Colors.white : Colors.grey.shade700)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            r.reason,
                            style: TextStyle(fontSize: 11, color: isSelected ? Colors.black87 : Colors.grey.shade600, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}