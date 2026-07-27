import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class TestPage extends StatefulWidget {
  final String name;
  final double lat;
  final double lng;

  const TestPage({
    super.key,
    required this.name,
    required this.lat,
    required this.lng,
  });

  @override
  State<TestPage> createState() => _TestPageState();
}

class RouteInfo {
  final String name;
  final List<dynamic> guides;
  int score;
  String reason;
  Color color;
  String key;

  RouteInfo({
    required this.name,
    required this.guides,
    required this.score,
    required this.reason,
    required this.color,
    required this.key,
  });
}

class _TestPageState extends State<TestPage> {
  NaverMapController? _mapController;
  Position? _currentPosition;
  List<RouteInfo> _rankedRoutes = [];
  bool _isLoading = true;
  int _selectedRouteIndex = 0;

  // 인프라 오버레이 표시 여부 상태 (기본값: false - 안보이게)
  bool _showChild = false;
  bool _showSilver = false;
  bool _showGyo = false;

  List<Map<String, dynamic>> _childZones = [];
  List<Map<String, dynamic>> _silverZones = [];
  List<Map<String, dynamic>> _gyoZones = [];

  final Map<String, List<NLatLng>> _routeCoords = {};

  final String clientId = 'a5ipux8gmz';
  final String clientSecret = 'j7qihvs7WdUO2S1RDKBr8HZVPBS5vlDBjlRJ8hRM';

  static const double _minLat = 36.65;
  static const double _maxLat = 36.95;
  static const double _minLng = 127.00;
  static const double _maxLng = 127.30;

  bool _isInCheonan(double lat, double lng) {
    return lat >= _minLat && lat <= _maxLat &&
        lng >= _minLng && lng <= _maxLng;
  }

  @override
  void initState() {
    super.initState();
    _initializeDataSequence();
  }

  Future<void> _initializeDataSequence() async {
    await _fetchCurrentPosition();

    if (!mounted) return;

    if (_currentPosition == null) {
      _showBlockDialog(
        'GPS를 찾을 수 없습니다',
        '위치 권한을 허용하고 GPS를 활성화한 뒤 다시 시도해주세요.',
      );
      return;
    }

    if (!_isInCheonan(_currentPosition!.latitude, _currentPosition!.longitude)) {
      _showBlockDialog(
        '천안 지역이 아닙니다',
        '이 기능은 천안 지역 내에서만 \n이용 가능합니다.',
      );
      return;
    }

    await Future.wait([
      _fetchChildZones(),
      _fetchSilverZones(),
      _fetchGyoZones(),
      _fetchRouteData(),
    ]);

    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _onMapReady(NaverMapController controller) async {
    _mapController = controller;
    await _renderAllMapOverlays();
  }

  Future<void> _fetchCurrentPosition() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever || permission == LocationPermission.denied) {
        return;
      }
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      _currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
        timeLimit: const Duration(seconds: 30),
      );
      debugPrint('GPS 취득 성공: ${_currentPosition!.latitude}, ${_currentPosition!.longitude}');
    } catch (e) {
      debugPrint('GPS 취득 실패: $e');
      _currentPosition = null;
    }
  }

  Future<void> _fetchChildZones() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    try {
      final response = await http.get(Uri.parse('${baseUrl}test_child_location.php'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          _childZones = List<Map<String, dynamic>>.from(data['child']);
        }
      }
    } catch (e) {
      debugPrint('어린이 보호구역 로딩 실패: $e');
    }
  }

  Future<void> _fetchSilverZones() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    try {
      final response = await http.get(Uri.parse('${baseUrl}test_silver_location.php'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          _silverZones = List<Map<String, dynamic>>.from(data['silver']);
        }
      }
    } catch (e) {
      debugPrint('노인 보호구역 로딩 실패: $e');
    }
  }

  Future<void> _fetchGyoZones() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    try {
      final response = await http.get(Uri.parse('${baseUrl}test_gyo_location.php'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          _gyoZones = List<Map<String, dynamic>>.from(data['gyo']);
        }
      }
    } catch (e) {
      debugPrint('교차로 로딩 실패: $e');
    }
  }

  Future<void> _fetchRouteData() async {
    if (_currentPosition == null) return;

    final String url =
        'https://maps.apigw.ntruss.com/map-direction-15/v1/driving'
        '?start=${_currentPosition!.longitude},${_currentPosition!.latitude}'
        '&goal=${widget.lng},${widget.lat}'
        '&option=traoptimal:tracomfort:trafast';

    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'X-NCP-APIGW-API-KEY-ID': clientId.trim(),
          'X-NCP-APIGW-API-KEY': clientSecret.trim(),
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final route = data['route'] as Map<String, dynamic>;

        List<RouteInfo> tempRoutes = [];
        final options = {
          'traoptimal': {'name': '큰길우선', 'score': 100, 'color': Colors.green},
          'tracomfort': {'name': '편한길', 'score': 95, 'color': Colors.blue},
          'trafast': {'name': '최적경로', 'score': 90, 'color': Colors.red},
        };

        options.forEach((key, info) {
          if (route[key] != null) {
            var routeData = (route[key] as List)[0] as Map<String, dynamic>;
            List<NLatLng> coords = (routeData['path'] as List)
                .map((p) => NLatLng(p[1] as double, p[0] as double))
                .toList();
            _routeCoords[key] = coords;

            tempRoutes.add(_analyzeRoute(
              info['name'] as String,
              routeData['guide'] as List,
              info['score'] as int,
              info['color'] as Color,
              key,
            ));
          }
        });

        tempRoutes.sort((a, b) => b.score.compareTo(a.score));
        _rankedRoutes = tempRoutes;
        _selectedRouteIndex = 0;
      }
    } catch (e) {
      debugPrint('네이버 디렉션 통신 실패: $e');
    }
  }

  // 통합 오버레이 렌더링 함수 (선택된 경로 인덱스 및 토글 버튼 상태에 맞춰 지도 일괄 갱신)
  Future<void> _renderAllMapOverlays() async {
    if (_mapController == null || _currentPosition == null) return;

    _mapController?.clearOverlays();

    // 1. 선택된 대안경로 폴리라인 드로잉 (_selectedRouteIndex 반영)
    if (_rankedRoutes.isNotEmpty) {
      final currentRoute = _rankedRoutes[_selectedRouteIndex];
      final coords = _routeCoords[currentRoute.key];
      if (coords != null) {
        await _mapController?.addOverlay(NPolylineOverlay(
          id: 'route_${currentRoute.key}',
          coords: coords,
          color: currentRoute.color.withValues(alpha: 0.9),
          width: 7,
        ));
      }
    }

    // 2. 현재 위치 마커 추가 (초록색)
    await _mapController?.addOverlay(
      NMarker(
        id: 'my_location',
        position: NLatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        caption: const NOverlayCaption(
          text: '현재 위치',
          textSize: 12,
          color: Colors.black,
          haloColor: Colors.white,
        ),
        iconTintColor: Colors.green.shade800,
        size: const Size(35, 35),
      ),
    );

    // 3. 목적지 마커 추가 (빨간색)
    await _mapController?.addOverlay(
      NMarker(
        id: 'destination',
        position: NLatLng(widget.lat, widget.lng),
        caption: NOverlayCaption(
          text: widget.name,
          textSize: 12,
          color: Colors.red,
          haloColor: Colors.white,
        ),
        iconTintColor: Colors.blue.shade900,
        size: const Size(35, 35),
      ),
    );

    // 4. 어린이 보호구역 토글 오버레이 (노란색)
    if (_showChild) {
      for (int i = 0; i < _childZones.length; i++) {
        final zone = _childZones[i];
        await _mapController?.addOverlay(
          NMarker(
            id: 'child_$i',
            position: NLatLng(zone['lat'] as double, zone['lng'] as double),
            caption: NOverlayCaption(
              text: zone['name'] ?? '어린이보호구역',
              textSize: 10,
              color: Colors.black,
              haloColor: Colors.white,
            ),
            iconTintColor: const Color(0xFFFFCC00),
            size: const Size(20, 20),
          ),
        );
      }
    }

    // 5. 노인 보호구역 토글 오버레이 (요구사항: 회색으로 변경)
    if (_showSilver) {
      for (int i = 0; i < _silverZones.length; i++) {
        final zone = _silverZones[i];
        await _mapController?.addOverlay(
          NMarker(
            id: 'silver_$i',
            position: NLatLng(zone['lat'] as double, zone['lng'] as double),
            caption: NOverlayCaption(
              text: zone['name'] ?? '노인보호구역',
              textSize: 10,
              color: Colors.black,
              haloColor: Colors.white,
            ),
            iconTintColor: Colors.grey, // 회색 반영
            size: const Size(20, 20),
          ),
        );
      }
    }

    // 6. 회전 교차로 토글 오버레이 (요구사항: 빨간색으로 변경)
    if (_showGyo) {
      for (int i = 0; i < _gyoZones.length; i++) {
        final zone = _gyoZones[i];
        await _mapController?.addOverlay(
          NMarker(
            id: 'gyo_$i',
            position: NLatLng(zone['lat'] as double, zone['lng'] as double),
            caption: NOverlayCaption(
              text: zone['name'] ?? '교차로',
              textSize: 10,
              color: Colors.black,
              haloColor: Colors.white,
            ),
            iconTintColor: Colors.blue.shade50, // 빨간색 반영
            size: const Size(20, 20),
          ),
        );
      }
    }
  }

  // 고도화 2단계 가중치 연산 엔진
  RouteInfo _analyzeRoute(String name, List<dynamic> guides, int baseScore, Color color, String key) {
    int penalty = 0;
    List<String> reasons = [];

    for (var guide in guides) {
      String text = (guide['instructions'] ?? "").toString();

      // 1. [초보 핵심 타겟팅 필터] -50점 페널티 적용
      if (text.contains('비보호')) { penalty += 50; reasons.add("🚨 비보호"); }
      if (text.contains('유턴')) { penalty += 50; reasons.add("🔄 유턴"); }
      if (text.contains('로터리')) { penalty += 50; reasons.add("⭕ 로터리"); }

      // 2. [인프라 부가 필터] 기존 기포맷팅 유지 연산
      if (text.contains('공사')) { penalty += 50; reasons.add("🚧 공사 중"); }
      if (text.contains('고가') || text.contains('지하차도')) { penalty += 20; reasons.add("🛣️ 차도 진입 많음"); }
    }

    // 중복 제거 가공
    final uniqueReasons = reasons.toSet().toList();
    String finalReason = uniqueReasons.isEmpty
        ? "초보 추천 (쾌적한 직진 위주)"
        : uniqueReasons.join(', ');

    return RouteInfo(
      name: name,
      guides: guides,
      score: (baseScore - penalty).clamp(0, 100), // 점수가 음수로 내려가지 않도록 0~100 가드 조정
      reason: finalReason,
      color: color,
      key: key,
    );
  }

  void _showBlockDialog(String title, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('확인', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double midLat = _currentPosition != null ? (_currentPosition!.latitude + widget.lat) / 2 : 36.815;
    final double midLng = _currentPosition != null ? (_currentPosition!.longitude + widget.lng) / 2 : 127.15;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("${widget.name} 경로 안내"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: _isLoading
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Colors.teal),
            const SizedBox(height: 16),
            Text(
              'GPS 연산 및 보호구역 허브 인프라 분석 중...',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade800, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      )
          : Column(
        children: [
          Expanded(
            child: NaverMap(
              options: NaverMapViewOptions(
                initialCameraPosition: NCameraPosition(
                  target: NLatLng(midLat, midLng),
                  zoom: 12.0,
                ),
              ),
              onMapReady: _onMapReady,
            ),
          ),
          Container(
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 필터 변경 버튼 영역
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      _buildToggleButton(
                        isActive: _showChild,
                        activeColor: const Color(0xFFFFCC00),
                        label: '어린이 보호구역',
                        onTap: () {
                          setState(() => _showChild = !_showChild);
                          _renderAllMapOverlays();
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildToggleButton(
                        isActive: _showSilver,
                        activeColor: Colors.grey,
                        label: '노인 보호구역',
                        onTap: () {
                          setState(() => _showSilver = !_showSilver);
                          _renderAllMapOverlays();
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildToggleButton(
                        isActive: _showGyo,
                        activeColor: Colors.red,
                        label: '교차로',
                        onTap: () {
                          setState(() => _showGyo = !_showGyo);
                          _renderAllMapOverlays();
                        },
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFEEEEEE)),

                // 고도화 3단계 UI 스펙 리스트뷰 영역
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    children: List.generate(_rankedRoutes.length, (i) {
                      final r = _rankedRoutes[i];
                      final isSelected = _selectedRouteIndex == i;

                      // 초보자 주의요소 포함여부에 따른 텍스트 강조 컬러 분기 처리
                      final bool hasDanger = r.reason.contains('🚨') || r.reason.contains('🔄') || r.reason.contains('⭕');

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedRouteIndex = i;
                          });
                          _renderAllMapOverlays();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? r.color.withValues(alpha: 0.08) : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? r.color : Colors.grey.shade200,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 15,
                                backgroundColor: isSelected ? r.color : Colors.grey.shade300,
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.name,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected ? r.color : Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      "주의 요소: ${r.reason}",
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: hasDanger
                                            ? Colors.red.shade600
                                            : (isSelected ? r.color.withValues(alpha: 0.8) : Colors.grey.shade600),
                                        fontWeight: hasDanger ? FontWeight.w600 : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isSelected ? r.color : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${r.score}점',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected ? Colors.white : Colors.grey.shade700,
                                  ),
                                ),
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
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton({
    required bool isActive,
    required Color activeColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? activeColor.withValues(alpha: 0.15) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive ? activeColor : Colors.grey.shade300,
              width: isActive ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isActive ? activeColor : Colors.grey.shade400,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  color: isActive ? activeColor.darken() : Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

extension ColorExt on Color {
  Color darken([double amount = .2]) {
    assert(amount >= 0 && amount <= 1);
    final hsl = HSLColor.fromColor(this);
    final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
    return hslDark.toColor();
  }
}