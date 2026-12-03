import 'dart:io';

import 'package:flutter/services.dart';

bool _loaded = false;

/// Loads Inter (bundled) and, when it can be found in the Flutter SDK cache,
/// the Material Icons font, so screenshots show real text and icons instead of
/// the test engine's placeholder boxes. Safe to call repeatedly.
Future<void> loadTestFonts() async {
  if (_loaded) return;
  _loaded = true;
  final inter = FontLoader('Inter');
  for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    inter.addFont(rootBundle.load('assets/fonts/Inter-$f.ttf'));
  }
  await inter.load();

  final icons = _findMaterialIcons();
  if (icons != null) {
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

File? _findMaterialIcons() {
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    for (final rel in ['material_fonts/MaterialIcons-Regular.otf', 'artifacts/material_fonts/MaterialIcons-Regular.otf', 'bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']) {
      final f = File('${dir.path}/$rel');
      if (f.existsSync()) return f;
    }
    dir = dir.parent;
  }
  return null;
}
