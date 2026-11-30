import 'package:ai_usage_bar/data/repositories/usage_snapshot/dtos/usage_snapshot_dto.dart';
import 'package:ai_usage_bar/data/repositories/usage_snapshot/usage_snapshot_repository.dart';
import 'package:ai_usage_bar/data/services/file_system/app_support_directory.dart';
import 'package:ai_usage_bar/data/services/file_system/text_file_reader.dart';
import 'package:ai_usage_bar/data/services/file_system/text_file_writer.dart';
import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:path/path.dart' as p;

class UsageSnapshotRepositoryImpl implements UsageSnapshotRepository {
  UsageSnapshotRepositoryImpl({
    required AppSupportDirectory directory,
    required TextFileReader fileReader,
    required TextFileWriter fileWriter,
  }) : _directory = directory,
       _fileReader = fileReader,
       _fileWriter = fileWriter;

  static const fileName = 'usage_snapshot.json';

  final AppSupportDirectory _directory;
  final TextFileReader _fileReader;
  final TextFileWriter _fileWriter;

  Map<UsageProvider, ProviderUsage>? _snapshots;
  String? _filePath;
  Future<void> _pendingWrite = Future.value();

  @override
  Future<Map<UsageProvider, ProviderUsage>> load() async {
    final snapshots = await _readSnapshots();
    _snapshots = snapshots;
    return Map.unmodifiable(snapshots);
  }

  @override
  Future<void> save(ProviderUsage usage) {
    final write = _pendingWrite.then((_) => _write(usage));
    _pendingWrite = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }

  Future<void> _write(ProviderUsage usage) async {
    final snapshots = _snapshots ??= await _readSnapshots();
    snapshots[usage.provider] = usage;
    await _fileWriter.write(
      await _resolveFilePath(),
      UsageSnapshotDto(snapshots).encode(),
    );
  }

  Future<Map<UsageProvider, ProviderUsage>> _readSnapshots() async {
    try {
      final content = await _fileReader.readIfExists(await _resolveFilePath());
      if (content == null) return {};
      return {...?UsageSnapshotDto.tryParse(content)?.usageByProvider};
    } on Exception {
      return {};
    }
  }

  Future<String> _resolveFilePath() async {
    return _filePath ??= p.join(await _directory.resolvePath(), fileName);
  }
}
