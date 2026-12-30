import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../theme/langkah_theme.dart';
import '../utils/format.dart';
import '../widgets/ui.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key, required this.state, required this.goToTab});

  final AppState state;
  final ValueChanged<int> goToTab;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final now = DateTime.now();
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    final dateLabel = '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';

    return ListView(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 24, 20, 120),
      children: [
        ScreenHeader(
          eyebrow: dateLabel,
          title: 'Gimana langkahmu hari ini?',
          subtitle: 'Pelan-pelan juga kemajuan, ${state.userName.split(' ').first}.',
          trailing: GestureDetector(
            onTap: () => goToTab(3),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: p.primarySoft,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                state.userInitials,
                style: TextStyle(
                  color: p.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        _AdaptiveCard(state: state, goToTab: goToTab),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _JarakCard(state: state)),
            const SizedBox(width: 12),
            Expanded(child: _HidrasiCard(state: state)),
          ],
        ),
        const SizedBox(height: 14),
        _CheckInCard(state: state),
        const SizedBox(height: 22),
        SoftButton(
          label: '+ Mulai Catat Jarak',
          onPressed: () => goToTab(1),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            'Catatanmu tersimpan lokal di perangkat',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.muted, fontSize: 11.5),
          ),
        ),
      ],
    );
  }
}

class _AdaptiveCard extends StatelessWidget {
  const _AdaptiveCard({required this.state, required this.goToTab});

  final AppState state;
  final ValueChanged<int> goToTab;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = state.suggestion;
    final isRest = s.tone == 'rest';
    final bg = isRest ? p.indigo : p.primarySoft;
    final accent = isRest ? p.indigoFg : p.primary;

    return SoftCard(
      color: bg,
      border: Border.all(color: accent.withValues(alpha: 0.12)),
      padding: const EdgeInsets.all(22),
      onTap: () => goToTab(2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Saran adaptif',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  state.lastNightHours > 0 ? 'dari tidur semalam' : 'mulai dari nol',
                  style: TextStyle(
                    color: p.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: 24,
            height: 3,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 13),
          Text(
            s.badge,
            style: TextStyle(
              color: accent,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.title,
            style: TextStyle(
              color: p.text,
              fontSize: 18.5,
              fontWeight: FontWeight.w700,
              height: 1.3,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.body,
            style: TextStyle(
              color: p.text.withValues(alpha: 0.78),
              fontSize: 13.5,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 18),
          Divider(color: accent.withValues(alpha: 0.16), height: 1),
          const SizedBox(height: 12),
          Text(
            'Tidur ${fmtHours(state.lastNightHours)}  ·  Target ${fmtHours(state.targetSleepHours)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: accent,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _JarakCard extends StatelessWidget {
  const _JarakCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final pct = (state.distanceProgress * 100).round();
    return SoftCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Jarak',
            style: TextStyle(
              color: p.muted,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: fmtNum(state.distanceTodayKm),
                  style: TextStyle(
                    color: p.text,
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
                TextSpan(
                  text: ' / ${fmtNum(state.targetDistanceKm)} km',
                  style: TextStyle(
                    color: p.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ProgressTrack(value: state.distanceProgress, color: p.primary),
          const SizedBox(height: 10),
          Text('$pct% target harian', style: TextStyle(color: p.muted, fontSize: 11)),
        ],
      ),
    );
  }
}

class _HidrasiCard extends StatelessWidget {
  const _HidrasiCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SoftCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hidrasi',
            style: TextStyle(
              color: p.muted,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: fmtNum(state.hydrationMl.toDouble(), decimals: 0),
                  style: TextStyle(
                    color: p.text,
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
                TextSpan(
                  text: ' / ${fmtNum(state.targetWaterMl.toDouble(), decimals: 0)} ml',
                  style: TextStyle(
                    color: p.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          ProgressTrack(value: state.hydrationProgress, color: p.skyFg),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => state.addWater(250),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: p.sky,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '250 ml',
                style: TextStyle(
                  color: p.skyFg,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckInCard extends StatelessWidget {
  const _CheckInCard({required this.state});

  final AppState state;

  static const _moods = ['Tenang', 'Ringan', 'Lelah', 'Gelisah'];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const energyLabels = ['Sangat santai', 'Pelan', 'Cukup', 'Aktif', 'Penuh energi'];

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: 'Check-in mood & energi',
            subtitle: 'Bantu Langkahku menyesuaikan saran untukmu',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mood in _moods)
                SoftChip(
                  label: mood,
                  selected: state.mood == mood,
                  tint: p.sky,
                  tintForeground: p.skyFg,
                  compact: true,
                  onTap: () => state.setMood(mood),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Divider(color: p.divider, height: 1),
          const SizedBox(height: 16),
          Row(
            children: [
              Flexible(
                child: Text(
                  'Energi saat ini',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  state.energy == null ? 'Belum dicatat' : energyLabels[state.energy! - 1],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: p.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (int i = 1; i <= 5; i++) ...[
                if (i > 1) const Spacer(),
                Expanded(
                  child: GestureDetector(
                    onTap: () => state.setEnergy(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 36,
                      decoration: BoxDecoration(
                        color: state.energy != null && i <= state.energy!
                            ? p.primary
                            : p.surfaceAlt,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$i',
                        style: TextStyle(
                          color: state.energy != null && i <= state.energy!
                              ? p.onPrimary
                              : p.muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
