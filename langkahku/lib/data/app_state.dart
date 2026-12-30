import 'dart:async';
import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/format.dart';
import 'location_service.dart';

enum RouteMode { jalan, lari, sepeda }

enum RouteStatus { idle, running, paused }

extension RouteModeX on RouteMode {
  String get label => switch (this) {
    RouteMode.jalan => 'Jalan',
    RouteMode.lari => 'Lari',
    RouteMode.sepeda => 'Sepeda',
  };

  static RouteMode fromString(String value) => switch (value) {
    'lari' => RouteMode.lari,
    'sepeda' => RouteMode.sepeda,
    _ => RouteMode.jalan,
  };
}

class RouteEntry {
  const RouteEntry({
    required this.id,
    required this.title,
    required this.mode,
    required this.distanceKm,
    required this.durationSec,
    required this.tags,
    required this.date,
    this.points = const [],
  });

  final String id;
  final String title;
  final RouteMode mode;
  final double distanceKm;
  final int durationSec;
  final List<String> tags;
  final DateTime date;

  /// Jejak koordinat GPS asli (bisa kosong untuk input manual).
  final List<GeoPoint> points;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'mode': mode.name,
    'distanceKm': distanceKm,
    'durationSec': durationSec,
    'tags': tags,
    'date': date.toIso8601String(),
    'points': points.map((p) => p.toJson()).toList(),
  };

  factory RouteEntry.fromJson(Map<String, dynamic> json) => RouteEntry(
    id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
    title: json['title'] as String? ?? 'Rute',
    mode: RouteModeX.fromString(json['mode'] as String? ?? 'jalan'),
    distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0,
    durationSec: (json['durationSec'] as num?)?.toInt() ?? 0,
    tags: List<String>.from(json['tags'] as List? ?? const []),
    date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
    points: (json['points'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(GeoPoint.fromJson)
        .toList(),
  );
}

class SleepNight {
  const SleepNight({
    required this.day,
    required this.hours,
    this.triggers = const [],
    this.wakeStatus,
    this.date,
  });

  final String day;
  final double hours;
  final List<String> triggers;
  final String? wakeStatus;
  final DateTime? date;

  Map<String, dynamic> toJson() => {
    'day': day,
    'hours': hours,
    'triggers': triggers,
    'wakeStatus': wakeStatus,
    'date': date?.toIso8601String(),
  };

  factory SleepNight.fromJson(Map<String, dynamic> json) => SleepNight(
    day: json['day'] as String? ?? 'Hari',
    hours: (json['hours'] as num?)?.toDouble() ?? 0,
    triggers: List<String>.from(json['triggers'] as List? ?? const []),
    wakeStatus: json['wakeStatus'] as String?,
    date: DateTime.tryParse(json['date'] as String? ?? ''),
  );
}

class AdaptiveSuggestion {
  const AdaptiveSuggestion({
    required this.badge,
    required this.title,
    required this.body,
    required this.tone,
  });

  final String badge;
  final String title;
  final String body;
  final String tone; // 'rest' | 'gentle' | 'steady'
}

class AppState extends ChangeNotifier {
  AppState({
    Map<String, dynamic>? data,
    String? accountName,
    this.accountId,
    this.onPersist,
  }) {
    if (data != null && data.isNotEmpty) {
      applyData(data);
      startNewDayIfNeeded();
    } else {
      _resetAll();
    }
    _queuePersist();
    if (accountName != null && accountName.trim().isNotEmpty) {
      _userName = accountName.trim();
    }
  }

  /// ID akun pemilik data; dipakai sebagai kunci penyimpanan per akun.
  final String? accountId;
  final Future<void> Function(String accountId, Map<String, dynamic> data)? onPersist;

  // Profil
  String _userName = 'Pengguna';
  String get userName => _userName;
  String get userInitials {
    final parts = _userName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'LK';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length.clamp(0, 2)).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
  bool get isLocalMode => true;

  // Target
  double targetDistanceKm = 5.0;
  int targetWaterMl = 2000;
  double targetSleepHours = 7.5;

  // Preferensi
  bool sitReminder = true;
  bool darkTheme = false;

  // Hari Ini (selalu dimulai dari nol untuk akun baru)
  String todayDate = _todayKey();
  double distanceTodayKm = 0;
  int hydrationMl = 0;
  String? mood;
  int? energy;

  // Rute & GPS nyata
  final GpsTracker gps = GpsTracker();
  RouteMode routeMode = RouteMode.jalan;
  RouteStatus routeStatus = RouteStatus.idle;
  int elapsedSec = 0;
  double recordedDistanceKm = 0;
  Position? currentPosition;
  double? currentAccuracy;
  List<LatLng> liveTrackPoints = [];
  String? gpsError;
  bool isLocating = false;
  Stopwatch? _routeStopwatch;
  final Set<String> selectedTags = {};
  final List<RouteEntry> routes = [];

  // Tidur
  DateTime? sleepStartedAt;
  DateTime? sleepEndedAt;
  final Set<String> sleepTriggers = {};
  String? wakeStatus;
  List<SleepNight> sleepWeek = [];
  List<double> sleep14 = [];

  static const routeTags = ['Teduh', 'Tanjakan', 'Rute Pagi'];
  static const sleepTriggerOptions = [
    'Kafein', 'Layar', 'Makan malam larut', 'Stres',
  ];
  static const wakeStatusOptions = ['Segar', 'Mengantuk', 'Pegal'];
  static const moodOptions = ['Tenang', 'Ringan', 'Lelah', 'Gelisah'];

  Timer? _timer;
  Timer? _sleepTimer;

  /// Akun baru selalu dimulai dari nol: belum ada jarak, hidrasi, rute,
  /// maupun catatan tidur. Target tetap berupa tujuan harian bawaan.
  void _resetAll() {
    final now = DateTime.now();
    const dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    todayDate = _todayKey();
    distanceTodayKm = 0;
    hydrationMl = 0;
    mood = null;
    energy = null;
    routes.clear();
    selectedTags.clear();
    liveTrackPoints.clear();
    recordedDistanceKm = 0;
    elapsedSec = 0;
    routeStatus = RouteStatus.idle;
    currentPosition = null;
    currentAccuracy = null;
    gpsError = null;
    sleepStartedAt = null;
    sleepEndedAt = null;
    sleepTriggers.clear();
    wakeStatus = null;
    sleepWeek = [
      for (int i = 6; i >= 0; i--)
        SleepNight(
          day: dayLabels[now.subtract(Duration(days: i)).weekday - 1],
          hours: 0,
        ),
    ];
    sleep14 = List<double>.filled(14, 0);
  }

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// Memulihkan seluruh jurnal & preferensi dari snapshot database lokal.
  void applyData(Map<String, dynamic> data) {
    final user = data['user'] as Map<String, dynamic>?;
    if (user != null) {
      final name = user['name'] as String?;
      if (name != null && name.trim().isNotEmpty) _userName = name.trim();
    }
    final targets = data['targets'] as Map<String, dynamic>?;
    if (targets != null) {
      targetDistanceKm = (targets['distanceKm'] as num?)?.toDouble() ?? targetDistanceKm;
      targetWaterMl = (targets['waterMl'] as num?)?.toInt() ?? targetWaterMl;
      targetSleepHours = (targets['sleepHours'] as num?)?.toDouble() ?? targetSleepHours;
    }
    final prefs = data['preferences'] as Map<String, dynamic>?;
    if (prefs != null) {
      sitReminder = prefs['sitReminder'] as bool? ?? sitReminder;
      darkTheme = prefs['darkTheme'] as bool? ?? darkTheme;
    }
    final today = data['today'] as Map<String, dynamic>?;
    if (today != null) {
      todayDate = today['date'] as String? ?? _todayKey();
      distanceTodayKm = (today['distanceKm'] as num?)?.toDouble() ?? distanceTodayKm;
      hydrationMl = (today['hydrationMl'] as num?)?.toInt() ?? hydrationMl;
      mood = today['mood'] as String?;
      energy = (today['energy'] as num?)?.toInt();
    }
    final savedRoutes = data['routes'] as List?;
    if (savedRoutes != null) {
      routes
        ..clear()
        ..addAll(savedRoutes.whereType<Map<String, dynamic>>().map(RouteEntry.fromJson));
    }
    final savedSleep = data['sleep'] as List?;
    if (savedSleep != null && savedSleep.isNotEmpty) {
      sleepWeek = savedSleep
          .whereType<Map<String, dynamic>>()
          .map(SleepNight.fromJson)
          .toList();
    }
    final saved14 = data['sleep14'] as List?;
    if (saved14 != null && saved14.isNotEmpty) {
      sleep14
        ..clear()
        ..addAll(saved14.whereType<num>().map((v) => v.toDouble()));
    }
    sleepTriggers
      ..clear()
      ..addAll(List<String>.from(data['sleepTriggers'] as List? ?? const []));
    wakeStatus = data['wakeStatus'] as String?;
    sleepStartedAt = DateTime.tryParse(data['sleepStartedAt'] as String? ?? '');
    sleepEndedAt = DateTime.tryParse(data['sleepEndedAt'] as String? ?? '');
    final mode = data['routeMode'] as String?;
    if (mode != null) routeMode = RouteModeX.fromString(mode);
  }

  /// Metrik harian direset saat hari berganti, sementara riwayat tetap utuh.
  void startNewDayIfNeeded() {
    final key = _todayKey();
    if (todayDate == key) return;
    todayDate = key;
    distanceTodayKm = 0;
    hydrationMl = 0;
    mood = null;
    energy = null;
    _queuePersist();
  }

  // ---------- Penyimpanan otomatis ----------

  Timer? _persistTimer;

  @override
  void notifyListeners() {
    super.notifyListeners();
    _queuePersist();
  }

  void _queuePersist() {
    if (accountId == null || onPersist == null) return;
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 180), _persistNow);
  }

  void _persistNow() {
    _persistTimer?.cancel();
    final id = accountId;
    final callback = onPersist;
    if (id == null || callback == null) return;
    unawaited(callback(id, toJsonMap()));
  }

  /// Menulis perubahan yang masih tertunda segera ke database (mis. saat keluar).
  Future<void> flush() async {
    _persistTimer?.cancel();
    final id = accountId;
    final callback = onPersist;
    if (id == null || callback == null) return;
    await callback(id, toJsonMap());
  }

  // ---------- Hari Ini ----------

  void addWater([int amount = 250]) {
    hydrationMl += amount;
    notifyListeners();
  }

  void setMood(String value) {
    mood = mood == value ? null : value;
    notifyListeners();
  }

  void setEnergy(int value) {
    energy = energy == value ? null : value;
    notifyListeners();
  }

  double get distanceProgress =>
      targetDistanceKm <= 0 ? 0 : (distanceTodayKm / targetDistanceKm).clamp(0.0, 1.0);

  double get hydrationProgress =>
      targetWaterMl <= 0 ? 0 : (hydrationMl / targetWaterMl).clamp(0.0, 1.0);

  double get lastNightHours => sleepWeek.isNotEmpty ? sleepWeek.last.hours : 0;

  AdaptiveSuggestion get suggestion {
    final h = lastNightHours;
    final e = energy;
    String tail = '';
    if (e != null) {
      tail = e <= 2
          ? ' Energi kamu masih rendah, jadi boleh berhenti kapan saja.'
          : e >= 4
              ? ' Energi kamu terasa cukup, nikmati langkahnya.'
              : ' Jaga tempo agar tetap nyaman.';
    }
    if (h <= 0) {
      return AdaptiveSuggestion(
        badge: 'Belum ada catatan tidur',
        title: 'Mulai dari langkah ringan hari ini',
        body: 'Catat tidurmu di tab Tidur agar saran harian bisa menyesuaikan ritme tubuhmu.$tail',
        tone: 'gentle',
      );
    }
    if (h < 6) {
      return AdaptiveSuggestion(
        badge: 'Tidur semalam kurang',
        title: 'Pilih langkah yang paling ringan hari ini',
        body: 'Cukup jalan santai 10–15 menit di udara terbuka, lalu istirahat seperlunya.$tail',
        tone: 'rest',
      );
    }
    if (h < 7) {
      return AdaptiveSuggestion(
        badge: 'Tidur ${fmtHours(h)} · butuh pemanasan pelan',
        title: 'Mulai dari jalan tenang 15–20 menit',
        body: 'Tidur semalam sedikit kurang dari target, jadi beri tubuh pemanasan lembut sebelum aktivitas lebih panjang.$tail',
        tone: 'gentle',
      );
    }
    return AdaptiveSuggestion(
      badge: 'Tidur ${fmtHours(h)} · terisi dengan baik',
      title: 'Hari ini cocok untuk rute sedikit lebih jauh',
      body: 'Tenagamu pulih dengan baik. Kamu bisa mencoba jalan 4–5 km dengan pace santai atau rute baru yang teduh.$tail',
      tone: 'steady',
    );
  }

  // ---------- Rute ----------

  void toggleTag(String tag) {
    if (selectedTags.contains(tag)) {
      selectedTags.remove(tag);
    } else {
      selectedTags.add(tag);
    }
    notifyListeners();
  }

  void setRouteMode(RouteMode mode) {
    routeMode = mode;
    notifyListeners();
  }

  /// Memusatkan peta ke lokasi perangkat saat ini (tanpa merekam jarak).
  Future<void> locateMe() async {
    isLocating = true;
    gpsError = null;
    notifyListeners();
    try {
      currentPosition = await GpsTracker.currentPosition();
      currentAccuracy = currentPosition!.accuracy;
    } on GpsException catch (e) {
      gpsError = e.message;
    } catch (e) {
      gpsError = 'Tidak bisa membaca lokasi: $e';
    } finally {
      isLocating = false;
      notifyListeners();
    }
  }

  void _tickRoute() {
    elapsedSec = _routeStopwatch?.elapsed.inSeconds ?? elapsedSec + 1;
    notifyListeners();
  }

  void _onGpsUpdate(GpsUpdate update) {
    currentPosition = update.position;
    currentAccuracy = update.position.accuracy;
    recordedDistanceKm = update.distanceMeters / 1000;
    liveTrackPoints = update.points;
    final ts = update.position.timestamp;
    final key = '${ts.year}-${ts.month.toString().padLeft(2, '0')}-${ts.day.toString().padLeft(2, '0')}';
    if (key != todayDate) startNewDayIfNeeded();
    notifyListeners();
  }

  void _onGpsError(String message) {
    gpsError = message;
    notifyListeners();
  }

  /// Mulai merekam jarak sungguhan dari GPS (bukan estimasi kecepatan).
  Future<bool> startRoute() async {
    if (routeStatus == RouteStatus.running || routeStatus == RouteStatus.paused) {
      return true;
    }
    gpsError = null;
    try {
      await GpsTracker.ensurePermission();
    } on GpsException catch (e) {
      gpsError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      gpsError = 'Izin lokasi gagal diperiksa: $e';
      notifyListeners();
      return false;
    }

    routeStatus = RouteStatus.running;
    _routeStopwatch ??= Stopwatch()..start();
    if (!_routeStopwatch!.isRunning) _routeStopwatch!.start();
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (routeStatus == RouteStatus.running) _tickRoute();
    });
    _tickRoute();

    gps.start(onUpdate: _onGpsUpdate, onError: _onGpsError);
    return true;
  }

  void pauseRoute() {
    if (routeStatus != RouteStatus.running) return;
    routeStatus = RouteStatus.paused;
    _routeStopwatch?.stop();
    gps.pause();
    notifyListeners();
  }

  /// Melanjutkan perekaman GPS tanpa kehilangan jarak maupun jejak.
  Future<bool> resumeRoute() async {
    if (routeStatus != RouteStatus.paused) return routeStatus == RouteStatus.running;
    try {
      await GpsTracker.ensurePermission();
    } on GpsException catch (e) {
      gpsError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      gpsError = 'Izin lokasi gagal diperiksa: $e';
      notifyListeners();
      return false;
    }
    routeStatus = RouteStatus.running;
    _routeStopwatch?.start();
    gps.resume(onUpdate: _onGpsUpdate, onError: _onGpsError);
    notifyListeners();
    return true;
  }

  RouteEntry? finishRoute() {
    if (routeStatus == RouteStatus.idle) return null;
    _timer?.cancel();
    _timer = null;
    _routeStopwatch?.stop();
    _routeStopwatch = null;
    final gpsResult = gps.stop();
    recordedDistanceKm = gpsResult.distanceMeters / 1000;
    liveTrackPoints = gpsResult.points;
    final distance = double.parse(recordedDistanceKm.toStringAsFixed(2));
    final duration = elapsedSec;
    final points = gpsResult.points
        .map((p) => GeoPoint(p.latitude, p.longitude))
        .toList();
    final entry = RouteEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: '${routeMode.label} tercatat',
      mode: routeMode,
      distanceKm: distance,
      durationSec: duration,
      tags: List<String>.from(selectedTags),
      date: DateTime.now(),
      points: points,
    );
    routes.insert(0, entry);
    distanceTodayKm += distance;
    elapsedSec = 0;
    recordedDistanceKm = 0;
    liveTrackPoints = [];
    gpsError = null;
    routeStatus = RouteStatus.idle;
    notifyListeners();
    return entry;
  }

  void addManualRoute({
    required double distanceKm,
    required int durationSec,
    required RouteMode mode,
    required List<String> tags,
    String? title,
  }) {
    final entry = RouteEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title?.trim().isEmpty ?? true
          ? 'Input manual · ${mode.label}'
          : title!.trim(),
      mode: mode,
      distanceKm: distanceKm,
      durationSec: durationSec,
      tags: tags,
      date: DateTime.now(),
    );
    routes.insert(0, entry);
    distanceTodayKm += distanceKm;
    notifyListeners();
  }

  double get currentPace {
    if (recordedDistanceKm <= 0 || elapsedSec <= 0) return 0;
    return (elapsedSec / 60) / recordedDistanceKm;
  }

  double get mapProgress =>
      routeStatus == RouteStatus.idle ? 0.28 : (0.28 + (recordedDistanceKm % 2.0) * 0.28).clamp(0.15, 0.95);

  // ---------- Tidur ----------

  bool get isSleeping => sleepStartedAt != null;

  int get sleepElapsedSec => sleepStartedAt == null
      ? 0
      : DateTime.now().difference(sleepStartedAt!).inSeconds;

  void toggleSleepTracking() {
    if (isSleeping) {
      final elapsedHours = sleepElapsedSec / 3600;
      if (elapsedHours >= 0.05) {
        final night = SleepNight(
          day: 'Hp',
          hours: double.parse(elapsedHours.clamp(0.1, 16.0).toStringAsFixed(2)),
          triggers: List<String>.from(sleepTriggers),
          wakeStatus: wakeStatus,
          date: DateTime.now(),
        );
        if (sleepWeek.isNotEmpty) {
          sleepWeek[sleepWeek.length - 1] = night;
        }
        sleep14[sleep14.length - 1] = night.hours;
      }
      sleepStartedAt = null;
      sleepEndedAt = DateTime.now();
      _sleepTimer?.cancel();
      _sleepTimer = null;
    } else {
      sleepStartedAt = DateTime.now();
      _sleepTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (isSleeping) notifyListeners();
      });
    }
    notifyListeners();
  }

  void toggleSleepTrigger(String trigger) {
    if (sleepTriggers.contains(trigger)) {
      sleepTriggers.remove(trigger);
    } else {
      sleepTriggers.add(trigger);
    }
    notifyListeners();
  }

  void setWakeStatus(String value) {
    wakeStatus = wakeStatus == value ? null : value;
    if (sleepWeek.isNotEmpty) {
      sleepWeek[sleepWeek.length - 1] = SleepNight(
        day: sleepWeek.last.day,
        hours: sleepWeek.last.hours,
        triggers: List<String>.from(sleepTriggers),
        wakeStatus: wakeStatus,
        date: sleepWeek.last.date,
      );
    }
    notifyListeners();
  }

  double get sleepDebtHours {
    const days = 7;
    if (sleepWeek.isEmpty) return 0;
    final total = sleepWeek.fold<double>(0, (sum, n) => sum + n.hours);
    return (targetSleepHours * days - total).clamp(0, 50).toDouble();
  }

  double get sleepAverage14 =>
      sleep14.isEmpty ? 0 : sleep14.reduce((a, b) => a + b) / sleep14.length;

  // ---------- Profil ----------

  void setTargetDistance(double value) {
    targetDistanceKm = value.clamp(1.0, 30.0);
    notifyListeners();
  }

  void setTargetWater(int value) {
    targetWaterMl = value.clamp(500, 6000);
    notifyListeners();
  }

  void setTargetSleep(double value) {
    targetSleepHours = value.clamp(5.0, 10.0);
    notifyListeners();
  }

  void toggleSitReminder() {
    sitReminder = !sitReminder;
    notifyListeners();
  }

  void toggleDarkTheme() {
    darkTheme = !darkTheme;
    notifyListeners();
  }

  double get totalDistanceKm =>
      routes.fold<double>(0, (sum, r) => sum + r.distanceKm);

  double get averageSleep =>
      sleepWeek.isEmpty ? 0 : sleepWeek.fold<double>(0, (s, n) => s + n.hours) / sleepWeek.length;

  int get daysRecorded {
    final days = <String>{
      for (final r in routes) r.date.toIso8601String().substring(0, 10),
      for (final n in sleepWeek) if (n.hours > 0) 'tidur-${n.day}',
    };
    return days.length;
  }

  // ---------- Ekspor / Impor lokal ----------

  Map<String, dynamic> toJsonMap() => {
    'app': 'Langkahku',
    'version': 2,
    'exportedAt': DateTime.now().toIso8601String(),
    'mode': 'Lokal',
    'user': {'name': userName},
    'targets': {
      'distanceKm': targetDistanceKm,
      'waterMl': targetWaterMl,
      'sleepHours': targetSleepHours,
    },
    'preferences': {
      'sitReminder': sitReminder,
      'darkTheme': darkTheme,
    },
    'today': {
      'date': todayDate,
      'distanceKm': distanceTodayKm,
      'hydrationMl': hydrationMl,
      'mood': mood,
      'energy': energy,
    },
    'routeMode': routeMode.name,
    'routes': routes.map((r) => r.toJson()).toList(),
    'sleep': sleepWeek.map((n) => n.toJson()).toList(),
    'sleep14': sleep14,
    'sleepTriggers': sleepTriggers.toList(),
    'wakeStatus': wakeStatus,
    'sleepStartedAt': sleepStartedAt?.toIso8601String(),
    'sleepEndedAt': sleepEndedAt?.toIso8601String(),
  };

  String exportJson() => const JsonEncoder.withIndent('  ').convert(toJsonMap());

  String exportCsv() {
    final buf = StringBuffer();
    buf.writeln('tanggal,jenis,judul,jarak_km,durasi_menit,tag');
    for (final r in routes) {
      final row = [
        r.date.toIso8601String().substring(0, 10),
        r.mode.name,
        r.title.replaceAll('"', '""'),
        r.distanceKm.toStringAsFixed(2),
        (r.durationSec / 60).round().toString(),
        r.tags.join('|'),
      ].map((v) => '"$v"').join(',');
      buf.writeln(row);
    }
    buf.writeln();
    buf.writeln('hari,jam_tidur,pemicu,status_bangun');
    for (final n in sleepWeek) {
      final row = [
        n.day,
        n.hours.toStringAsFixed(2),
        n.triggers.join('|'),
        n.wakeStatus ?? '',
      ].map((v) => '"$v"').join(',');
      buf.writeln(row);
    }
    return buf.toString();
  }

  /// Mengimpor data dari JSON (utuh) atau CSV (riwayat rute).
  /// Mengembalikan pesan hasil untuk ditampilkan ke pengguna.
  String importData(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return 'Berkas kosong.';
    if (text.startsWith('{')) {
      try {
        final map = jsonDecode(text) as Map<String, dynamic>;
        if (map['app'] != 'Langkahku') {
          return 'Berkas bukan cadangan Langkahku.';
        }
        final importedRoutes = (map['routes'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(RouteEntry.fromJson)
            .toList();
        if (importedRoutes.isNotEmpty) {
          routes
            ..clear()
            ..addAll(importedRoutes);
        }
        applyData(map);
        notifyListeners();
        return 'Berhasil mengimpor ${importedRoutes.length} rute & pengaturan.';
      } catch (_) {
        return 'Format JSON tidak dikenali.';
      }
    }

    // CSV sederhana: baris rute dengan kolom "tanggal,jenis,judul,jarak_km,..."
    try {
      final lines = const LineSplitter().convert(text).where((l) => l.trim().isNotEmpty).toList();
      int count = 0;
      for (final line in lines.skip(1)) {
        if (!line.contains('jarak_km')) {
          final cells = _parseCsvRow(line);
          if (cells.length < 4) continue;
          final km = double.tryParse(cells[3].replaceAll(',', '.'));
          if (km == null) continue;
          final tags = cells.length > 5
              ? cells[5].split('|').where((t) => t.isNotEmpty).toList()
              : <String>[];
          routes.add(RouteEntry(
            id: 'csv-${DateTime.now().microsecondsSinceEpoch}-$count',
            title: cells.length > 2 && cells[2].isNotEmpty ? cells[2] : 'Rute impor',
            mode: RouteModeX.fromString(cells[1].toLowerCase()),
            distanceKm: km,
            durationSec: cells.length > 4
                ? ((int.tryParse(cells[4]) ?? 0) * 60)
                : 0,
            tags: tags,
            date: DateTime.tryParse(cells[0]) ?? DateTime.now(),
          ));
          count++;
        }
      }
      if (count == 0) return 'Tidak ada baris rute yang bisa dibaca.';
      notifyListeners();
      return 'Berhasil mengimpor $count rute dari CSV.';
    } catch (_) {
      return 'Format CSV tidak dikenali.';
    }
  }

  static List<String> _parseCsvRow(String line) {
    final result = <String>[];
    final buffer = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final c = line[i];
      if (c == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          buffer.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (c == ',' && !inQuotes) {
        result.add(buffer.toString());
        buffer.clear();
      } else {
        buffer.write(c);
      }
    }
    result.add(buffer.toString());
    return result;
  }

  @override
  void dispose() {
    gps.dispose();
    _persistTimer?.cancel();
    _timer?.cancel();
    _sleepTimer?.cancel();
    super.dispose();
  }
}
