import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

Widget photoThumb(String path, double size) => ClipRRect(
  borderRadius: BorderRadius.circular(12),
  child: Image.network(
    path,
    width: size,
    height: size,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => _blank(size),
  ),
);

Widget _blank(double size) => Builder(
  builder: (context) => Container(
    width: size,
    height: size,
    color: context.colors.outlineVariant,
    child: Icon(Icons.image_outlined, color: context.colors.onSurfaceVariant),
  ),
);
