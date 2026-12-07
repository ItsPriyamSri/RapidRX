import 'package:material_ui/material_ui.dart';

/// Tangerine + amber: vibrant, lively and friendly. This file is the one
/// place to swap colours; [AppTheme] turns it into the light and dark
/// [ColorScheme]s and the [BrandColors] extension, and screens only ever read
/// those (`context.colors`, `context.brand`).
abstract final class AppColors {
  // The reference palette.
  static const tangerine = Color(0xFFF4511E); // primary
  static const amber = Color(0xFFFFB300); // secondary
  static const orange = Color(0xFFFB8C00); // tertiary
  static const container = Color(0xFFFFE0B2);
  static const surface = Color(0xFFFFF4E6);
  static const background = Color(0xFFFFF8F1);
  static const brown = Color(0xFF6B2E00); // on surface, secondary text

  // Derived.
  /// Body text: warm near-black, so long reading stays easy.
  static const ink = Color(0xFF2B1708);

  /// Dark text on amber and orange, which cannot carry white.
  static const onAmber = Color(0xFF3D2000);

  /// Soft tangerine for highlight cards, tiles and quiet buttons.
  static const peach = Color(0xFFFFDCC8);

  static const outline = Color(0xFF9C7A66);
  static const hairline = Color(0xFFEBD3C0);

  /// Taken: a warm green, the one non-orange status hue.
  static const green = Color(0xFF2E7D32);
  static const greenSoft = Color(0xFFDCEFD5);

  /// Due: orange text that passes 4.5:1 on the background.
  static const dueText = Color(0xFF8A4B00);

  static const red = Color(0xFFBA1A1A);
  static const redSoft = Color(0xFFFFDAD6);
}
