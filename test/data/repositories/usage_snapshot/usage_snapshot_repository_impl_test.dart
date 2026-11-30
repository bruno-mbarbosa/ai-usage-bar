import 'dart:convert';
import 'dart:io';

import 'package:ai_usage_bar/data/repositories/usage_snapshot/usage_snapshot_repository_impl.dart';
import 'package:ai_usage_bar/data/services/file_system/app_support_directory.dart';
import 'package:ai_usage_bar/data/services/file_system/local_text_file_reader.dart';
import 'package:ai_usage_bar/data/services/file_system/local_text_file_writer.dart';
import 'package:ai_usage_bar/data/services/file_system/text_file_writer.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';
import 'package:ai_usage_bar/domain/models/usage_window.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../../helpers/usage_fixtures.dart';

class _FakeAppSupportDirectory implements AppSupportDirectory {
  _FakeAppSupportDirectory(this.path, {this.error});

  final String path;
  Exception? error;
  var resolveCount = 0;

  @override
  Future<String> resolvePath() async {
    resolveCount++;
    final failure = error;
    if (failure != null) throw failure;
    return path;
  }
}

class _FailingOnceTextFileWriter implements TextFileWriter {
  var _failed = false;

  @override
  Future<void> write(String path, String content) async {
    if (!_failed) {
      _failed = true;
      throw FileSystemException('Disk full', path);
    }
    await const LocalTextFileWriter().write(path, content);
  }
}

void main() {
  late Directory tempDir;
  late String supportPath;
  late File snapshotFile;

  final claudeUsage = buildUsage(
    planName: 'Max · 20x',
    accountEmail: 'user@example.com',
    isLimitReached: true,
    windows: [
      buildWindow(
        usedPercent: 32.5,
        resetsAt: fixedNow.add(const Duration(hours: 3)),
        duration: const Duration(hours: 5),
      ),
      buildWeeklyWindow(usedPercent: 15),
      buildWindow(
        id: 'weekly_opus',
        label: 'Weekly · Opus',
        kind: UsageWindowKind.other,
        usedPercent: 0,
      ),
    ],
  );
  final chatGptUsage = buildUsage(
    provider: UsageProvider.chatGpt,
    planName: 'Plus',
    windows: [buildWindow(usedPercent: 4)],
  );

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('usage_snapshot_test');
    supportPath = p.join(tempDir.path, 'Application Support', 'bundle');
    snapshotFile = File(
      p.join(supportPath, UsageSnapshotRepositoryImpl.fileName),
    );
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  UsageSnapshotRepositoryImpl buildRepository({
    AppSupportDirectory? directory,
    TextFileWriter writer = const LocalTextFileWriter(),
  }) {
    return UsageSnapshotRepositoryImpl(
      directory: directory ?? _FakeAppSupportDirectory(supportPath),
      fileReader: const LocalTextFileReader(),
      fileWriter: writer,
    );
  }

  Future<void> writeSnapshotFile(String content) async {
    await snapshotFile.parent.create(recursive: true);
    await snapshotFile.writeAsString(content);
  }

  group('UsageSnapshotRepositoryImpl round trip', () {
    test('should load what was saved for each provider', () async {
      // Arrange
      final writer = buildRepository();
      await writer.load();
      await writer.save(claudeUsage);
      await writer.save(chatGptUsage);

      // Act
      final loaded = await buildRepository().load();

      // Assert
      expect(loaded, {
        UsageProvider.claude: claudeUsage,
        UsageProvider.chatGpt: chatGptUsage,
      });
    });

    test('should replace an older snapshot of the same provider', () async {
      // Arrange
      final repository = buildRepository();
      final newer = buildUsage(
        windows: [buildWindow(usedPercent: 80)],
        fetchedAt: fixedNow.add(const Duration(minutes: 5)),
      );
      await repository.save(claudeUsage);

      // Act
      await repository.save(newer);

      // Assert
      expect(await buildRepository().load(), {UsageProvider.claude: newer});
    });

    test('should keep the other provider when saving before loading', () async {
      // Arrange
      await buildRepository().save(claudeUsage);

      // Act
      await buildRepository().save(chatGptUsage);

      // Assert
      expect(await buildRepository().load(), {
        UsageProvider.claude: claudeUsage,
        UsageProvider.chatGpt: chatGptUsage,
      });
    });

    test(
      'should keep both providers when they are saved concurrently',
      () async {
        // Arrange
        final repository = buildRepository();

        // Act
        await Future.wait([
          repository.save(claudeUsage),
          repository.save(chatGptUsage),
        ]);

        // Assert
        expect((await buildRepository().load()).keys, {
          UsageProvider.claude,
          UsageProvider.chatGpt,
        });
      },
    );

    test('should report a failed write and still save the next time', () async {
      // Arrange
      final repository = buildRepository(writer: _FailingOnceTextFileWriter());

      // Act
      final failedSave = repository.save(claudeUsage);

      // Assert
      await expectLater(failedSave, throwsA(isA<FileSystemException>()));

      // Act
      await repository.save(chatGptUsage);

      // Assert
      expect(await buildRepository().load(), {
        UsageProvider.claude: claudeUsage,
        UsageProvider.chatGpt: chatGptUsage,
      });
    });
  });

  group('UsageSnapshotRepositoryImpl directory', () {
    test(
      'should resolve the snapshot directory once across loads and saves',
      () async {
        // Arrange
        final directory = _FakeAppSupportDirectory(supportPath);
        final repository = buildRepository(directory: directory);

        // Act
        await repository.load();
        await repository.save(claudeUsage);
        await repository.save(chatGptUsage);

        // Assert
        expect(directory.resolveCount, 1);
        expect(snapshotFile.existsSync(), isTrue);
      },
    );

    test('should resolve the directory again after it failed', () async {
      // Arrange
      final directory = _FakeAppSupportDirectory(
        supportPath,
        error: const FileSystemException('fake'),
      );
      final repository = buildRepository(directory: directory);
      await repository.load();
      directory.error = null;

      // Act
      await repository.save(claudeUsage);

      // Assert
      expect(directory.resolveCount, 2);
      expect(await buildRepository().load(), {
        UsageProvider.claude: claudeUsage,
      });
    });
  });

  group('UsageSnapshotRepositoryImpl.load with unusable files', () {
    final cases = <({String description, String? content})>[
      (description: 'the file is missing', content: null),
      (description: 'the file is empty', content: ''),
      (description: 'the file is not JSON', content: '{not json'),
      (description: 'the root is not an object', content: '[1, 2]'),
      (
        description: 'the version is unknown',
        content: '{"version": 99, "providers": {}}',
      ),
      (
        description: 'the providers are not an object',
        content: '{"version": 1, "providers": []}',
      ),
      (
        description: 'a provider lacks fetchedAt',
        content: '{"version": 1, "providers": {"claude": {"windows": []}}}',
      ),
    ];

    for (final testCase in cases) {
      test('should start empty when ${testCase.description}', () async {
        // Arrange
        final content = testCase.content;
        if (content != null) await writeSnapshotFile(content);

        // Act
        final loaded = await buildRepository().load();

        // Assert
        expect(loaded, isEmpty);
      });
    }

    test('should start empty when the directory cannot be resolved', () async {
      // Arrange
      final repository = buildRepository(
        directory: _FakeAppSupportDirectory(
          supportPath,
          error: const FileSystemException('fake'),
        ),
      );

      // Act
      final loaded = await repository.load();

      // Assert
      expect(loaded, isEmpty);
    });

    test('should skip invalid windows and unknown providers', () async {
      // Arrange
      await writeSnapshotFile(
        jsonEncode({
          'version': 1,
          'providers': {
            'gemini': {'fetchedAt': '2026-11-29T12:00:00.000Z', 'windows': []},
            'claude': {
              'fetchedAt': '2026-11-29T12:00:00.000Z',
              'windows': [
                {'id': 'a', 'label': 'A', 'kind': 'unknown', 'usedPercent': 1},
                {'id': 'b', 'label': 'B', 'kind': 'session'},
                {
                  'id': 'five_hour',
                  'label': '5-hour',
                  'kind': 'session',
                  'usedPercent': 32,
                },
              ],
            },
          },
        }),
      );

      // Act
      final loaded = await buildRepository().load();

      // Assert
      expect(loaded, {
        UsageProvider.claude: buildUsage(
          windows: [buildWindow(usedPercent: 32)],
        ),
      });
    });
  });

  group('UsageSnapshotRepositoryImpl file contents', () {
    test(
      'should only write plan, email, flags, fetchedAt and windows',
      () async {
        // Arrange
        final repository = buildRepository();

        // Act
        await repository.save(claudeUsage);

        // Assert
        final json =
            jsonDecode(await snapshotFile.readAsString())
                as Map<String, Object?>;
        expect(json.keys, unorderedEquals(['version', 'providers']));
        final providers = json['providers']! as Map<String, Object?>;
        expect(providers.keys, ['claude']);
        final claude = providers['claude']! as Map<String, Object?>;
        expect(
          claude.keys,
          unorderedEquals([
            'planName',
            'accountEmail',
            'isLimitReached',
            'fetchedAt',
            'windows',
          ]),
        );
        final windows = claude['windows']! as List<Object?>;
        expect(
          (windows.first! as Map<String, Object?>).keys,
          unorderedEquals([
            'id',
            'label',
            'kind',
            'usedPercent',
            'resetsAt',
            'durationSeconds',
          ]),
        );
      },
    );

    test('should never write a token-like key', () async {
      // Arrange
      final repository = buildRepository();
      final secretKey = RegExp(
        'token|secret|password|credential|auth|key',
        caseSensitive: false,
      );

      // Act
      await repository.save(claudeUsage);
      await repository.save(chatGptUsage);

      // Assert
      final keys = _allKeys(jsonDecode(await snapshotFile.readAsString()));
      expect(keys, isNotEmpty);
      expect(keys.where(secretKey.hasMatch), isEmpty);
    });

    test('should leave no temporary file behind', () async {
      // Arrange
      final repository = buildRepository();

      // Act
      await repository.save(claudeUsage);

      // Assert
      final names = snapshotFile.parent.listSync().map(
        (entity) => p.basename(entity.path),
      );
      expect(names, [UsageSnapshotRepositoryImpl.fileName]);
    });
  });
}

Set<String> _allKeys(Object? json) {
  return switch (json) {
    Map<String, Object?>() => {
      ...json.keys,
      for (final value in json.values) ..._allKeys(value),
    },
    List<Object?>() => {for (final value in json) ..._allKeys(value)},
    _ => const {},
  };
}
