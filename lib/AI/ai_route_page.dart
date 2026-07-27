import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AiRoutePage extends StatefulWidget {
  final String name;
  final double lat;
  final double lng;

  const AiRoutePage({
    super.key,
    required this.name,
    required this.lat,
    required this.lng,
  });

  @override
  State<AiRoutePage> createState() => _AiRoutePageState();
}

class RouteInfo {
  final String name;
  final List<dynamic> guides;
  final int score;
  final String reason;
  final Color color;
  final String key;

  RouteInfo({
    required this.name,
    required this.guides,
    required this.score,
    required this.reason,
    required this.color,
    required this.key,
  });
}

class _AiRoutePageState extends State<AiRoutePage> {
  NaverMapController? _mapController;
  Position? _currentPosition;
  List<RouteInfo> _rankedRoutes = [];
  bool _isLoading = true;
  int _selectedRouteIndex = 0;

  // 인프라 오버레이 표시 상태
  bool _showChild = false;
  bool _showSilver = false;
  bool _showGyo = false;

  List<Map<String, dynamic>> _childZones = [];
  List<Map<String, dynamic>> _silverZones = [];
  List<Map<String, dynamic>> _gyoZones = [];

  // AI 백엔드가 포워딩해준 지도 물리 선형 좌표 바인딩용 맵
  final Map<String, List<NLatLng>> _routeCoords = {};

  // 천안 바운딩 박스 가드
  static const double _minLat = 36.65;
  static const double _maxLat = 36.95;
  static const double _minLng = 127.00;
  static const double _maxLng = 127.30;

  bool _isInCheonan(double lat, double lng) {
    return lat >= _minLat && lat <= _maxLat && lng >= _minLng && lng <= _maxLng;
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
      _showBlockDialog('GPS를 찾을 수 없습니다', '위치 권한을 허용하고 GPS를 활성화한 뒤 다시 시도해주세요.');
      return;
    }

    if (!_isInCheonan(_currentPosition!.latitude, _currentPosition!.longitude)) {
      _showBlockDialog('천안 지역이 아닙니다', '이 기능은 천안 지역 내에서만 \n이용 가능합니다.');
      return;
    }

    // 인프라 허브 데이터 수집 및 AI 백엔드 연산 통합 병렬 호출
    await Future.wait([
      _fetchChildZones(),
      _fetchSilverZones(),
      _fetchGyoZones(),
      _fetchAiRouteData(),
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
      if (permission == LocationPermission.deniedForever || permission == LocationPermission.denied) return;

      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      _currentPosition = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
        timeLimit: const Duration(seconds: 30),
      );
    } catch (e) {
      debugPrint('GPS 취득 실패: $e');
      _currentPosition = null;
    }
  }

  // 기존 정적 인프라 통신 파이프라인 유지
  Future<void> _fetchChildZones() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    try {
      final response = await http.get(Uri.parse('${baseUrl}test_child_location.php'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) _childZones = List<Map<String, dynamic>>.from(data['child']);
      }
    } catch (_) {}
  }

  Future<void> _fetchSilverZones() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    try {
      final response = await http.get(Uri.parse('${baseUrl}test_silver_location.php'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) _silverZones = List<Map<String, dynamic>>.from(data['silver']);
      }
    } catch (_) {}
  }

  Future<void> _fetchGyoZones() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    try {
      final response = await http.get(Uri.parse('${baseUrl}test_gyo_location.php'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) _gyoZones = List<Map<String, dynamic>>.from(data['gyo']);
      }
    } catch (_) {}
  }

  // 🧠 [핵심 변경] 내 파이썬 AI 백엔드 서버를 찌르는 통신 함수
  Future<void> _fetchAiRouteData() async {
    if (_currentPosition == null) return;

    // TODO: 로컬에서 테스트 시에는 'http://127.0.0.1:8000/api/analyze-route' 사용
    // 실제 디바이스나 클라우드 VM 배포 시 인스턴스 외부 IP로 교체하세요.
    const String aiServerUrl = 'http://34.22.87.81:8000/api/analyze-zone';

    try {
      final response = await http.post(
        Uri.parse(aiServerUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'start_lng': _currentPosition!.longitude,
          'start_lat': _currentPosition!.latitude,
          'goal_lng': widget.lng,
          'goal_lat': widget.lat,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final routes = data['routes'] as Map<String, dynamic>;
          List<RouteInfo> tempRoutes = [];

          final options = {
            'traoptimal': {'name': '큰길우선', 'color': Colors.green},
            'tracomfort': {'name': '편한길', 'color': Colors.blue},
            'trafast': {'name': '최적경로', 'color': Colors.red},
          };

          options.forEach((key, info) {
            if (routes[key] != null) {
              var aiRouteData = routes[key] as Map<String, dynamic>;

              // 1. AI가 포워딩해준 물리 지형 좌표 배열 복원 처리
              List<NLatLng> coords = (aiRouteData['path'] as List)
                  .map((p) => NLatLng(p[1] as double, p[0] as double))
                  .toList();
              _routeCoords[key] = coords;

              // 2. AI 융합 엔진이 가공해준 200점 만점 스펙 주입
              tempRoutes.add(RouteInfo(
                name: aiRouteData['name'] ?? info['name'] as String,
                guides: aiRouteData['guide'] as List,
                score: aiRouteData['score'] as int,       // AI 산정 스코어 (최대 200)
                reason: aiRouteData['reason'] as String,   // AI 한줄평 요약 가이드라인
                color: info['color'] as Color,
                key: key,
              ));
            }
          });

          // 고득점 순(초보자 안전 및 쾌적 지표 순) 정렬 리스팅
          tempRoutes.sort((a, b) => b.score.compareTo(a.score));
          _rankedRoutes = tempRoutes;
          _selectedRouteIndex = 0;
        }
      }
    } catch (e) {
      debugPrint('AI 추천 엔진 융합 통신 실패: $e');
    }
  }

  Future<void> _renderAllMapOverlays() async {
    if (_mapController == null || _currentPosition == null) return;
    _mapController?.clearOverlays();

    // 1. 선택된 대안경로 드로잉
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

    // 2. 현재 위치 마커 추가
    await _mapController?.addOverlay(NMarker(
      id: 'my_location',
      position: NLatLng(_currentPosition!.latitude, _currentPosition!.longitude),
      caption: const NOverlayCaption(text: '현재 위치', textSize: 11, color: Colors.black, haloColor: Colors.white),
      iconTintColor: Colors.green.shade800,
      size: const Size(35, 35),
    ));

    // 3. 목적지 마커 추가
    await _mapController?.addOverlay(NMarker(
      id: 'destination',
      position: NLatLng(widget.lat, widget.lng),
      caption: NOverlayCaption(text: widget.name, textSize: 11, color: Colors.red, haloColor: Colors.white),
      iconTintColor: Colors.blue.shade900,
      size: const Size(35, 35),
    ));

    // 4. 어린이 보호구역 토글
    if (_showChild) {
      for (int i = 0; i < _childZones.length; i++) {
        final zone = _childZones[i];
        await _mapController?.addOverlay(NMarker(
          id: 'child_$i',
          position: NLatLng(zone['lat'] as double, zone['lng'] as double),
          caption: NOverlayCaption(text: zone['name'] ?? '어린이보호구역', textSize: 9, color: Colors.black, haloColor: Colors.white),
          iconTintColor: const Color(0xFFFFCC00),
          size: const Size(18, 18),
        ));
      }
    }

    // 5. 노인 보호구역 토글 (회색 고정)
    if (_showSilver) {
      for (int i = 0; i < _silverZones.length; i++) {
        final zone = _silverZones[i];
        await _mapController?.addOverlay(NMarker(
          id: 'silver_$i',
          position: NLatLng(zone['lat'] as double, zone['lng'] as double),
          caption: NOverlayCaption(text: zone['name'] ?? '노인보호구역', textSize: 9, color: Colors.black, haloColor: Colors.white),
          iconTintColor: Colors.grey,
          size: const Size(18, 18),
        ));
      }
    }

    // 6. 회전 교차로 토글 (빨간색 고정)
    if (_showGyo) {
      for (int i = 0; i < _gyoZones.length; i++) {
        final zone = _gyoZones[i];
        await _mapController?.addOverlay(NMarker(
          id: 'gyo_$i',
          position: NLatLng(zone['lat'] as double, zone['lng'] as double),
          caption: NOverlayCaption(text: zone['name'] ?? '교차로', textSize: 9, color: Colors.black, haloColor: Colors.white),
          iconTintColor: Colors.red,
          size: const Size(18, 18),
        ));
      }
    }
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
      // 🎨 [요구사항 반영] 상단 페이지 헤더 화이트 컬러 고정 테마 스펙 고도화
      appBar: AppBar(
        title: Text("${widget.name} AI 안심 경로", style: const TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
      ),
      body: _isLoading
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Colors.teal),
            const SizedBox(height: 16),
            Text(
              '실시간 AI 혼잡도 정밀 가이드 및 교통 흐름 연산 중...',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade800, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      )
          : Column(
        children: [
          Expanded(
            child: NaverMap(
              options: NaverMapViewOptions(
                initialCameraPosition: NCameraPosition(target: NLatLng(midLat, midLng), zoom: 12.0),
              ),
              onMapReady: _onMapReady,
            ),
          ),
          Container(
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                  child: Row(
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
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    children: List.generate(_rankedRoutes.length, (i) {
                      final r = _rankedRoutes[i];
                      final isSelected = _selectedRouteIndex == i;

                      return GestureDetector(
                        onTap: () {
                          setState(() => _selectedRouteIndex = i);
                          _renderAllMapOverlays();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? r.color.withValues(alpha: 0.06) : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? r.color : Colors.grey.shade200,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: isSelected ? r.color : Colors.grey.shade300,
                                child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.name,
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isSelected ? r.color : Colors.black87),
                                    ),
                                    const SizedBox(height: 4),
                                    // 🤖 [UI 연동 완료] 인공지능 요약 멘트를 화면 한줄평 레이아웃으로 직접 바인딩
                                    Text(
                                      r.reason,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isSelected ? Colors.black87 : Colors.grey.shade600,
                                        fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 📊 [요구사항 반영] 점수 컨테이너 레이아웃 만점 기준을 200점으로 전면 개편
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: isSelected ? r.color : Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${r.score} / 200점',
                                  style: TextStyle(
                                    fontSize: 11,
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
            color: isActive ? activeColor.withValues(alpha: 0.12) : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isActive ? activeColor : Colors.grey.shade300, width: isActive ? 1.5 : 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: isActive ? activeColor : Colors.grey.shade400, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(fontSize: 11, fontWeight: isActive ? FontWeight.bold : FontWeight.normal, color: isActive ? activeColor.darken(0.15) : Colors.grey.shade700),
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