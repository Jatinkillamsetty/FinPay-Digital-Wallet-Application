import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Accessible numeric keypad with generous touch targets and haptic feedback.
class FinPayNumericKeypad extends StatelessWidget {
  const FinPayNumericKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.largeTargets = false,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool largeTargets;

  static const List<String> _keys = <String>[
    '1', '2', '3',
    '4', '5', '6',
    '7', '8', '9',
    '.', '0', 'BACK',
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final keyHeight = largeTargets ? 64.0 : 54.0;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _keys.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: keyHeight,
      ),
      itemBuilder: (BuildContext context, int index) {
        final key = _keys[index];
        final isBackspace = key == 'BACK';
        return Semantics(
          button: true,
          excludeSemantics: true,
          label: isBackspace ? 'Delete last digit' : (key == '.' ? 'Decimal point' : 'Digit $key'),
          child: Material(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                HapticFeedback.selectionClick();
                if (isBackspace) {
                  onBackspace();
                } else {
                  onDigit(key);
                }
              },
              child: Center(
                child: isBackspace
                    ? Icon(Icons.backspace_outlined, color: scheme.onSurface, size: 22)
                    : Text(
                        key,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
