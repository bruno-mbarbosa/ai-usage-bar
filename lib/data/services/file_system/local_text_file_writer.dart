import 'dart:io';

import 'package:ai_usage_bar/data/services/file_system/text_file_writer.dart';

class LocalTextFileWriter implements TextFileWriter {
  const LocalTextFileWriter();

  static const _temporarySuffix = '.tmp';

  @override
  Future<void> write(String path, String content) async {
    final target = File(path);
    await target.parent.create(recursive: true);
    final temporary = File('$path$_temporarySuffix');
    await temporary.writeAsString(content, flush: true);
    await temporary.rename(target.path);
  }
}
