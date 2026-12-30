import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class GpsException implements Exception {
  const GpsException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Satu titik koordinat yang disimpan bersama rute.
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  LatLng get latLng => LatLng(latitude, longitude);

  Map<String, dynamic> toJson() => {'lat': latitude, 'lng': longitude};

  factory GeoPoint.fromJson(Map<String, dynamic> json) => GeoPoint(
    (json['lat'] as num?)?.toDouble() ?? 0,
    (json['lng'] as num?)?.toDouble() ?? 0,
  );
}

/// Pembaruan langsung dari pelacak GPS.
class GpsUpdate {
  const GpsUpdate({
    required this.position,
    required this.distanceMeters,
    required this.points,
  });

  final Position position;
  final double distanceMeters;
  final List<LatLng> points;
}

/// Pelacak lokasi nyata: memakai GPS perangkat & rumus Haversine
/// (Geolocator.distanceBetween) untuk menghitung jarak tempuh sebenarnya,
/// bukan simulasi kecepatan.
class GpsTracker {
  StreamSubscription<Position>? _subscription;
  Position? _last;
  final List<LatLng> _points = [];
  double _distanceMeters = 0;

  bool get isTracking => _subscription != null;
  double get distanceMeters => _distanceMeters;
  List<LatLng> get points => List.unmodifiable(_points);
  Position? get lastPosition => _last;

  /// Memastikan layanan lokasi aktif dan izin diberikan sebelum merekam.
  static Future<bool> ensurePermission() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw const GpsException(
        'Layanan lokasi (GPS) masih mati. Aktifkan GPS di pengaturan perangkat.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const GpsException(
        'Izin lokasi ditolak. Izinkan akses lokasi agar jarak dihitung akurat.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw const GpsException(
        'Izin lokasi diblokir permanen. Aktifkan kembali di Pengaturan Aplikasi.',
      );
    }
    return true;
  }

  /// Mendapatkan posisi terakhir perangkat (untuk memusatkan peta).
  static Future<Position> currentPosition() async {
    await ensurePermission();
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  void start({
    required void Function(GpsUpdate) onUpdate,
    required void Function(String) onError,
  }) {
    if (_subscription != null) return;
    _last = null;
    _points.clear();
    _distanceMeters = 0;
    _listen(onUpdate: onUpdate, onError: onError);
  }

  /// Melanjutkan perekaman setelah dijeda tanpa kehilangan jarak & titik jalur.
  void resume({
    required void Function(GpsUpdate) onUpdate,
    required void Function(String) onError,
  }) {
    if (_subscription != null) return;
    _listen(onUpdate: onUpdate, onError: onError);
  }

  void pause() {
    _subscription?.cancel();
    _subscription = null;
  }

  void _listen({
    required void Function(GpsUpdate) onUpdate,
    required void Function(String) onError,
  }) {
    const settings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 2,
    );
    _subscription = Geolocator.getPositionStream(locationSettings: settings)
        .listen(
      (position) {
        // Abaikan fix GPS dengan akurasi sangat buruk (> 80 m),
        // termasuk fix pertama agar jarak tidak dimulai dari titik yang meleset.
        if (position.accuracy > 80) return;

        final previous = _last;
        if (previous != null) {
          final delta = Geolocator.distanceBetween(
            previous.latitude,
            previous.longitude,
            position.latitude,
            position.longitude,
          );
          final seconds = position.timestamp
              .difference(previous.timestamp)
              .inSeconds
              .abs();
          // Tolak lompatan koordinat tidak wajar (> 36 m/s ~ 130 km/j)
          // yang umum terjadi saat GPS kehilangan sinyal.
          if (seconds != 0 && delta / seconds > 36) return;
          _distanceMeters += delta;
        }
        _last = position;

        final latLng = LatLng(position.latitude, position.longitude);
        final lastPoint = _points.isEmpty ? null : _points.last;
        final gap = lastPoint == null
            ? double.infinity
            : Geolocator.distanceBetween(
                lastPoint.latitude,
                lastPoint.longitude,
                latLng.latitude,
                latLng.longitude,
              );
        if (gap >= 4) _points.add(latLng);

        onUpdate(GpsUpdate(
          position: position,
          distanceMeters: _distanceMeters,
          points: points,
        ));
      },
      onError: (error) => onError('Gagal membaca GPS: $error'),
    );
  }

  /// Mengakhiri perekaman, mengembalikan hasil akhir, lalu mengosongkan sesi.
  ({double distanceMeters, List<LatLng> points, Position? lastPosition}) stop() {
    final result = (
      distanceMeters: _distanceMeters,
      points: points,
      lastPosition: _last,
    );
    _subscription?.cancel();
    _subscription = null;
    _last = null;
    _points.clear();
    _distanceMeters = 0;
    return result;
  }

  void dispose() => pause();
}
