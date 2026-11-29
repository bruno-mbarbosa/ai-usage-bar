import 'dart:io';

import 'package:ai_usage_bar/data/services/file_system/local_text_file_writer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('local_writer_test');
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  group('LocalTextFileWriter', () {
    test('should create missing parent directories', () async {
      // Arrange
      final path = p.join(tempDir.path, 'a', 'b', 'file.json');

      // Act
      await const LocalTextFileWriter().write(path, '{"fake": true}');

      // Assert
      expect(await File(path).readAsString(), '{"fake": true}');
    });

    test(
      'should replace an existing file without leaving a temporary file',
      () async {
        // Arrange
        final path = p.join(tempDir.path, 'file.json');
        await File(path).writeAsString('old');

        // Act
        await const LocalTextFileWriter().write(path, 'new');

        // Assert
        expect(await File(path).readAsString(), 'new');
        expect(tempDir.listSync().map((entity) => p.basename(entity.path)), [
          'file.json',
        ]);
      },
    );
  });
}
