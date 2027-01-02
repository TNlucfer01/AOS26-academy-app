// AOS26: the growth graph on the student page (ticket #10): accuracy (left
// scale, 0 to 100%) and time taken (right scale, minutes) over the student's
// tests, oldest on the left. Drawn with the theme's colour roles only. Time is
// dashed with square points, so the lines don't differ by colour alone, and a
// screen reader hears [growthSummary] in place of the drawing.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student_page.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';

String _timeLabel(int seconds) => seconds <= 0 ? '0 min' : '${formatNumber(seconds / 60)} min';

/// The graph in words: "2 tests, 10 Nov to 10 Dec. Correct answers from 80% to
/// 90%. Time taken from 9 min to 10 min."
String growthSummary(List<StudentResult> results) {
  if (results.isEmpty) return 'No tests yet.';
  String line(String what, List<String> values) {
    if (values.isEmpty) return '';
    if (values.length == 1) return ' $what ${values.single}.';
    return ' $what from ${values.first} to ${values.last}.';
  }

  final first = formatDayMonth(results.first.takenAt);
  final dates = results.length == 1 ? first : '$first to ${formatDayMonth(results.last.takenAt)}';
  final correct = line('Correct answers', [for (final r in results) if (r.accuracyPercent case final p?) formatPercent(p)]);
  final time = line('Time taken', [for (final r in results) if (r.timeTakenSeconds case final s?) _timeLabel(s)]);
  return '${plural(results.length, 'test')}, $dates.$correct$time';
}

class GrowthGraph extends StatelessWidget {
  const GrowthGraph({super.key, required this.results});

  final List<StudentResult> results;

  static const _shortMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  String _shortDate(DateTime moment) {
    final ist = toIst(moment);
    return '${ist.day} ${_shortMonths[ist.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final maxSeconds = results.isEmpty
        ? 60
        : math.max(60, results.map((r) => r.timeTakenSeconds ?? 0).fold(0, math.max));

    return Semantics(
      container: true,
      label: growthSummary(results),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 160,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('100%', style: AppText.axis),
                      Text('50%', style: AppText.axis),
                      Text('0%', style: AppText.axis),
                    ],
                  ),
                  const SizedBox(width: AppSizes.space2),
                  Expanded(
                    child: CustomPaint(
                      key: const Key('growth-graph'),
                      painter: _GrowthPainter(results, maxSeconds: maxSeconds),
                    ),
                  ),
                  const SizedBox(width: AppSizes.space2),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_timeLabel(maxSeconds), style: AppText.axis),
                      Text(_timeLabel((maxSeconds / 2).round()), style: AppText.axis),
                      Text('0 min', style: AppText.axis),
                    ],
                  ),
                ],
              ),
            ),
            if (results.isNotEmpty) ...[
              const SizedBox(height: AppSizes.space1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36),
                child: _DateAxis(
                  results: results,
                  formatDate: _shortDate,
                ),
              ),
            ],
            const SizedBox(height: AppSizes.space2),
            const Wrap(
              spacing: AppSizes.space4,
              children: [
                _Legend(color: _correctColor, label: 'Correct answers (%)'),
                _Legend(color: _timeColor, label: 'Time taken (min)', dashed: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

const _correctColor = AppColors.bgBrand;

/// The dark amber: the accent itself is too pale for a thin line on white.
const _timeColor = AppColors.textAccent;

class _DateAxis extends StatelessWidget {
  const _DateAxis({required this.results, required this.formatDate});

  final List<StudentResult> results;
  final String Function(DateTime) formatDate;

  @override
  Widget build(BuildContext context) {
    final style = AppText.axis;
    if (results.length == 1) {
      return Center(child: Text(formatDate(results.first.takenAt), style: style));
    }
    if (results.length == 2) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(formatDate(results.first.takenAt), style: style),
          Text(formatDate(results.last.takenAt), style: style),
        ],
      );
    }
    final mid = results[results.length ~/ 2];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(formatDate(results.first.takenAt), style: style),
        Text(formatDate(mid.takenAt), style: style),
        Text(formatDate(results.last.takenAt), style: style),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.dashed = false});

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    Widget dash(double width) => Container(width: width, height: 3, color: color);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dashed) ...[dash(6), const SizedBox(width: AppSizes.space1), dash(6)] else dash(AppSizes.space4),
        const SizedBox(width: AppSizes.space1),
        Text(label, style: AppText.secondary),
      ],
    );
  }
}

class _GrowthPainter extends CustomPainter {
  _GrowthPainter(this.results, {required this.maxSeconds});

  final List<StudentResult> results;
  final int maxSeconds;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AppColors.borderSubtle
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (results.isEmpty) return;

    double x(int i) => results.length == 1 ? size.width / 2 : size.width * i / (results.length - 1);

    void line(List<double?> values, Color color, {bool dashed = false}) {
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      final dot = Paint()..color = color;
      final path = Path();
      var started = false;
      for (var i = 0; i < values.length; i++) {
        final v = values[i];
        if (v == null) continue;
        final point = Offset(x(i), size.height * (1 - v.clamp(0, 1)));
        if (started) {
          path.lineTo(point.dx, point.dy);
        } else {
          path.moveTo(point.dx, point.dy);
          started = true;
        }
        if (dashed) {
          canvas.drawRect(Rect.fromCircle(center: point, radius: 3), dot);
        } else {
          canvas.drawCircle(point, 3, dot);
        }
      }
      if (!dashed) return canvas.drawPath(path, paint);
      for (final metric in path.computeMetrics()) {
        for (var at = 0.0; at < metric.length; at += 10) {
          canvas.drawPath(metric.extractPath(at, at + 6), paint);
        }
      }
    }

    line([for (final r in results) r.accuracyPercent == null ? null : r.accuracyPercent! / 100], _correctColor);
    line([for (final r in results) r.timeTakenSeconds == null ? null : r.timeTakenSeconds! / maxSeconds], _timeColor, dashed: true);
  }

  @override
  bool shouldRepaint(_GrowthPainter old) => old.results != results;
}
