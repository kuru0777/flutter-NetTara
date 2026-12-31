import 'package:material_ui/material_ui.dart';

import 'nt_colors.dart';

/// NetTara işareti: dört cihazı bağlayan N.
///
/// Uygulama simgesi (`brand/icon.svg`) aynı çizimdir; noktaların yerleri
/// `brand/make_icons.py` içinde de yazılıdır.
class NtLogo extends StatelessWidget {
  const NtLogo({super.key, this.size = 30, this.background});

  final double size;

  /// Üstünde durduğu renk; verilmezse haritanın zemini.
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    final gap = background ?? c.field;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _LogoPainter(
            line: gap.computeLuminance() > 0.4 ? NtColors.night : c.onField,
            gap: gap,
          ),
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter({required this.line, required this.gap});

  final Color line;

  /// Noktayla çizgi arasındaki boşluğun rengi; zemine eşittir.
  final Color gap;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final points = [
      Offset(s * 0.17, s * 0.83),
      Offset(s * 0.17, s * 0.17),
      Offset(s * 0.83, s * 0.83),
      Offset(s * 0.83, s * 0.17),
    ];
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.12
        ..strokeJoin = StrokeJoin.round,
    );
    final colors = [const Color(0xFF63C7FF), line, line, NtColors.coral];
    for (final (i, point) in points.indexed) {
      canvas
        ..drawCircle(point, s * 0.2, Paint()..color = gap)
        ..drawCircle(point, s * 0.16, Paint()..color = colors[i]);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.line != line || old.gap != gap;
}
