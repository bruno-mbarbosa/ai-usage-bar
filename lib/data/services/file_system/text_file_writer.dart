abstract interface class TextFileWriter {
  Future<void> write(String path, String content);
}
