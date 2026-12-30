import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../theme/langkah_theme.dart';
import '../utils/format.dart';
import '../widgets/ui.dart';
import '../widgets/visuals.dart';

class SleepScreen extends StatelessWidget {
  const SleepScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final sleeping = state.isSleeping;
    final debt = state.sleepDebtHours;
    final avg14 = state.sleepAverage14;
    final shortage = state.targetSleepHours - state.lastNightHours;

    String insight =
        'Dalam 14 hari terakhir, rata-rata tidurmu ${fmtHours(avg14)}. '
        'Ritme yang konsisten, meski dimulai 15 menit lebih awal, membantu tubuh memulihkan tenaga.';
    if (state.sleepTriggers.contains('Layar')) {
      insight += ' Karena kamu menandai Layar sebagai pemicu, coba menutup layar 20 menit sebelum berbaring.';
    } else if (state.sleepTriggers.contains('Kafein')) {
      insight += ' Kafein yang kamu tandai paling berpengaruh bisa dicoba dihentikan setelah pukul 14.00.';
    } else if (state.wakeStatus == 'Mengantuk') {
      insight += ' Bangun terasa mengantuk beberapa hari ini—beri ruang untuk istirahat siang yang singkat.';
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 24, 20, 120),
      children: [
        const ScreenHeader(
          eyebrow: 'Istirahat & pemulihan',
          title: 'Tidur',
          subtitle: 'Istirahat adalah bagian dari langkah, bukan jeda dari tujuanmu.',
        ),
        const SizedBox(height: 22),
        SoftCard(
          color: sleeping ? p.indigo : p.primarySoft,
          border: Border.all(
            color: (sleeping ? p.indigoFg : p.primary).withValues(alpha: 0.12),
          ),
          padding: const EdgeInsets.all(22),
          onTap: state.toggleSleepTracking,
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: sleeping ? p.indigoFg : p.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sleeping ? 'Bangun' : 'Mulai Tidur',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      sleeping
                          ? 'Sedang tidur · ${fmtDuration(state.sleepElapsedSec)} · ketuk saat bangun'
                          : 'Satu ketuk saat kamu berbaring, tanpa pengaturan ribet',
                      style: TextStyle(
                        color: p.text.withValues(alpha: 0.72),
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tidur semalam',
                          style: TextStyle(
                            color: p.muted,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          fmtHours(state.lastNightHours),
                          style: TextStyle(
                            color: p.text,
                            fontSize: 31,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: shortage > 0.25 ? p.sky : p.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      shortage > 0.25
                          ? 'Kurang ${fmtHours(shortage)}'
                          : 'Sesuai target',
                      style: TextStyle(
                        color: shortage > 0.25 ? p.skyFg : p.primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: p.surfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Utang tidur mingguan',
                            style: TextStyle(
                              color: p.muted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            debt > 0.05 ? fmtHours(debt) : 'Tidak ada',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '7 malam',
                      style: TextStyle(color: p.muted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SleepBarChart(
                nights: state.sleepWeek,
                targetHours: state.targetSleepHours,
                palette: p,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                title: 'Pemicu tidur',
                subtitle: 'Mana yang paling sering mengganggu istirahatmu?',
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final trigger in AppState.sleepTriggerOptions)
                    SoftChip(
                      label: trigger,
                      selected: state.sleepTriggers.contains(trigger),
                      tint: p.indigo,
                      tintForeground: p.indigoFg,
                      compact: true,
                      onTap: () => state.toggleSleepTrigger(trigger),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Divider(color: p.divider, height: 1),
              const SizedBox(height: 18),
              SectionTitle(
                title: 'Status bangun',
                subtitle: 'Bagaimana perasaanmu saat membuka mata?',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in AppState.wakeStatusOptions)
                    SoftChip(
                      label: status,
                      selected: state.wakeStatus == status,
                      tint: p.mist,
                      tintForeground: p.mistFg,
                      compact: true,
                      onTap: () => state.setWakeStatus(status),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SoftCard(
          color: p.indigo,
          border: Border.all(color: p.indigoFg.withValues(alpha: 0.12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Insight 14 Hari',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    fmtHours(avg14),
                    style: TextStyle(
                      color: p.indigoFg,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              InsightSparkline(values: state.sleep14, palette: p),
              const SizedBox(height: 16),
              Text(
                insight,
                style: TextStyle(
                  color: p.text.withValues(alpha: 0.82),
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Catatan refleksi, bukan diagnosa medis.',
                style: TextStyle(
                  color: p.indigoFg,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
