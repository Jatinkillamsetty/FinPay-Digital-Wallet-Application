import 'package:flutter/material.dart';
import '../../core/theme/finpay_colors.dart';
import '../../core/theme/finpay_typography.dart';
import '../../domain/models/virtual_card.dart';

/// Metal-finish virtual debit card with custom-painted EMV chip, NFC indicator,
/// and accessible freeze overlay.
class VirtualCardWidget extends StatelessWidget {
  const VirtualCardWidget({
    super.key,
    required this.card,
    required this.holderName,
    this.revealLast4Only = true,
    this.onTap,
  });

  final VirtualCard card;
  final String holderName;
  final bool revealLast4Only;
  final VoidCallback? onTap;

  LinearGradient _gradientForTheme(String theme) => switch (theme) {
        'emerald' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF064E3B), Color(0xFF06634B), Color(0xFF072B24)],
          ),
        'indigo' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF1E1B4B), Color(0xFF3730A3), Color(0xFF231E63)],
          ),
        'titanium' => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF334155), Color(0xFF475569), Color(0xFF1E293B)],
          ),
        _ => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF070B14)],
          ),
      };

  @override
  Widget build(BuildContext context) {
    final visibleDigits = revealLast4Only
        ? 'ending in ${card.last4}'
        : 'number 4532 8910 2241 ${card.last4}';
    final semantic = '${card.label} ${card.brand} card $visibleDigits. '
        '${card.isFrozen ? 'Frozen.' : 'Active.'} Expires ${card.formattedExpiry}.';

    return Semantics(
      label: semantic,
      button: onTap != null,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(
          aspectRatio: 1.586,
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: _gradientForTheme(card.theme),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: card.isFrozen
                    ? FinPayColors.warningDark.withAlpha(180)
                    : Colors.white.withAlpha(38),
                width: 1.2,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withAlpha(70),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Stack(
              children: <Widget>[
                // Subtle diagonal metallic sheen
                Positioned(
                  right: -40,
                  top: -50,
                  child: Container(
                    width: 180,
                    height: 180,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withAlpha(14),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              'FINPAY',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.2,
                              ),
                            ),
                            Text(
                              card.label,
                              style: TextStyle(
                                color: Colors.white.withAlpha(230),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: <Widget>[
                            if (card.isFrozen)
                              Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: FinPayColors.warningDark,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'FROZEN',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            const Icon(Icons.contactless_rounded, color: Colors.white70, size: 22),
                          ],
                        ),
                      ],
                    ),
                    // Custom EMV gold chip
                    const CustomPaint(
                      size: Size(42, 30),
                      painter: _EmvChipPainter(),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          revealLast4Only
                              ? card.maskedNumber
                              : '4532  8910  2241  ${card.last4}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2.0,
                            fontFeatures: FinPayTypography.tabularFigures,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'CARD HOLDER',
                                  style: TextStyle(
                                    color: Colors.white.withAlpha(220),
                                    fontSize: 10,
                                    letterSpacing: 1.0,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  holderName.toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: <Widget>[
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: <Widget>[
                                    Text(
                                      'EXPIRES',
                                      style: TextStyle(
                                        color: Colors.white.withAlpha(220),
                                        fontSize: 10,
                                        letterSpacing: 1.0,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      card.formattedExpiry,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: FinPayTypography.tabularFigures,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 18),
                                Text(
                                  card.brand,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _EmvChipPainter extends CustomPainter {
  const _EmvChipPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6));
    final fill = Paint()
      ..shader = const LinearGradient(
        colors: <Color>[Color(0xFFF6D365), Color(0xFFD4A33A)],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(rect, fill);

    final line = Paint()
      ..color = const Color(0xFF8B6914)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(size.width * 0.35, 0), Offset(size.width * 0.35, size.height), line);
    canvas.drawLine(Offset(size.width * 0.65, 0), Offset(size.width * 0.65, size.height), line);
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.5), line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
