import 'package:flutter/widgets.dart';
import 'package:sxxw_elements_glass/sxxw_elements_glass.dart';
import 'elements_catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SxxwLiquidGlassTabBar.initialize();
  runApp(const ElementsCatalog());
}
