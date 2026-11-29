import 'dart:io';

import 'package:ai_usage_bar/data/services/file_system/text_file_reader.dart';

class FakeTextFileReader implements TextFileReader {
  FakeTextFileReader({this.files = const {}, this.unreadablePaths = const {}});

  final Map<String, String> files;
  final Set<String> unreadablePaths;
  final requestedPaths = <String>[];

  @override
  Future<String?> readIfExists(String path) async {
    requestedPaths.add(path);
    if (unreadablePaths.contains(path)) {
      throw FileSystemException('Permission denied', path);
    }
    return files[path];
  }
}
