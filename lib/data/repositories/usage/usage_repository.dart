import 'package:ai_usage_bar/domain/models/provider_usage.dart';
import 'package:ai_usage_bar/domain/models/usage_provider.dart';

abstract interface class UsageRepository {
  UsageProvider get provider;

  Future<ProviderUsage> fetchUsage();
}
