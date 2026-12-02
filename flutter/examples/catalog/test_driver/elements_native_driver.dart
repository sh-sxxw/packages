import 'dart:convert';
import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final artifacts = Directory(
    Platform.environment['SXXW_ELEMENTS_ARTIFACT_DIR'] ??
        'build/native-elements-evidence',
  );
  await artifacts.create(recursive: true);
  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      await File('${artifacts.path}/$name.png').writeAsBytes(bytes);
      return true;
    },
    responseDataCallback: (data) async {
      final report = Map<String, dynamic>.from(data ?? const {})
        ..remove('screenshots');
      await File(
        '${artifacts.path}/native-report.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(report));
    },
    writeResponseOnFailure: true,
  );
}
