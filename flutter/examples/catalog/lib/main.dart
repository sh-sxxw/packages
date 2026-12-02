import 'package:flutter/widgets.dart';
import 'package:sxxw_elements_glass/sxxw_elements_glass.dart';
import 'catalog.dart';
export 'catalog.dart' show ThemeCatalog;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SxxwLiquidGlassTabBar.initialize();
  runApp(const ThemeCatalog());
}
