import 'package:ai_usage_bar/domain/models/usage_provider.dart';

extension UsageProviderLabels on UsageProvider {
  String get displayName => switch (this) {
    UsageProvider.claude => 'Claude',
    UsageProvider.chatGpt => 'ChatGPT',
  };

  String get titleLetter => switch (this) {
    UsageProvider.claude => 'C',
    UsageProvider.chatGpt => 'O',
  };
}
