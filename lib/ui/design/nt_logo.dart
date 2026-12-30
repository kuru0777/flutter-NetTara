import 'package:material_ui/material_ui.dart';

import 'nt_colors.dart';

/// NetTara işareti: adres panelinin karelerinden kurulu N.
///
/// 4×4 port karesi; yanan kareler N harfini çizer. Uygulama simgesi
/// (`tool/brand/icon.svg`) aynı ızgaradır.
class NtLogo extends StatelessWidget {
  const NtLogo({super.key, this.size = 30, this.onSurface = false});

  final double size;

  /// Sarı alanda değil, beyaz yüzeyde duruyor.
  final bool onSurface;

  @override
  Widget build(BuildContext context) {
    final c = NtColors.of(context);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _LogoPainter(
            lit: c.fieldHeadline,
            unlit: onSurface ? c.line : c.cellSilent,
          ),
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter({required this.lit, required this.unlit});

  final Color lit;
  final Color unlit;

  @override
  void paint(Canvas canvas, Size size) {
    final gap = size.width * 0.07;
    final cell = (size.width - gap * 3) / 4;
    final radius = Radius.circular(cell * 0.2);
    for (var row = 0; row < 4; row++) {
      for (var col = 0; col < 4; col++) {
        final isLit = col == 0 || col == 3 || row == col;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(col * (cell + gap), row * (cell + gap), cell, cell),
            radius,
          ),
          Paint()..color = isLit ? lit : unlit,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.lit != lit || old.unlit != unlit;
}
