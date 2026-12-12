import 'package:flutter_test/flutter_test.dart';
import 'package:hyera_app/core/widgets/hyera_icons.dart';

/// Padanan `find.byIcon` untuk [HyeraIcon].
Finder findHyeraIcon(HyeraIconData icon) => find.byWidgetPredicate(
  (w) => w is HyeraIcon && w.icon == icon,
  description: 'HyeraIcon ${icon.name}',
);
