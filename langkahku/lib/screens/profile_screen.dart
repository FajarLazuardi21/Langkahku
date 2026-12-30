import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/local_database.dart';
import '../data/local_file.dart' if (dart.library.html) '../data/local_file_web.dart';
import '../theme/langkah_theme.dart';
import '../utils/format.dart';
import '../widgets/ui.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.state,
    this.account,
    this.onLogout,
    this.onDeleteAccount,
  });

  final AppState state;
  final Account? account;
  final VoidCallback? onLogout;
  final Future<void> Function()? onDeleteAccount;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return ListView(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 24, 20, 120),
      children: [
        const ScreenHeader(eyebrow: 'Akun & preferensi', title: 'Profil'),
        const SizedBox(height: 22),
        SoftCard(
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: p.primarySoft,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  state.userInitials,
                  style: TextStyle(color: p.primary, fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.userName,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Langkah kecil yang konsisten.',
                      style: TextStyle(color: p.muted, fontSize: 12.5),
                    ),
                    if (account != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        account!.email,
                        style: TextStyle(color: p.muted, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: p.surfaceAlt,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Mode Lokal',
                            style: TextStyle(
                              color: p.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: p.primarySoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Tersimpan otomatis',
                            style: TextStyle(
                              color: p.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Total Jarak',
                value: fmtNum(state.totalDistanceKm),
                unit: 'km',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Rata-rata Tidur',
                value: fmtHours(state.averageSleep),
                unit: '',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Hari Tercatat',
                value: '${state.daysRecorded}',
                unit: 'hari',
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        SectionTitle(title: 'Target harian', subtitle: 'Penyesuaian kecil yang terasa ringan'),
        const SizedBox(height: 10),
        SoftCard(
          child: Column(
            children: [
              StepperRow(
                title: 'Target jarak',
                valueText: '${fmtNum(state.targetDistanceKm)} km',
                canDecrease: state.targetDistanceKm > 1,
                canIncrease: state.targetDistanceKm < 30,
                onDecrease: () => state.setTargetDistance(state.targetDistanceKm - 0.5),
                onIncrease: () => state.setTargetDistance(state.targetDistanceKm + 0.5),
              ),
              Divider(color: p.divider, height: 1),
              StepperRow(
                title: 'Target air',
                valueText: '${fmtNum(state.targetWaterMl.toDouble(), decimals: 0)} ml',
                canDecrease: state.targetWaterMl > 500,
                canIncrease: state.targetWaterMl < 6000,
                onDecrease: () => state.setTargetWater(state.targetWaterMl - 250),
                onIncrease: () => state.setTargetWater(state.targetWaterMl + 250),
              ),
              Divider(color: p.divider, height: 1),
              StepperRow(
                title: 'Target tidur',
                valueText: fmtHours(state.targetSleepHours),
                canDecrease: state.targetSleepHours > 5,
                canIncrease: state.targetSleepHours < 10,
                onDecrease: () => state.setTargetSleep(state.targetSleepHours - 0.5),
                onIncrease: () => state.setTargetSleep(state.targetSleepHours + 0.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        SectionTitle(title: 'Pengingat & tampilan'),
        const SizedBox(height: 10),
        SoftCard(
          child: Column(
            children: [
              ToggleRow(
                title: 'Pengingat jeda duduk',
                subtitle: 'Setiap 60 menit saat kamu aktif',
                value: state.sitReminder,
                onChanged: (_) => state.toggleSitReminder(),
              ),
              Divider(color: p.divider, height: 1),
              ToggleRow(
                title: 'Tema gelap',
                subtitle: 'Warna lebih lembut untuk malam hari',
                value: state.darkTheme,
                onChanged: (_) => state.toggleDarkTheme(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        SectionTitle(title: 'Data & cadangan', subtitle: 'Tersimpan otomatis per akun; ekspor atau impor kapan saja'),
        const SizedBox(height: 10),
        SoftCard(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: SoftButton(
                      label: 'Ekspor JSON',
                      filled: false,
                      height: 46,
                      onPressed: () => _showExportSheet(context, state, 'json'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SoftButton(
                      label: 'Ekspor CSV',
                      filled: false,
                      height: 46,
                      onPressed: () => _showExportSheet(context, state, 'csv'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SoftButton(
                label: 'Impor Data (JSON / CSV)',
                filled: false,
                height: 46,
                onPressed: () => _showImportSheet(context, state),
              ),
            ],
          ),
        ),
        if (account != null) ...[
          const SizedBox(height: 26),
          SectionTitle(title: 'Sesi akun', subtitle: 'Keluar tidak menghapus catatanmu'),
          const SizedBox(height: 10),
          SoftCard(
            child: Column(
              children: [
                SoftButton(
                  label: 'Keluar dari Akun',
                  filled: false,
                  height: 46,
                  onPressed: onLogout,
                ),
                if (onDeleteAccount != null) ...[
                  const SizedBox(height: 10),
                  SoftButton(
                    label: 'Hapus Akun & Semua Data',
                    filled: false,
                    color: Theme.of(context).colorScheme.error.withValues(alpha: 0.08),
                    foreground: Theme.of(context).colorScheme.error,
                    height: 46,
                    onPressed: () => _confirmDelete(context, onDeleteAccount!),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        SoftCard(
          color: p.mist,
          border: Border.all(color: p.mistFg.withValues(alpha: 0.1)),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Catatan non-medis',
                style: TextStyle(
                  color: p.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Langkahku adalah jurnal gaya hidup untuk refleksi diri. Seluruh saran bersifat umum dan bukan diagnosa, pengobatan, atau pengganti konsultasi dengan tenaga kesehatan profesional.',
                style: TextStyle(
                  color: p.text.withValues(alpha: 0.78),
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

void _confirmDelete(BuildContext context, Future<void> Function() onDelete) {
  final p = context.palette;
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.surface,
      title: Text(
        'Hapus akun?',
        style: TextStyle(color: p.text, fontSize: 17, fontWeight: FontWeight.w700),
      ),
      content: Text(
        'Seluruh rute, tidur, dan pengaturan milik akun ini akan dihapus permanen dari perangkat.',
        style: TextStyle(color: p.muted, fontSize: 13, height: 1.5),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text('Batal', style: TextStyle(color: p.muted)),
        ),
        TextButton(
          onPressed: () async {
            Navigator.pop(ctx);
            await onDelete();
          },
          child: Text(
            'Hapus',
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SoftCard(
      padding: const EdgeInsets.all(15),
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: p.text,
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          if (unit.isNotEmpty)
            Text(unit, style: TextStyle(color: p.muted, fontSize: 11)),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              color: p.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

void _showExportSheet(BuildContext context, AppState state, String format) {
  final content = format == 'json' ? state.exportJson() : state.exportCsv();
  final fileName =
      'langkahku-${DateTime.now().toIso8601String().substring(0, 10)}.$format';
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: _DataSheet(
          title: 'Ekspor $format',
          subtitle: 'Data yang akan disimpan secara lokal:',
          content: content,
          actions: [
            SoftButton(
              label: 'Salin ke Papan Klip',
              filled: false,
              height: 46,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: content));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Data berhasil disalin.')),
                );
              },
            ),
            const SizedBox(height: 10),
            FutureBuilder<String>(
              future: defaultExportDir(),
              builder: (context, snap) {
                final dir = snap.data ?? '';
                return SoftButton(
                  label: dir.isEmpty ? 'Simpan tidak tersedia' : 'Simpan ke $dir',
                  height: 46,
                  onPressed: dir.isEmpty
                      ? null
                      : () async {
                          try {
                            final path = await saveTextFile(fileName, content);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Tersimpan di $path')),
                              );
                            }
                          } catch (_) {
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Gagal menyimpan berkas. Gunakan Salin.'),
                                ),
                              );
                            }
                          }
                        },
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

void _showImportSheet(BuildContext context, AppState state) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: _ImportSheet(state: state),
      ),
    ),
  );
}

class _DataSheet extends StatelessWidget {
  const _DataSheet({
    required this.title,
    required this.subtitle,
    required this.content,
    required this.actions,
  });

  final String title;
  final String subtitle;
  final String content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).padding.bottom + 24),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.82),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.divider,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(color: p.text, fontSize: 19, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: p.muted, fontSize: 12.5)),
          const SizedBox(height: 14),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  content,
                  style: TextStyle(
                    color: p.text.withValues(alpha: 0.85),
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...actions,
        ],
      ),
    );
  }
}

class _ImportSheet extends StatefulWidget {
  const _ImportSheet({required this.state});

  final AppState state;

  @override
  State<_ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<_ImportSheet> {
  final _controller = TextEditingController();
  final _pathController = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _controller.dispose();
    _pathController.dispose();
    super.dispose();
  }

  Future<void> _runImport(String raw) async {
    final result = widget.state.importData(raw);
    if (!mounted) return;
    setState(() => _message = result);
    if (result.startsWith('Berhasil')) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      if (context.mounted) Navigator.pop(context);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.divider,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Impor data',
              style: TextStyle(color: p.text, fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Tempel isi JSON/CSV atau masukkan lokasi berkas di perangkat.',
              style: TextStyle(color: p.muted, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'Isi JSON atau CSV',
                labelStyle: TextStyle(color: p.muted, fontSize: 12.5),
                filled: true,
                fillColor: p.surfaceAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              style: TextStyle(color: p.text, fontFamily: 'monospace', fontSize: 11.5),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pathController,
              decoration: InputDecoration(
                labelText: 'Atau path berkas lokal',
                hintText: '/storage/emulated/0/Download/langkahku.json',
                hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.6), fontSize: 11),
                labelStyle: TextStyle(color: p.muted, fontSize: 12.5),
                filled: true,
                fillColor: p.surfaceAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              style: TextStyle(color: p.text, fontSize: 12.5),
            ),
            if (_message != null) ...[
              const SizedBox(height: 10),
              Text(
                _message!,
                style: TextStyle(color: p.skyFg, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 16),
            SoftButton(
              label: 'Impor Sekarang',
              onPressed: () async {
                final pasted = _controller.text.trim();
                if (pasted.isNotEmpty) {
                  _runImport(pasted);
                  return;
                }
                final path = _pathController.text.trim();
                if (path.isEmpty) {
                  setState(() => _message = 'Tempel data atau isi path berkas terlebih dahulu.');
                  return;
                }
                final raw = await readTextFile(path);
                if (raw == null) {
                  setState(() => _message = 'Berkas tidak ditemukan di path tersebut.');
                  return;
                }
                _runImport(raw);
              },
            ),
          ],
        ),
      ),
    );
  }
}
