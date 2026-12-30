import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../theme/langkah_theme.dart';

/// Peta OpenStreetMap/CARTO yang menampilkan posisi perangkat dan jejak GPS.
/// Tidak memerlukan API key: bekerja langsung di Web, Android, iOS & desktop.
class RouteMap extends StatefulWidget {
  const RouteMap({
    super.key,
    required this.state,
    required this.running,
    required this.paused,
    required this.onLocate,
  });

  final AppState state;
  final bool running;
  final bool paused;
  final VoidCallback onLocate;

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  final MapController _controller = MapController();

  static const LatLng _fallbackCenter = LatLng(-6.2088, 106.8456); // Jakarta

  LatLng _center() {
    final pos = widget.state.currentPosition;
    if (pos != null) return LatLng(pos.latitude, pos.longitude);
    if (widget.state.liveTrackPoints.isNotEmpty) {
      return widget.state.liveTrackPoints.last;
    }
    return _fallbackCenter;
  }

  void _animateToCurrent() {
    _controller.move(_center(), 16);
  }

  @override
  void didUpdateWidget(covariant RouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.currentPosition != oldWidget.state.currentPosition) {
      _animateToCurrent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final state = widget.state;
    final running = widget.running;
    final paused = widget.paused;
    final status = running
        ? 'Merekam GPS'
        : paused
            ? 'GPS dijeda'
            : 'GPS siap';
    final statusColor = running
        ? p.primary
        : paused
            ? p.skyFg
            : p.muted;

    // CARTO Positron / Dark Matter: minimalis & selaras dengan palet Langkahku.
    final tileUrl = state.darkTheme
        ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
        : 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png';

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 240,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.divider),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter: _center(),
                  initialZoom: 15,
                  maxZoom: 19,
                  backgroundColor: p.surfaceAlt,
                ),
                children: [
                  TileLayer(
                    urlTemplate: tileUrl,
                    subdomains: const ['a', 'b', 'c', 'd'],
                    userAgentPackageName: 'com.example.langkahku',
                    maxZoom: 19,
                  ),
                  PolylineLayer(
                    polylines: [
                      if (state.liveTrackPoints.length >= 2)
                        Polyline(
                          points: state.liveTrackPoints,
                          color: p.primary,
                          strokeWidth: 5,
                          borderStrokeWidth: 1.5,
                          borderColor: p.surface,
                        ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      if (state.currentPosition != null)
                        Marker(
                          point: _center(),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: p.primary.withValues(alpha: 0.18),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: p.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: p.primary.withValues(alpha: 0.35),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  SimpleAttributionLayer(
                    alignment: Alignment.bottomLeft,
                    backgroundColor: p.surface.withValues(alpha: 0.85),
                    foregroundColor: p.muted,
                    builder: (_) => const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        '© OpenStreetMap · CARTO',
                        style: TextStyle(fontSize: 9),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: _MapPill(
                text: status,
                dot: statusColor,
                palette: p,
              ),
            ),
            if (state.currentAccuracy != null)
              Positioned(
                top: 12,
                right: 12,
                child: _MapPill(
                  text: '±${state.currentAccuracy!.round()} m',
                  palette: p,
                ),
              ),
            Positioned(
              bottom: 12,
              right: 12,
              child: InkWell(
                onTap: widget.onLocate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.divider),
                  ),
                  child: Text(
                    state.isLocating ? 'Mencari…' : 'Lokasiku',
                    style: TextStyle(
                      color: state.isLocating ? p.primary : p.text,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            if (state.gpsError != null)
              Positioned(
                left: 12,
                right: 62,
                bottom: 44,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.divider),
                  ),
                  child: Text(
                    state.gpsError!,
                    maxLines: 2,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MapPill extends StatelessWidget {
  const _MapPill({required this.text, required this.palette, this.dot});

  final String text;
  final LangkahPalette palette;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot != null) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
          ],
          Text(
            text,
            style: TextStyle(
              color: palette.text,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
