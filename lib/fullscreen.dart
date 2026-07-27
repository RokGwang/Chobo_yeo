import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';


class FullScreenMapPage extends StatefulWidget {
  final String dongName; // 호출한 페이지로부터 동네 키워드를 넘겨받음 (예: "불당동", "신방동")

  const FullScreenMapPage({
    super.key,
    required this.dongName,
  });

  @override
  State<FullScreenMapPage> createState() => _FullScreenMapPageState();
}

class _FullScreenMapPageState extends State<FullScreenMapPage> {
  NaverMapController? _mapController;
  double? _centerLat;
  double? _centerLng;
  bool _isCoordinateLoading = true;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _fetchCenterCoordinates();
  }

  // PHP 및 CSV 허브에 접근하여 해당 동의 정중앙 초점 좌표 가져오기
  Future<void> _fetchCenterCoordinates() async {
    final String baseUrl = dotenv.env['PHP_URL'] ?? '';
    if (baseUrl.isEmpty) {
      setState(() {
        _errorMsg = "API 주소를 불러올 수 없습니다.";
        _isCoordinateLoading = false;
      });
      return;
    }
    final Uri url = Uri.parse('${baseUrl}fullscreen.php?dong=${Uri.encodeComponent(widget.dongName)}');

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setState(() {
            _centerLat = data['lat'] as double;
            _centerLng = data['lng'] as double;
            _isCoordinateLoading = false;
          });
        } else {
          setState(() {
            _errorMsg = data['message'] ?? "좌표 조회에 실패했습니다.";
            _isCoordinateLoading = false;
          });
        }
      } else {
        throw Exception("서버 응답 에러 (${response.statusCode})");
      }
    } catch (e) {
      setState(() {
        _errorMsg = "서버 통신 중 오류가 발생했습니다:\n$e";
        _isCoordinateLoading = false;
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.dongName} 실시간 혼잡도'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 1,
      ),
      body: _buildMapBody(),
    );
  }

  Widget _buildMapBody() {
    if (_isCoordinateLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.teal),
            SizedBox(height: 16),
            Text('동네 중심점 좌표를 불러오는 중...', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    if (_errorMsg != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            _errorMsg!,
            style: const TextStyle(color: Colors.red, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    // 좌표 로딩이 정상 완료된 시점에 네이버 지도 배치 시동
    return NaverMap(
      options: NaverMapViewOptions(
        initialCameraPosition: NCameraPosition(
          target: NLatLng(_centerLat!, _centerLng!), // CSV에서 서칭해온 유동적 정중앙 초점 조율
          zoom: 14.2, // 도로 단위 혼잡도가 정밀하게 내려다보이는 줌 레벨 최적화
        ),
        // ★ 핵심 요구사항: 경계선 없이 실시간 교통 상황(혼잡도) 레이어만 깔끔하게 노출
        activeLayerGroups: const [
          NLayerGroup.traffic,
        ],
        locationButtonEnable: true,
        compassEnable: true,
      ),
      onMapReady: (controller) {
        _mapController = controller;
        debugPrint("${widget.dongName} 동네 맵 연동 가동 완료");
      },
    );
  }
}