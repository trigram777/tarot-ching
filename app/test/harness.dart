// What the screen tests share.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A landscape phone, 2400 × 1080 at 2.625 (914 × 411 dp), as the mockups use.
void useAPhone() {
  final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
  view.physicalSize = const Size(2400, 1080);
  view.devicePixelRatio = 2.625;
}

/// A landscape tablet, 2560 × 1600 at 2 (1280 × 800 dp).
void useATablet() {
  final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
  view.physicalSize = const Size(2560, 1600);
  view.devicePixelRatio = 2;
}
