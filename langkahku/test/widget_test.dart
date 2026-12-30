import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:langkahku/data/local_database.dart';
import 'package:langkahku/main.dart';

/// Scroll vertikal halaman (bukan PageView horizontal maupun peta interaktif).
Finder verticalScrollable() => find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ).first;

/// Menggulir lewat posisi scroll secara deterministik agar gestur drag tidak
/// ditangkap oleh peta interaktif yang berada di dalam halaman.
Future<bool> scrollUntil(
  WidgetTester tester,
  bool Function() found, {
  bool up = false,
}) async {
  final position = tester.state<ScrollableState>(verticalScrollable()).position;
  if (!position.hasContentDimensions) return found();
  final max = position.maxScrollExtent;
  if (up) {
    for (var offset = max; offset >= -300; offset -= 300) {
      position.jumpTo(offset.clamp(0.0, max));
      await tester.pumpAndSettle();
      if (found()) return true;
    }
  } else {
    for (var offset = 0.0; offset <= max + 300; offset += 300) {
      position.jumpTo(offset.clamp(0.0, max));
      await tester.pumpAndSettle();
      if (found()) return true;
    }
  }
  return found();
}

/// Menggulir ke teks target, termasuk widget yang belum dibangun ListView secara lazy.
Future<void> scrollToText(WidgetTester tester, String text, {bool up = false}) async {
  final found = await scrollUntil(
    tester,
    () => find.text(text).evaluate().isNotEmpty,
    up: up,
  );
  expect(found, isTrue, reason: 'Teks "$text" tidak ditemukan');
}

Future<void> scrollToContaining(WidgetTester tester, String text) async {
  final found = await scrollUntil(
    tester,
    () => find.textContaining(text).evaluate().isNotEmpty,
  );
  expect(found, isTrue, reason: 'Teks "$text" tidak ditemukan');
}

Future<void> scrollToTop(WidgetTester tester) async {
  final position = tester.state<ScrollableState>(verticalScrollable()).position;
  if (position.hasContentDimensions) position.jumpTo(0);
  await tester.pumpAndSettle();
}

/// Meniru layanan GPS perangkat agar alur izin & jarak Haversine dapat diuji.
MockStreamHandlerEventSink? _gpsSink;

void mockGps({bool serviceEnabled = true, int permission = 2}) {
  const channel = MethodChannel('flutter.baseflow.com/geolocator');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
    switch (call.method) {
      case 'isLocationServiceEnabled':
        return serviceEnabled;
      case 'checkPermission':
      case 'requestPermission':
        return permission;
      case 'getCurrentPosition':
        return fakePosition(-6.2, 106.8);
      default:
        return null;
    }
  });
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockStreamHandler(
    const EventChannel('flutter.baseflow.com/geolocator_updates'),
    MockStreamHandler.inline(
      onListen: (_, sink) {
        _gpsSink = sink;
      },
      onCancel: (_) => _gpsSink = null,
    ),
  );
}

Map<String, dynamic> fakePosition(double lat, double lng, {int seconds = 0}) => {
      'latitude': lat,
      'longitude': lng,
      'accuracy': 4.0,
      'altitude': 0.0,
      'altitude_accuracy': 0.0,
      'heading': 0.0,
      'speed': 1.2,
      'speed_accuracy': 0.0,
      'timestamp': DateTime.now()
          .add(Duration(seconds: seconds))
          .millisecondsSinceEpoch,
    };

Future<void> pumpAuth(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  await LocalDatabase.instance.resetForTesting();
  _gpsSink = null;
  await tester.binding.setSurfaceSize(const Size(390, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const LangkahkuApp());
  await tester.pumpAndSettle();
}

Future<void> registerAccount(
  WidgetTester tester, {
  String name = 'Nara Prameswari',
  String email = 'nara@langkahku.id',
  String password = 'rahasia123',
}) async {
  expect(find.text('Buat akunmu'), findsOneWidget);
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), name);
  await tester.enterText(fields.at(1), email);
  await tester.enterText(fields.at(2), password);
  await tester.enterText(fields.at(3), password);
  await tester.tap(find.text('Buat Akun'));
  await tester.pumpAndSettle();
}

Future<void> pumpMobile(WidgetTester tester) async {
  await pumpAuth(tester);
  await registerAccount(tester);
}

Future<void> logout(WidgetTester tester) async {
  await tester.tap(find.text('Profil').last);
  await tester.pumpAndSettle();
  await scrollToText(tester, 'Keluar dari Akun');
  await tester.tap(find.text('Keluar dari Akun'));
  await tester.pumpAndSettle();
}

Future<void> login(WidgetTester tester, {String password = 'rahasia123'}) async {
  expect(find.text('Selamat datang kembali'), findsOneWidget);
  await tester.enterText(find.byType(TextField).at(0), 'nara@langkahku.id');
  await tester.enterText(find.byType(TextField).at(1), password);
  await tester.tap(find.text('Masuk').last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Gerbang login: wajib daftar/masuk sebelum membuka jurnal',
      (WidgetTester tester) async {
    await pumpAuth(tester);

    expect(find.text('Buat akunmu'), findsOneWidget);
    expect(find.text('Buat Akun'), findsOneWidget);
    expect(find.text('Gimana langkahmu hari ini?'), findsNothing);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Nara Prameswari');
    await tester.enterText(fields.at(1), 'nara@langkahku.id');
    await tester.enterText(fields.at(2), '123');
    await tester.enterText(fields.at(3), '123');
    await tester.tap(find.text('Buat Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi minimal 6 karakter.'), findsOneWidget);

    await tester.enterText(fields.at(2), 'rahasia123');
    await tester.enterText(fields.at(3), 'rahasia123');
    await tester.tap(find.text('Buat Akun'));
    await tester.pumpAndSettle();
    expect(find.text('Gimana langkahmu hari ini?'), findsOneWidget);

    await logout(tester);
    await login(tester, password: 'salah123');
    expect(find.text('Kata sandi tidak sesuai.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), 'rahasia123');
    await tester.tap(find.text('Masuk').last);
    await tester.pumpAndSettle();
    expect(find.text('Gimana langkahmu hari ini?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Akun baru selalu dimulai dari nol (tidak ada data contoh)',
      (WidgetTester tester) async {
    await pumpMobile(tester);

    expect(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().contains('0,0'),
      ),
      findsWidgets,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().contains('0 ml'),
      ),
      findsWidgets,
    );
    expect(find.text('mulai dari nol'), findsOneWidget);
    expect(find.text('Belum ada catatan tidur'), findsOneWidget);

    await tester.tap(find.text('Rute').last);
    await tester.pumpAndSettle();
    expect(find.text('0,0 km'), findsWidgets);
    await scrollToContaining(tester, 'Belum ada rute tercatat');

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    expect(find.text('Total Jarak'), findsOneWidget);
    expect(find.text('0,0'), findsWidgets);
    expect(find.text('0'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Data tersimpan permanen per akun setelah keluar & masuk lagi',
      (WidgetTester tester) async {
    await pumpMobile(tester);

    await scrollToText(tester, '250 ml');
    await tester.tap(find.text('250 ml'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Rute').last);
    await tester.pumpAndSettle();
    await scrollToText(tester, 'Input Manual');
    await tester.tap(find.text('Input Manual'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), 'Jalan sore uji simpan');
    await tester.tap(find.text('Simpan Rute'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    await scrollToText(tester, 'Tema gelap');
    await tester.tap(find.text('Tema gelap'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark);

    await logout(tester);
    await login(tester);

    expect(Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark);
    await scrollToText(tester, '250 ml');
    expect(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().contains('250'),
      ),
      findsWidgets,
    );
    await tester.tap(find.text('Rute').last);
    await tester.pumpAndSettle();
    await scrollToText(tester, 'Jalan sore uji simpan');
    expect(find.text('Jalan sore uji simpan'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GPS nyata: jarak Haversine, jeda/lanjut, simpan & pulihkan',
      (WidgetTester tester) async {
    mockGps();
    await pumpMobile(tester);
    await tester.tap(find.text('Rute').last);
    await tester.pumpAndSettle();
    expect(find.text('GPS siap'), findsOneWidget);

    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    expect(find.text('Merekam GPS'), findsOneWidget);

    // 0,001 derajat lintang ≈ 111 meter.
    _gpsSink!.success(fakePosition(-6.2000, 106.8000, seconds: 0));
    await tester.pump();
    _gpsSink!.success(fakePosition(-6.2010, 106.8000, seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('0,1 km'), findsWidgets);

    await tester.tap(find.text('Jeda'));
    await tester.pumpAndSettle();
    expect(find.text('GPS dijeda'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Merekam GPS'), findsOneWidget);
    expect(_gpsSink, isNotNull);

    _gpsSink!.success(fakePosition(-6.2020, 106.8000, seconds: 20));
    await tester.pumpAndSettle();
    expect(find.text('0,2 km'), findsWidgets);

    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    await scrollToText(tester, 'Jalan tercatat');
    expect(find.text('Jalan tercatat'), findsOneWidget);
    expect(find.text('0,2 km'), findsWidgets);

    // Jurnal GPS ikut tersimpan setelah keluar & masuk lagi.
    await logout(tester);
    await login(tester);
    await tester.tap(find.text('Rute').last);
    await tester.pumpAndSettle();
    await scrollToText(tester, 'Jalan tercatat');
    expect(find.text('Jalan tercatat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GPS mati: menolak merekam dan memberi pesan yang jelas',
      (WidgetTester tester) async {
    mockGps(serviceEnabled: false);
    await pumpMobile(tester);
    await tester.tap(find.text('Rute').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Layanan lokasi (GPS) masih mati'), findsOneWidget);
    expect(find.text('GPS siap'), findsOneWidget);
    expect(find.text('0,0 km'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Navigasi responsif: bottom nav & side nav berpindah tab',
      (WidgetTester tester) async {
    await pumpMobile(tester);

    await tester.tap(find.text('Rute').last);
    await tester.pumpAndSettle();
    expect(find.text('GPS siap'), findsOneWidget);

    await tester.tap(find.text('Tidur').last);
    await tester.pumpAndSettle();
    expect(find.text('Mulai Tidur'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(1180, 820));
    await tester.pumpAndSettle();
    expect(find.text('MENU'), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Total Jarak'), findsOneWidget);
    expect(find.text('nara@langkahku.id'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hari Ini: sapaan, saran adaptif, metrik, check-in & CTA',
      (WidgetTester tester) async {
    await pumpMobile(tester);

    expect(find.text('Gimana langkahmu hari ini?'), findsOneWidget);
    expect(find.text('Saran adaptif'), findsOneWidget);
    expect(find.text('Jarak'), findsWidgets);
    expect(find.text('Hidrasi'), findsOneWidget);

    await scrollToText(tester, '250 ml');
    await tester.tap(find.text('250 ml'));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().contains('250'),
      ),
      findsWidgets,
    );

    await scrollToText(tester, 'Check-in mood & energi');
    await tester.tap(find.text('Tenang'));
    await tester.pump();

    await scrollToText(tester, '+ Mulai Catat Jarak');
    await tester.tap(find.text('+ Mulai Catat Jarak'));
    await tester.pumpAndSettle();
    expect(find.text('GPS siap'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Rute: mode, peta, kontrol, tag & input manual',
      (WidgetTester tester) async {
    await pumpMobile(tester);
    await tester.tap(find.text('Rute').last);
    await tester.pumpAndSettle();

    expect(find.text('Jalan'), findsWidgets);
    expect(find.text('Lari'), findsWidgets);
    expect(find.text('Sepeda'), findsWidgets);
    expect(find.text('GPS siap'), findsOneWidget);
    expect(find.text('Jarak'), findsOneWidget);
    expect(find.text('Durasi'), findsOneWidget);
    expect(find.text('Pace'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);
    expect(find.text('Jeda'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Input Manual'), findsOneWidget);

    await scrollToText(tester, 'Rute Pagi');
    for (final tag in ['Teduh', 'Tanjakan', 'Rute Pagi']) {
      expect(find.text(tag), findsWidgets);
    }

    await scrollToText(tester, 'Input Manual');
    await tester.tap(find.text('Input Manual'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), 'Jalan manual uji');
    await tester.tap(find.text('Simpan Rute'));
    await tester.pumpAndSettle();
    await scrollToText(tester, 'Jalan manual uji');
    expect(find.text('Jalan manual uji'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tidur: 1-tap mulai/bangun, pemicu, status & insight',
      (WidgetTester tester) async {
    await pumpMobile(tester);
    await tester.tap(find.text('Tidur').last);
    await tester.pumpAndSettle();

    expect(find.text('Mulai Tidur'), findsOneWidget);
    expect(find.text('Tidur semalam'), findsOneWidget);
    expect(find.text('Utang tidur mingguan'), findsOneWidget);

    await scrollToText(tester, 'Stres');
    for (final t in ['Kafein', 'Layar', 'Makan malam larut', 'Stres']) {
      expect(find.text(t), findsOneWidget);
    }
    for (final s in ['Segar', 'Mengantuk', 'Pegal']) {
      expect(find.text(s), findsWidgets);
    }
    await scrollToText(tester, 'Insight 14 Hari');
    expect(find.text('Insight 14 Hari'), findsOneWidget);

    await scrollToTop(tester);
    await tester.tap(find.text('Mulai Tidur'));
    await tester.pump();
    expect(find.text('Bangun'), findsOneWidget);
    await tester.tap(find.text('Bangun'));
    await tester.pump();
    expect(find.text('Mulai Tidur'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profil: mode lokal, statistik, target, toggle, ekspor & disclaimer',
      (WidgetTester tester) async {
    await pumpMobile(tester);
    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();

    expect(find.text('Mode Lokal'), findsOneWidget);
    expect(find.text('Tersimpan otomatis'), findsOneWidget);
    expect(find.text('Total Jarak'), findsOneWidget);
    expect(find.text('Rata-rata Tidur'), findsWidgets);
    expect(find.text('Hari Tercatat'), findsOneWidget);

    await scrollToText(tester, 'Target tidur');
    expect(find.text('Target jarak'), findsOneWidget);
    expect(find.text('Target air'), findsOneWidget);
    await scrollToText(tester, 'Tema gelap');
    expect(find.text('Pengingat jeda duduk'), findsOneWidget);

    expect(Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.light);
    await tester.tap(find.text('Tema gelap'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark);

    await scrollToText(tester, 'Catatan non-medis');
    expect(find.text('Catatan non-medis'), findsOneWidget);

    await scrollToText(tester, 'Ekspor JSON');
    await tester.tap(find.text('Ekspor JSON'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ekspor json'), findsOneWidget);
    expect(find.textContaining('"app": "Langkahku"'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
