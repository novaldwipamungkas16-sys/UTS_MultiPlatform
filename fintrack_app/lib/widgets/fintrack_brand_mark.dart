import 'package:flutter/material.dart';

import '../theme/fintrack_theme.dart';

/// Tanda buku kas FinTrack. Beri [semanticLabel] hanya jika tanpa judul teks.
class FinTrackBrandMark extends StatelessWidget {
  const FinTrackBrandMark({super.key, this.size = 40, this.semanticLabel});

  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final mark = CustomPaint(
      size: Size.square(size),
      painter: const _LedgerMarkPainter(),
    );
    return semanticLabel == null
        ? mark
        : Semantics(label: semanticLabel, image: true, child: mark);
  }
}

class _LedgerMarkPainter extends CustomPainter {
  const _LedgerMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide / 108;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(unit);
    canvas.translate(-54, -54);
    final paint = Paint()..color = FinTrackColors.ink;

    void rounded(
      double left,
      double top,
      double right,
      double bottom,
      double r,
    ) {
      canvas.drawRRect(RRect.fromLTRBXY(left, top, right, bottom, r, r), paint);
    }

    rounded(0, 0, 108, 108, 24);

    // Geometri sama dengan lapisan depan ikon peluncur, diperbesar untuk UI.
    canvas.translate(54, 54);
    canvas.scale(1.35);
    canvas.translate(-54, -54);
    paint.color = FinTrackColors.sage;
    rounded(31, 35, 71, 79, 6);
    paint.color = const Color(0xFFF3FAF5);
    rounded(36, 29, 77, 74, 6);
    paint.color = FinTrackColors.teal;
    rounded(45, 38, 68, 42, 2);
    rounded(45, 49, 56, 53, 2);
    rounded(45, 60, 56, 64, 2);
    rounded(61, 49, 68, 53, 2);
    paint.color = FinTrackColors.light.expense;
    rounded(61, 60, 68, 64, 2);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LedgerMarkPainter oldDelegate) => false;
}
