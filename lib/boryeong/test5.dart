import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class Test5Page extends StatefulWidget {
  final String name;
  final double lat;
  final double lng;

  const Test5Page({
    super.key,
    required this.name,
    required this.lat,
    required this.lng,
  });

  @override
  State<Test5Page> createState() => _Test5PageState();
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

class _Test5PageState extends State<Test5Page> {
  NaverMapController? _mapController;
  Position? _currentPosition;
  List<RouteInfo> _rankedRoutes = [];
  bool _isLoading = true;
  int _selectedRouteIndex = 0;

  bool _showChild = false;
  bool _showSilver = false;
  bool _showGyo = false;

  List<Map<String, dynamic>> _childZones = [];
  List<Map<String, dynamic>> _silverZones = [];
  List<Map<String, dynamic>> _gyoZones = [];

  final Map<String, List<NLatLng>> _routeCoords = {};

  final String clientId = 'a5ipux8gmz';
  final String clientSecret = 'j7qihvs7WdUO2S1RDKBr8HZVPBS5vlDBjlRJ8hRM';

  // ── 보령시 경계 박스 ──
  static const double _minLat = 36.20;
  static const double _maxLat = 36.50;
  static const double _minLng = 126.43;
  static const double _maxLng = 126.78;

  bool _isInBoryeong(double lat, double lng) {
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
      setState(() => _isLoading = false);
      _showBlockDialog(
        'GPS를 찾을 수 없습니다',
        '위치 권한을 허용하고 GPS를 활성화한 뒤 다시 시도해주세요.',
      );
      return;
    }

    if (!_isInBoryeong(_currentPosition!.latitude, _currentPosition!.longitude)) {
      setState(() => _isLoading = false);
      _showBlockDialog(
        '보령 지역이 아닙니다',
        '이 기능은 보령 지역 내에서만 \n이용 가능합니다.',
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

  Future<void> _renderAllMapOverlays() async {
    if (_mapController == null || _currentPosition == null) return;

    _mapController?.clearOverlays();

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
            iconTintColor: Colors.grey,
            size: const Size(20, 20),
          ),
        );
      }
    }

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
            iconTintColor: Colors.blue.shade50,
            size: const Size(20, 20),
          ),
        );
      }
    }
  }

  RouteInfo _analyzeRoute(String name, List<dynamic> guides, int baseScore, Color color, String key) {
    int penalty = 0;
    List<String> reasons = [];
    for (var guide in guides) {
      String text = (guide['instructions'] ?? "").toString();
      if (text.contains('공사')) { penalty += 50; reasons.add("공사 중"); }
      if (text.contains('고가') || text.contains('지하차도')) { penalty += 20; reasons.add("차도 진입 많음"); }
    }
    return RouteInfo(
      name: name,
      guides: guides,
      score: baseScore - penalty,
      reason: reasons.isEmpty ? "안전한 경로" : reasons.toSet().join(', '),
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
    final double midLat = _currentPosition != null
        ? (_currentPosition!.latitude + widget.lat) / 2
        : 36.33;
    final double midLng = _currentPosition != null
        ? (_currentPosition!.longitude + widget.lng) / 2
        : 126.60;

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
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade800,
                fontWeight: FontWeight.bold,
              ),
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

                // 토글 버튼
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

                // 경로 카드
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
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? r.color.withValues(alpha: 0.08)
                                : Colors.grey.shade50,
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
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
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
                                    Text(
                                      r.reason,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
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