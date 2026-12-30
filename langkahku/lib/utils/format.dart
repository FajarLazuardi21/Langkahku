// Utilitas format angka & waktu dalam gaya bahasa Indonesia.

String fmtNum(double value, {int decimals = 1}) {
  final fixed = value.toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final intPart = parts[0].replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+)'),
    (m) => '${m[1]}.',
  );
  return decimals == 0 ? intPart : '$intPart,${parts[1]}';
}

String fmtKm(double km) => '${fmtNum(km)} km';

String fmtMl(int ml) => '${fmtNum(ml.toDouble(), decimals: 0)} ml';

String fmtDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  if (h > 0) {
    return '${h}j ${m.toString().padLeft(2, '0')}m';
  }
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

String fmtDurationShort(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  if (h > 0) return '${h}j ${m}m';
  return '$m mnt';
}

String fmtHours(double hours) {
  final totalMin = (hours * 60).round();
  final h = totalMin ~/ 60;
  final m = totalMin % 60;
  return m == 0 ? '${h}j' : '${h}j ${m}m';
}

String fmtPace(double minutesPerKm) {
  if (minutesPerKm <= 0 || minutesPerKm.isInfinite || minutesPerKm.isNaN) {
    return '—';
  }
  final min = minutesPerKm.floor();
  final sec = ((minutesPerKm - min) * 60).round();
  return '$min:${sec.toString().padLeft(2, '0')} /km';
}

String fmtDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
