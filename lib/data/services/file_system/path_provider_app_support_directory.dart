import 'package:ai_usage_bar/data/services/file_system/app_support_directory.dart';
import 'package:path_provider/path_provider.dart';

class PathProviderAppSupportDirectory implements AppSupportDirectory {
  const PathProviderAppSupportDirectory();

  @override
  Future<String> resolvePath() async {
    final directory = await getApplicationSupportDirectory();
    return directory.path;
  }
}
