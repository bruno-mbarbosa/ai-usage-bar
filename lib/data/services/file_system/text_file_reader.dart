abstract interface class TextFileReader {
  Future<String?> readIfExists(String path);
}
