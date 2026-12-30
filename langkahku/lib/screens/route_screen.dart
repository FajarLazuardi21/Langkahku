import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../theme/langkah_theme.dart';
import '../utils/format.dart';
import '../widgets/route_map.dart';
import '../widgets/ui.dart';

class RouteScreen extends StatelessWidget {
  const RouteScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final running = state.routeStatus == RouteStatus.running;
    final paused = state.routeStatus == RouteStatus.paused;

    return ListView(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 24, 20, 120),
      children: [
        const ScreenHeader(
          eyebrow: 'Pencatatan langkah',
          title: 'Rute',
          subtitle: 'Pilih mode, lalu rekam jarak asli lewat GPS perangkatmu.',
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            for (final mode in RouteMode.values) ...[
              if (mode.index > 0) const SizedBox(width: 8),
              Expanded(
                child: _ModeButton(
                  mode: mode,
                  selected: state.routeMode == mode,
                  onTap: () => state.setRouteMode(mode),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        RouteMap(
          state: state,
          running: running,
          paused: paused,
          onLocate: () => state.locateMe(),
        ),
        const SizedBox(height: 14),
        _MetricsCard(state: state),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: SoftButton(
                label: paused ? 'Lanjut' : 'Mulai',
                height: 48,
                onPressed: paused
                    ? () => state.resumeRoute()
                    : running
                        ? null
                        : () => state.startRoute(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SoftButton(
                label: 'Jeda',
                filled: false,
                height: 48,
                onPressed: running ? state.pauseRoute : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SoftButton(
                label: 'Selesai',
                filled: false,
                height: 48,
                onPressed: (running || paused)
                    ? () {
                        final entry = state.finishRoute();
                        if (entry != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Rute tersimpan · ${fmtKm(entry.distanceKm)}'),
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: p.text,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          );
                        }
                      }
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SoftButton(
          label: 'Input Manual',
          filled: false,
          height: 48,
          onPressed: () => _showManualSheet(context, state),
        ),
        const SizedBox(height: 26),
        SectionTitle(
          title: 'Tag rute',
          subtitle: 'Pilih suasana jalur yang kamu lalui',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final tag in AppState.routeTags)
              SoftChip(
                label: tag,
                selected: state.selectedTags.contains(tag),
                onTap: () => state.toggleTag(tag),
              ),
          ],
        ),
        const SizedBox(height: 28),
        SectionTitle(
          title: 'Riwayat rute',
          subtitle: '${state.routes.length} catatan tersimpan',
        ),
        const SizedBox(height: 12),
        if (state.routes.isEmpty)
          SoftCard(
            padding: const EdgeInsets.all(18),
            child: Text(
              'Belum ada rute tercatat. Tekan Mulai untuk merekam jalur dengan GPS atau pilih Input Manual.',
              style: TextStyle(color: p.muted, fontSize: 12.5, height: 1.5),
            ),
          )
        else
          ...state.routes.take(5).map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RouteTile(entry: r),
              )),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final RouteMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? p.primary : p.surface,
          borderRadius: BorderRadius.circular(14),
          border: selected ? null : Border.all(color: p.divider),
        ),
        child: Text(
          mode.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? p.onPrimary : p.text,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MetricsCard extends StatelessWidget {
  const _MetricsCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final activeDistance = state.routeStatus == RouteStatus.idle
        ? 0.0
        : state.recordedDistanceKm;
    final pace = state.routeMode == RouteMode.sepeda
        ? (state.elapsedSec > 0
            ? '${fmtNum(activeDistance / (state.elapsedSec / 3600))} km/j'
            : '— km/j')
        : fmtPace(state.currentPace);

    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      child: Row(
        children: [
          _Metric(label: 'Jarak', value: fmtKm(activeDistance)),
          Container(width: 1, height: 40, color: p.divider),
          _Metric(label: 'Durasi', value: fmtDuration(state.elapsedSec)),
          Container(width: 1, height: 40, color: p.divider),
          _Metric(label: state.routeMode == RouteMode.sepeda ? 'Kecepatan' : 'Pace', value: pace),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: p.muted,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteTile extends StatelessWidget {
  const _RouteTile({required this.entry});

  final RouteEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SoftCard(
      padding: const EdgeInsets.all(16),
      radius: 16,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${entry.mode.label}  ·  ${fmtDate(entry.date)}  ·  ${fmtDurationShort(entry.durationSec)}',
                  style: TextStyle(color: p.muted, fontSize: 11.5),
                ),
                if (entry.tags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final tag in entry.tags.take(3))
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: p.surfaceAlt,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(tag, style: TextStyle(color: p.muted, fontSize: 10.5)),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            fmtKm(entry.distanceKm),
            style: TextStyle(
              color: p.primary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

void _showManualSheet(BuildContext context, AppState state) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ManualEntrySheet(state: state),
  );
}

class _ManualEntrySheet extends StatefulWidget {
  const _ManualEntrySheet({required this.state});

  final AppState state;

  @override
  State<_ManualEntrySheet> createState() => _ManualEntrySheetState();
}

class _ManualEntrySheetState extends State<_ManualEntrySheet> {
  final _distance = TextEditingController(text: '3,0');
  final _minutes = TextEditingController(text: '38');
  final _title = TextEditingController();
  RouteMode _mode = RouteMode.jalan;
  final Set<String> _tags = {};

  @override
  void dispose() {
    _distance.dispose();
    _minutes.dispose();
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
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
                const SizedBox(height: 18),
                Text(
                  'Input rute manual',
                  style: TextStyle(color: p.text, fontSize: 19, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Catat perjalanan yang tidak sempat direkam GPS.',
                  style: TextStyle(color: p.muted, fontSize: 13),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    for (final m in RouteMode.values) ...[
                      if (m.index > 0) const SizedBox(width: 8),
                      Expanded(
                        child: SoftChip(
                          label: m.label,
                          selected: _mode == m,
                          onTap: () => setState(() => _mode = m),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _Field(
                        controller: _distance,
                        label: 'Jarak (km)',
                        keyboard: TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Field(
                        controller: _minutes,
                        label: 'Durasi (menit)',
                        keyboard: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _Field(
                  controller: _title,
                  label: 'Judul rute (opsional)',
                  keyboard: TextInputType.text,
                ),
                const SizedBox(height: 14),
                Text(
                  'Tag',
                  style: TextStyle(color: p.muted, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final tag in AppState.routeTags)
                      SoftChip(
                        label: tag,
                        compact: true,
                        selected: _tags.contains(tag),
                        onTap: () => setState(() {
                          _tags.contains(tag) ? _tags.remove(tag) : _tags.add(tag);
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                SoftButton(
                  label: 'Simpan Rute',
                  onPressed: () {
                    final km = double.tryParse(_distance.text.replaceAll(',', '.')) ?? 0;
                    final min = int.tryParse(_minutes.text) ?? 0;
                    if (km <= 0 || min <= 0) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Isi jarak dan durasi dengan angka positif.')),
                      );
                      return;
                    }
                    widget.state.addManualRoute(
                      distanceKm: km,
                      durationSec: min * 60,
                      mode: _mode,
                      tags: List<String>.from(_tags),
                      title: _title.text,
                    );
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.keyboard,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType keyboard;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: p.muted, fontSize: 12.5),
        filled: true,
        fillColor: p.surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.primary),
        ),
      ),
      style: TextStyle(color: p.text, fontSize: 14, fontWeight: FontWeight.w600),
    );
  }
}
