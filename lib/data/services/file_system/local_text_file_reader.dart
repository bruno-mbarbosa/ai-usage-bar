import 'dart:io';

import 'package:ai_usage_bar/data/services/file_system/text_file_reader.dart';

class LocalTextFileReader implements TextFileReader {
  const LocalTextFileReader();

  @override
  Future<String?> readIfExists(String path) async {
    final file = File(path);
    if (!await file.exists()) return null;
    return file.readAsString();
  }
}
