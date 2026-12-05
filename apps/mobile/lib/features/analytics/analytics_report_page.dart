import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../design/widgets.dart';
import '../../state/app_controller.dart';

/// FR-1003/FR-1004: the full operations report behind the Analytics tab.
///
/// Everything here is server-computed and role-filtered: a STUDENT receives no
/// MTTR, no hotspots and no department performance, so this screen degrades to
/// their own intake summary rather than leaking how the campus responds.
class AnalyticsReportPage extends StatelessWidget {
  const AnalyticsReportPage({required this.controller, super.key});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final analytics = controller.analytics;
        return FixScreen(
          title: 'Operations report',
          onBack: () => Navigator.of(context).maybePop(),
          bannerMessage: controller.bannerError,
          onBannerAction: controller.refreshAnalytics,
          child: analytics == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: controller.refreshAnalytics,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    children: <Widget>[
                      _Headline(analytics: analytics),
                      const SizedBox(height: 20),
                      _SectionTitle('Complaints by status'),
                      const SizedBox(height: 10),
                      _StatusChart(rows: analytics.byStatus),
                      if (analytics.mttrHours != null) ...<Widget>[
                        const SizedBox(height: 24),
                        _SectionTitle('Mean time to resolve'),
                        const SizedBox(height: 10),
                        _MttrCard(hours: analytics.mttrHours!),
                      ],
                      if (analytics.hotspots.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 24),
                        _SectionTitle('Hotspots (last 90 days)'),
                        const SizedBox(height: 10),
                        _HotspotList(rows: analytics.hotspots),
                      ],
                      if (analytics.departmentPerformance.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 24),
                        _SectionTitle('Department performance'),
                        const SizedBox(height: 10),
                        _DepartmentList(rows: analytics.departmentPerformance),
                      ],
                      if (analytics.createdPerDay.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 24),
                        _SectionTitle('Intake trend (last 30 days)'),
                        const SizedBox(height: 12),
                        _DailyTrend(days: analytics.createdPerDay),
                      ],
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: Theme.of(context).textTheme.titleMedium);
}

class _Headline extends StatelessWidget {
  const _Headline({required this.analytics});
  final AnalyticsSummary analytics;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final verifiedShare = analytics.totalComplaints == 0
        ? 0
        : (analytics.verifiedCount * 100 / analytics.totalComplaints).round();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('${analytics.totalComplaints} complaints on record', style: text.titleMedium),
          const SizedBox(height: 6),
          Text(
            '$verifiedShare% verified end to end'
            '${analytics.overdueCount > 0 ? ' · ${analytics.overdueCount} past SLA' : ''}',
            style: text.bodyMedium?.copyWith(color: colors.onPrimaryContainer),
          ),
        ],
      ),
    );
  }
}

/// A compact horizontal bar chart; no chart package, so it renders the same
/// on the phone and in the browser.
class _StatusChart extends StatelessWidget {
  const _StatusChart({required this.rows});
  final List<StatusCount> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return const _Empty('No complaints yet.');
    }
    final maxCount = rows.map((row) => row.count).reduce(math.max);
    return Column(
      children: <Widget>[
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _BarRow(
              label: ComplaintStatus.fromApi(row.status).label,
              value: row.count,
              max: maxCount,
              tone: _toneFor(ComplaintStatus.fromApi(row.status), context),
            ),
          ),
      ],
    );
  }

  Color _toneFor(ComplaintStatus status, BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return switch (status) {
      ComplaintStatus.verified => const Color(0xFF2E7D32),
      ComplaintStatus.resolved => const Color(0xFF00897B),
      ComplaintStatus.inProgress => const Color(0xFFF9A825),
      ComplaintStatus.rejected => colors.outline,
      ComplaintStatus.reopened => colors.error,
      _ => colors.primary,
    };
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow({required this.label, required this.value, required this.max, required this.tone});

  final String label;
  final int value;
  final int max;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final fraction = max == 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Row(
      children: <Widget>[
        SizedBox(
          width: 96,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: Container(
              height: 12,
              color: colors.surfaceContainerHighest,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: fraction == 0 ? 0.02 : fraction,
                child: Container(height: 12, color: tone),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _MttrCard extends StatelessWidget {
  const _MttrCard({required this.hours});
  final double hours;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final days = hours / 24;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.timer_outlined, color: colors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('${hours.toStringAsFixed(1)} hours', style: text.headlineSmall),
                const SizedBox(height: 2),
                Text(
                  days >= 1
                      ? 'about ${days.toStringAsFixed(1)} days from report to resolution'
                      : 'from report to resolution, last 90 days',
                  style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HotspotList extends StatelessWidget {
  const _HotspotList({required this.rows});
  final List<HotspotCount> rows;

  @override
  Widget build(BuildContext context) {
    final maxCount = rows.map((row) => row.count).reduce(math.max);
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: <Widget>[
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: <Widget>[
                  Icon(Icons.place_outlined, size: 18, color: colors.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(row.locationName, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: 8),
                  _BarRow(label: '', value: row.count, max: maxCount, tone: colors.primary),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DepartmentList extends StatelessWidget {
  const _DepartmentList({required this.rows});
  final List<DepartmentPerformance> rows;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      children: <Widget>[
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(child: Text(row.departmentName, style: text.titleSmall)),
                      Text(row.departmentCode, style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${row.openCount} open · ${row.resolvedCount} resolved'
                    '${row.averageResolutionHours == null ? '' : ' · ${row.averageResolutionHours!.toStringAsFixed(1)} h average'}',
                    style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A trend line drawn directly, so the report has no chart dependency.
class _DailyTrend extends StatelessWidget {
  const _DailyTrend({required this.days});
  final List<DailyCreatedCount> days;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final counts = days.map((day) => day.count).toList();
    final total = counts.fold<int>(0, (sum, value) => sum + value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: 120,
          width: double.infinity,
          child: CustomPaint(
            painter: _TrendPainter(
              points: counts,
              line: colors.primary,
              fill: colors.primary.withValues(alpha: 0.14),
              grid: colors.outlineVariant,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '$total reports across ${days.length} days · newest right',
          style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({required this.points, required this.line, required this.fill, required this.grid});

  final List<int> points;
  final Color line;
  final Color fill;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final maxValue = points.reduce(math.max);
    final usable = maxValue == 0 ? 1 : maxValue;
    final stepX = points.length == 1 ? 0.0 : size.width / (points.length - 1);
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final x = stepX * i;
      final y = size.height - (points[i] / usable) * (size.height * 0.88) - 4;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = fill);

    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.line != line;
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
