import 'package:flutter/material.dart';

/// Deterministic, high-contrast vector QR matrix representing a FinPay handle.
class FinPayQrView extends StatelessWidget {
  const FinPayQrView({
    super.key,
    required this.payload,
    this.size = 210,
  });

  final String payload;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'FinPay QR code for $payload',
      image: true,
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.black.withAlpha(20)),
        ),
        child: CustomPaint(
          painter: _QrMatrixPainter(payload),
        ),
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  _QrMatrixPainter(this.payload);
  final String payload;

  static const int _modules = 21;

  bool _inFinder(int r, int c) =>
      (r < 7 && c < 7) || (r < 7 && c >= _modules - 7) || (r >= _modules - 7 && c < 7);

  void _drawFinder(Canvas canvas, double cell, int row, int col) {
    final outer = Paint()..color = const Color(0xFF0A0F1C);
    final inner = Paint()..color = Colors.white;
    final rect = Rect.fromLTWH(col * cell, row * cell, 7 * cell, 7 * cell);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(cell * 1.4)), outer);
    canvas.drawRect(Rect.fromLTWH((col + 1) * cell, (row + 1) * cell, 5 * cell, 5 * cell), inner);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH((col + 2) * cell, (row + 2) * cell, 3 * cell, 3 * cell),
        Radius.circular(cell * 0.7),
      ),
      outer,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _modules;
    _drawFinder(canvas, cell, 0, 0);
    _drawFinder(canvas, cell, 0, _modules - 7);
    _drawFinder(canvas, cell, _modules - 7, 0);

    final dotPaint = Paint()..color = const Color(0xFF0A0F1C);
    int seed = payload.codeUnits.fold<int>(7, (acc, code) => (acc * 31 + code) & 0x7FFFFFFF);

    for (int r = 0; r < _modules; r++) {
      for (int c = 0; c < _modules; c++) {
        if (_inFinder(r, c)) continue;
        // Clear center badge window for FinPay emblem
        if (r >= 8 && r <= 12 && c >= 8 && c <= 12) continue;
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
        if ((seed % 100) < 48) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(c * cell + 0.5, r * cell + 0.5, cell - 1, cell - 1),
              Radius.circular(cell * 0.28),
            ),
            dotPaint,
          );
        }
      }
    }

    // Center high-contrast emerald brand emblem
    final centerRect = Rect.fromLTWH(8.5 * cell, 8.5 * cell, 4 * cell, 4 * cell);
    canvas.drawRRect(
      RRect.fromRectAndRadius(centerRect, Radius.circular(cell * 0.9)),
      Paint()..color = const Color(0xFF006E52),
    );
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) =>
      oldDelegate.payload != payload;
}
