
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_language.dart';

class CampusLocationResult {
  final String locationName;
  final double latitude;
  final double longitude;

  const CampusLocationResult({
    required this.locationName,
    required this.latitude,
    required this.longitude,
  });
}

class CampusLocationPickerScreen extends StatefulWidget {
  const CampusLocationPickerScreen({super.key});

  @override
  State<CampusLocationPickerScreen> createState() =>
      _CampusLocationPickerScreenState();
}

class _CampusLocationPickerScreenState
    extends State<CampusLocationPickerScreen> {
  static const Color navy = Color(0xFF0B1F3A);
  static const Color blue = Color(0xFF1556A8);
  static const Color orange = Color(0xFFF5A623);

  // Approximate center of JUST campus.
  static const LatLng campusCenter = LatLng(32.4955, 35.9912);

  final MapController _mapController = MapController();
  final TextEditingController _locationController =
      TextEditingController();

  LatLng? _selectedPoint;

  String getText(bool isArabic, String arabic, String english) {
    return isArabic ? arabic : english;
  }

  @override
  void dispose() {
    _locationController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _selectPoint(LatLng point) {
    setState(() {
      _selectedPoint = point;
    });
  }

  void _confirmLocation(bool isArabic) {
    final name = _locationController.text.trim();
    final selectedPoint = _selectedPoint;

    if (selectedPoint == null || name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getText(
              isArabic,
              'حدد نقطة على الخريطة واكتب اسم الموقع.',
              'Select a point on the map and enter a location name.',
            ),
          ),
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      CampusLocationResult(
        locationName: name,
        latitude: selectedPoint.latitude,
        longitude: selectedPoint.longitude,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppLanguage.isArabic,
      builder: (context, isArabic, child) {
        return Scaffold(
          backgroundColor: navy,
          appBar: AppBar(
            backgroundColor: navy,
            foregroundColor: Colors.white,
            title: Text(
              getText(
                isArabic,
                'تحديد موقع الغرض',
                'Select Item Location',
              ),
            ),
            actions: [
              IconButton(
                tooltip: getText(
                  isArabic,
                  'العودة إلى الجامعة',
                  'Back to campus',
                ),
                icon: const Icon(Icons.my_location),
                onPressed: () {
                  _mapController.move(campusCenter, 16);
                  setState(() {
                    _selectedPoint = null;
                  });
                },
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    getText(
                      isArabic,
                      'حرّك الخريطة إلى مكان الغرض واضغط على النقطة المطلوبة.',
                      'Move the map to the item location and tap the desired point.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ),
                Expanded(
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: campusCenter,
                      initialZoom: 16,
                      minZoom: 13,
                      maxZoom: 19,
                      onTap: (tapPosition, point) {
                        _selectPoint(point);
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.backit.app',
                      ),
                      MarkerLayer(
                        markers: [
                          if (_selectedPoint != null)
                            Marker(
                              point: _selectedPoint!,
                              width: 55,
                              height: 65,
                              child: const Icon(
                                Icons.location_pin,
                                color: Colors.red,
                                size: 50,
                              ),
                            ),
                        ],
                      ),
                      RichAttributionWidget(
                        attributions: [
                          TextSourceAttribution(
                            'OpenStreetMap contributors',
                            onTap: () {},
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFF142D4D),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        getText(
                          isArabic,
                          'اسم الموقع أو أقرب مبنى',
                          'Location name or nearest building',
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _locationController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: getText(
                            isArabic,
                            'مثال: مبنى تكنولوجيا المعلومات',
                            'Example: Information Technology Building',
                          ),
                          hintStyle: const TextStyle(
                            color: Colors.white38,
                          ),
                          prefixIcon: const Icon(
                            Icons.location_on_outlined,
                            color: orange,
                          ),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.07),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      if (_selectedPoint != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Lat: ${_selectedPoint!.latitude.toStringAsFixed(6)}  '
                          'Lng: ${_selectedPoint!.longitude.toStringAsFixed(6)}',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                          textDirection: TextDirection.ltr,
                        ),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () => _confirmLocation(isArabic),
                          icon: const Icon(Icons.check),
                          label: Text(
                            getText(
                              isArabic,
                              'تأكيد الموقع',
                              'Confirm Location',
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: blue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
