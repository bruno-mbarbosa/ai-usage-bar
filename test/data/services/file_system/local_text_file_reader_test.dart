import 'dart:io';

import 'package:ai_usage_bar/data/services/file_system/local_text_file_reader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory directory;
  const reader = LocalTextFileReader();

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('local_text_file_');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  group('LocalTextFileReader.readIfExists', () {
    test('should return the file contents when the file exists', () async {
      // Arrange
      final path = p.join(directory.path, 'auth.json');
      await File(path).writeAsString('{"fake": true}');

      // Act
      final result = await reader.readIfExists(path);

      // Assert
      expect(result, '{"fake": true}');
    });

    test('should return null when the file does not exist', () async {
      // Arrange
      final path = p.join(directory.path, 'missing.json');

      // Act
      final result = await reader.readIfExists(path);

      // Assert
      expect(result, isNull);
    });
  });
}
