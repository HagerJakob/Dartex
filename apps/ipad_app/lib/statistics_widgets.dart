import 'package:darts_core/statistics.dart';
import 'package:darts_design_system/darts_design_system.dart';
import 'package:flutter/material.dart';

class StatisticsMetric extends StatelessWidget {
  const StatisticsMetric({
    super.key,
    required this.label,
    required this.value,
    this.detail,
  });
  final String label, value;
  final String? detail;

  @override
  Widget build(BuildContext context) => GlassCard(
    inset: 12,
    child: Semantics(
      label: '$label: $value${detail == null ? '' : ', $detail'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: context.arena.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          if (detail case final text?) ...[
            const SizedBox(height: 2),
            Text(
              text,
              style: TextStyle(
                color: context.arena.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class DartAverageChart extends StatelessWidget {
  const DartAverageChart({
    super.key,
    required this.positions,
    this.title = 'Average nach Dart',
  });
  final List<DartPositionStatistics> positions;
  final String title;

  @override
  Widget build(BuildContext context) {
    final maximum = positions.fold<double>(
      1,
      (value, position) => position.average > value ? position.average : value,
    );
    final labels = ['1. Dart', '2. Dart', '3. Dart'];
    return GlassCard(
      inset: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var index = 0; index < 3; index++)
                  Expanded(
                    child: Semantics(
                      label:
                          '${labels[index]} Average ${positions[index].average.toStringAsFixed(1)} bei ${positions[index].darts} Darts',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(positions[index].average.toStringAsFixed(1)),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 70,
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  height:
                                      (70 * positions[index].average / maximum)
                                          .clamp(2.0, 70.0),
                                  width: 42,
                                  decoration: BoxDecoration(
                                    color: context.arena.accent,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(labels[index]),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AverageTrendChart extends StatelessWidget {
  const AverageTrendChart({super.key, required this.values});
  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final shown = values.length > 12
        ? values.sublist(values.length - 12)
        : values;
    return GlassCard(
      inset: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Average-Verlauf · letzte ${shown.length} Matches'),
          const SizedBox(height: 12),
          SizedBox(
            height: 110,
            child: Semantics(
              label:
                  'Average-Verlauf: ${shown.map((value) => value.toStringAsFixed(1)).join(', ')}',
              child: CustomPaint(
                painter: _TrendPainter(shown, context.arena.accent),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FieldDistribution extends StatelessWidget {
  const FieldDistribution({
    super.key,
    required this.fieldCounts,
    required this.darts,
  });
  final List<int> fieldCounts;
  final int darts;

  @override
  Widget build(BuildContext context) => GlassCard(
    inset: 14,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Feldverteilung', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            for (final field in statisticFields)
              SizedBox(
                width: 76,
                child: Column(
                  children: [
                    Text(
                      field == 0
                          ? 'Miss'
                          : field == 25
                          ? 'Bull'
                          : '$field',
                    ),
                    Text(
                      '${fieldCounts[statisticFields.indexOf(field)]} · ${_percentage(fieldCounts[statisticFields.indexOf(field)], darts).toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: context.arena.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class RingDistribution extends StatelessWidget {
  const RingDistribution({
    super.key,
    required this.ringCounts,
    required this.darts,
  });
  final List<int> ringCounts;
  final int darts;
  static const labels = [
    'Miss',
    'Single',
    'Double',
    'Triple',
    'Bull',
    'Bullseye',
  ];

  @override
  Widget build(BuildContext context) => GlassCard(
    inset: 14,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Trefferverteilung',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            for (var index = 0; index < labels.length; index++)
              Text(
                '${labels[index]} ${_percentage(ringCounts[index], darts).toStringAsFixed(1)}%',
                style: TextStyle(color: context.arena.textSecondary),
              ),
          ],
        ),
      ],
    ),
  );
}

class MatchStatisticsPanel extends StatelessWidget {
  const MatchStatisticsPanel({super.key, required this.statistics});
  final MatchStatistics statistics;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Spielstatistik',
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w900),
      ),
      const SizedBox(height: 8),
      for (final player in statistics.players) ...[
        GlassCard(
          inset: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                player.name,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatisticsMetric(
                    label: '3-Dart-Average',
                    value: player.average3.toStringAsFixed(1),
                  ),
                  for (var position = 0; position < 3; position++)
                    StatisticsMetric(
                      label: '${position + 1}. Dart',
                      value: player.dartPositions[position].average
                          .toStringAsFixed(1),
                    ),
                  StatisticsMetric(
                    label: '100+ / 140+ / 180',
                    value:
                        '${player.visits100Plus} / ${player.visits140Plus} / ${player.visits180}',
                  ),
                  StatisticsMetric(
                    label: 'Höchste Aufnahme',
                    value: '${player.highestVisit}',
                  ),
                  StatisticsMetric(
                    label: 'Checkout',
                    value:
                        '${player.checkoutSuccesses} / ${player.checkoutOpportunities}',
                    detail: player.checkoutOpportunities == 0
                        ? 'Keine Checkout-Chance'
                        : '${player.checkoutRate.toStringAsFixed(1)}%',
                  ),
                  StatisticsMetric(
                    label: 'Höchstes Checkout',
                    value: player.checkoutOpportunities == 0
                        ? '—'
                        : '${player.highestCheckout}',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DartAverageChart(
                positions: player.dartPositions,
                title: 'Average je Dartposition',
              ),
              const SizedBox(height: 8),
              RingDistribution(
                ringCounts: player.ringCounts,
                darts: player.darts,
              ),
              const SizedBox(height: 8),
              FieldDistribution(
                fieldCounts: player.fieldCounts,
                darts: player.darts,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    ],
  );
}

double _percentage(int count, int total) =>
    total == 0 ? 0 : count * 100 / total;

class _TrendPainter extends CustomPainter {
  const _TrendPainter(this.values, this.color);
  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maximum = values.fold<double>(
      1,
      (value, point) => point > value ? point : value,
    );
    final path = Path();
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * index / (values.length - 1);
      final y = size.height - (size.height * values[index] / maximum);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * index / (values.length - 1);
      final y = size.height - (size.height * values[index] / maximum);
      canvas.drawCircle(Offset(x, y), 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
