import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

/// Progress as a shape: the M3E wavy bar, flat when the phone asks for less
/// motion. The wave animates for ever, so tests switch it off ([wavy]).
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.value, this.label});

  final double value;
  final String? label;

  /// Off in tests: a for-ever animation never lets `pumpAndSettle` settle.
  static bool wavy = true;

  @override
  Widget build(BuildContext context) {
    final still = !wavy || MediaQuery.disableAnimationsOf(context);
    final v = value.clamp(0.0, 1.0);
    return still
        ? M3EProgressIndicator.linear(value: v, semanticsLabel: label)
        : M3EProgressIndicator.linearWavy(value: v, semanticsLabel: label);
  }
}
