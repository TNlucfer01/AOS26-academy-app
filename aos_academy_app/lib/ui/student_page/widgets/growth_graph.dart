// AOS26: the growth graph on the student page (ticket #10): accuracy (left
// scale, 0 to 100%) and time taken (right scale, minutes) over the student's
// tests, oldest on the left. Drawn with the theme's colour roles only.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student_page.dart';
import '../../core/themes/app_theme.dart';

class GrowthGraph extends StatelessWidget {
  const GrowthGraph({super.key, required this.results});

  final List<StudentResult> results;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 160,
          child: CustomPaint(key: const Key('growth-graph'), painter: _GrowthPainter(results)),
        ),
        const SizedBox(height: AppSizes.space2),
        const Wrap(
          spacing: AppSizes.space4,
          children: [
            _Legend(color: AppColors.bgBrand, label: 'Accuracy'),
            _Legend(color: AppColors.bgAccent, label: 'Time taken'),
          ],
        ),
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
  _GrowthPainter(this.results);

  final List<StudentResult> results;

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

    final maxSeconds = math.max(60, results.map((r) => r.timeTakenSeconds ?? 0).fold(0, math.max));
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
