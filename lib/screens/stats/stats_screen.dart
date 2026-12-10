import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../models/rehearsal.dart';
import '../../services/analysis_service.dart';
import '../../services/rehearsal_repository.dart';
import '../../widgets/empty_state.dart';

/// Gelişim grafikleri: son provalardaki puan, konuşma hızı ve dakikadaki dolgu sayısı.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  /// Grafiklerde gösterilecek en fazla prova sayısı.
  static const _maxPoints = 10;

  late final Stream<List<Rehearsal>> _stream = RehearsalRepository.instance.watch();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İstatistik')),
      body: StreamBuilder<List<Rehearsal>>(
        stream: _stream,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final all = snap.data!;
          if (all.isEmpty) {
            return const EmptyState(
              icon: Icons.insights,
              title: 'Grafikler için veri yok',
              message: 'Birkaç prova yaptıktan sonra gelişimini burada göreceksin.',
            );
          }
          // Liste yeniden eskiye geliyor; grafik için eskiden yeniye çevir.
          final recent = all.take(_maxPoints).toList().reversed.toList();
          return _StatsBody(all: all, recent: recent);
        },
      ),
    );
  }
}

class _StatsBody extends StatelessWidget {
  final List<Rehearsal> all;
  final List<Rehearsal> recent;
  const _StatsBody({required this.all, required this.recent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scores = all.map((r) => r.feedback.score).toList();
    final avg = scores.reduce((a, b) => a + b) / scores.length;
    final best = scores.reduce((a, b) => a > b ? a : b);
    final totalMin = all.fold<int>(0, (s, r) => s + r.durationSec) / 60;

    // Tüm provalarda en çok kullanılan dolgu kelimeleri.
    final fillerTotals = <String, int>{};
    for (final r in all) {
      r.fillerCounts.forEach((k, v) => fillerTotals[k] = (fillerTotals[k] ?? 0) + v);
    }
    final topFillers = fillerTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    // İlk ve son prova arasındaki puan farkı.
    final trend = recent.length >= 2
        ? recent.last.feedback.score - recent.first.feedback.score
        : null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _Tile(label: 'Prova', value: '${all.length}'),
            _Tile(label: 'Ortalama', value: avg.toStringAsFixed(0)),
            _Tile(label: 'En iyi', value: '$best'),
            _Tile(label: 'Dakika', value: totalMin.toStringAsFixed(0)),
          ],
        ),
        if (trend != null) ...[
          const SizedBox(height: 8),
          Card(
            color: trend >= 0 ? Colors.green.withValues(alpha: 0.12) : theme.colorScheme.errorContainer,
            child: ListTile(
              leading: Icon(trend >= 0 ? Icons.trending_up : Icons.trending_down),
              title: Text(trend >= 0
                  ? 'Son ${recent.length} provada puanın $trend puan arttı'
                  : 'Son ${recent.length} provada puanın ${-trend} puan düştü'),
            ),
          ),
        ],
        if (recent.length < 2)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Grafiklerin çizilmesi için en az 2 prova gerekiyor.',
                textAlign: TextAlign.center),
          )
        else ...[
          _ChartCard(
            title: 'Puan',
            values: recent.map((r) => r.feedback.score.toDouble()).toList(),
            minY: 0,
            maxY: 100,
            color: theme.colorScheme.primary,
          ),
          _ChartCard(
            title: 'Konuşma hızı (kelime/dk)',
            subtitle:
                'Yeşil alan rahat dinlenen aralık (${AnalysisService.idealMinWpm}-${AnalysisService.idealMaxWpm})',
            values: recent.map((r) => r.wpm).toList(),
            color: Colors.blue,
            band: (AnalysisService.idealMinWpm.toDouble(), AnalysisService.idealMaxWpm.toDouble()),
          ),
          _ChartCard(
            title: 'Dakikadaki dolgu kelimesi',
            subtitle: 'Düşük olması daha iyi',
            values: recent.map((r) => r.fillersPerMinute).toList(),
            minY: 0,
            color: Colors.deepOrange,
          ),
        ],
        if (topFillers.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('En çok kullandığın dolgu kelimeleri', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in topFillers.take(6))
                Chip(label: Text('${e.key}  ×${e.value}'), side: BorderSide.none),
            ],
          ),
        ],
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final String label;
  final String value;
  const _Tile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              Text(label, style: theme.textTheme.labelMedium),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tek çizgili grafik kartı. X ekseni prova sırası (1, 2, 3...).
class _ChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<double> values;
  final double? minY;
  final double? maxY;
  final Color color;

  /// İsteğe bağlı ideal aralık (alt, üst); grafikte yeşil bant olarak çizilir.
  final (double, double)? band;

  const _ChartCard({
    required this.title,
    this.subtitle,
    required this.values,
    required this.color,
    this.minY,
    this.maxY,
    this.band,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spots = [for (var i = 0; i < values.length; i++) FlSpot(i + 1, values[i])];

    // Y ekseni sınırları: verilmediyse verilere ve ideal banda göre ayarla.
    var lo = minY ?? values.reduce((a, b) => a < b ? a : b);
    var hi = maxY ?? values.reduce((a, b) => a > b ? a : b);
    if (band != null) {
      lo = minY ?? (lo < band!.$1 ? lo : band!.$1);
      hi = maxY ?? (hi > band!.$2 ? hi : band!.$2);
    }
    if (minY == null) lo = (lo * 0.85).floorToDouble();
    if (maxY == null) hi = (hi * 1.15).ceilToDouble();
    if (hi <= lo) hi = lo + 1;

    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(left: 8, top: 2),
                child: Text(subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
              ),
            const SizedBox(height: 16),
            SizedBox(
              height: 180,
              child: LineChart(
                LineChartData(
                  minX: 1,
                  maxX: values.length.toDouble(),
                  minY: lo,
                  maxY: hi,
                  rangeAnnotations: RangeAnnotations(
                    horizontalRangeAnnotations: [
                      if (band != null)
                        HorizontalRangeAnnotation(
                          y1: band!.$1,
                          y2: band!.$2,
                          color: Colors.green.withValues(alpha: 0.12),
                        ),
                    ],
                  ),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: theme.colorScheme.outlineVariant, strokeWidth: 0.5),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        getTitlesWidget: (v, meta) {
                          // En üst/alt değer aralığa denk gelmiyorsa yazma; yoksa
                          // komşu etiketle üst üste biner (ör. 150 ve 159).
                          final onGrid = (v % meta.appliedInterval).abs() < 0.001;
                          if ((v == meta.max || v == meta.min) && !onGrid) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(v.toStringAsFixed(0), style: theme.textTheme.bodySmall),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        reservedSize: 24,
                        getTitlesWidget: (v, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text('${v.toInt()}', style: theme.textTheme.bodySmall),
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: color,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.12)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
