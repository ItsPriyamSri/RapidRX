import 'package:material_ui/material_ui.dart';

import '../feedback/haptics.dart';
import '../theme/app_theme.dart';

/// A connected button group (M3 Expressive) at the 64 dp floor: one exclusive
/// choice from a few short labels (Me / Someone else, Doctor / Pharmacist /
/// Me). Equal widths, so a long word scales down instead of being clipped;
/// the selected choice changes colour, never shape.
class ChoiceGroup<T> extends StatelessWidget {
  const ChoiceGroup({
    super.key,
    required this.options,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.height = AppTheme.tapTarget,
  });

  final List<T> options;
  final String Function(T) label;
  final T? selected;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final still = MediaQuery.disableAnimationsOf(context);
    final outer = Radius.circular(height / 2);
    const inner = Radius.circular(10);

    return Row(
      children: [
        for (final (i, o) in options.indexed) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: Builder(
              builder: (context) {
                final on = o == selected;
                final first = i == 0, last = i == options.length - 1;
                // Selected or not, a segment keeps its place in the group:
                // round on the outside, squarer where it meets a neighbour.
                final radius = BorderRadius.horizontal(
                  left: first ? outer : inner,
                  right: last ? outer : inner,
                );
                return Semantics(
                  button: true,
                  selected: on,
                  inMutuallyExclusiveGroup: true,
                  child: AnimatedContainer(
                    duration: still
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    height: height,
                    decoration: BoxDecoration(
                      color: on ? scheme.primary : scheme.secondaryContainer,
                      borderRadius: radius,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        borderRadius: radius,
                        onTap: on
                            ? null
                            : () {
                                Haptics.tap();
                                onChanged(o);
                              },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Center(
                            // Scale a long word down rather than clip it.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label(o),
                                maxLines: 1,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: on
                                      ? scheme.onPrimary
                                      : scheme.onSecondaryContainer,
                                  fontSize: height < 56 ? 18 : 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
