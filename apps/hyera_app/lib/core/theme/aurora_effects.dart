import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../preferences/bool_preference.dart';

const reduceEffectsKey = 'hyera_reduce_effects';

/// Sakelar "Kurangi efek": permukaan solid, tanpa blur dan latar Aurora.
final reduceEffectsProvider = NotifierProvider<BoolPreferenceNotifier, bool>(
  () => BoolPreferenceNotifier(reduceEffectsKey),
);

/// Efek Aurora aktif: sakelar mati dan platform tidak meminta kontras tinggi.
bool auroraEffectsOf(BuildContext context, WidgetRef ref) =>
    !ref.watch(reduceEffectsProvider) && !MediaQuery.highContrastOf(context);
