// AOS26: the growth graph on the student page (ticket #10): accuracy (left
// scale, 0 to 100%) and time taken (right scale, minutes) over the student's
// tests, oldest on the left. Drawn with the theme's colour roles only.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student_page.dart';
import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';

class GrowthGraph extends StatelessWidget {
  const GrowthGraph({super.key, required this.results});

  final List<StudentResult> results;

  static const _shortMonths = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  String _shortDate(DateTime moment) {
    final ist = toIst(moment);
    return '${ist.day} ${_shortMonths[ist.month - 1]}';
  }

  String _timeLabel(int seconds) {
    if (seconds <= 0) return '0m';
    final mins = seconds / 60;
    return mins == mins.roundToDouble() ? '${mins.toStringAsFixed(0)}m' : '${mins.toStringAsFixed(1)}m';
  }

  @override
  Widget build(BuildContext context) {
    final maxSeconds = results.isEmpty
        ? 60
        : math.max(60, results.map((r) => r.timeTakenSeconds ?? 0).fold(0, math.max));

    return Column(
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
                  Text('100%', style: AppText.secondary.copyWith(fontSize: 11)),
                  Text('50%', style: AppText.secondary.copyWith(fontSize: 11)),
                  Text('0%', style: AppText.secondary.copyWith(fontSize: 11)),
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
                  Text(_timeLabel(maxSeconds), style: AppText.secondary.copyWith(fontSize: 11)),
                  Text(_timeLabel((maxSeconds / 2).round()), style: AppText.secondary.copyWith(fontSize: 11)),
                  Text('0m', style: AppText.secondary.copyWith(fontSize: 11)),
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
            _Legend(color: AppColors.bgBrand, label: 'Accuracy (%)'),
            _Legend(color: AppColors.bgAccent, label: 'Time taken (min)'),
          ],
        ),
      ],
    );
  }
}

class _DateAxis extends StatelessWidget {
  const _DateAxis({required this.results, required this.formatDate});

  final List<StudentResult> results;
  final String Function(DateTime) formatDate;

  @override
  Widget build(BuildContext context) {
    final style = AppText.secondary.copyWith(fontSize: 11);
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
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: AppSizes.space3, height: AppSizes.space1, color: color),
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

    void line(List<double?> values, Color color) {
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
        canvas.drawCircle(point, 3, dot);
      }
      canvas.drawPath(path, paint);
    }

    line([for (final r in results) r.accuracyPercent == null ? null : r.accuracyPercent! / 100], AppColors.bgBrand);
    line([for (final r in results) r.timeTakenSeconds == null ? null : r.timeTakenSeconds! / maxSeconds], AppColors.bgAccent);
  }

  @override
  bool shouldRepaint(_GrowthPainter old) => old.results != results;
}
