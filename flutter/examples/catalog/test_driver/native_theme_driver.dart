import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final artifacts = Directory(
    Platform.environment['SXXW_THEME_ARTIFACT_DIR'] ??
        'build/native-theme-evidence',
  );
  await artifacts.create(recursive: true);
  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      final imagePath = '${artifacts.path}/$name.png';
      await File(imagePath).writeAsBytes(bytes);
      final ocrTool = Platform.environment['SXXW_THEME_OCR_TOOL'];
      if (name == 'native-system' && ocrTool != null) {
        final outputPath = '${artifacts.path}/native-system-ocr.json';
        final ocr = await Process.run(ocrTool, [imagePath, outputPath]);
        if (ocr.exitCode != 0) {
          throw StateError('Native screenshot OCR failed: ${ocr.stderr}');
        }
        final result =
            jsonDecode(await File(outputPath).readAsString())
                as Map<String, dynamic>;
        final recognized = (result['observations'] as List<dynamic>)
            .map((item) => (item as Map<String, dynamic>)['text'])
            .join()
            .replaceAll(RegExp(r'\s+'), '');
        if (!recognized.contains('中文主题保留123')) {
          throw StateError(
            'Native screenshot did not retain visible Chinese input',
          );
        }
      }
      return true;
    },
    responseDataCallback: (data) async {
      final report = Map<String, dynamic>.from(data ?? const {});
      report.remove('screenshots');
      await File(
        '${artifacts.path}/native-report.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(report));
    },
    writeResponseOnFailure: true,
  );
}
