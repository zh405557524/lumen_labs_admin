import '../models/admin_models.dart';

class AdminBuildConfig {
  static const defaultApiBaseUrl = String.fromEnvironment(
    'ADMIN_API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static const environmentName = String.fromEnvironment('ADMIN_ENV');

  static EnvironmentType? get environment {
    final value = environmentName.trim().toLowerCase();
    return switch (value) {
      'dev' => EnvironmentType.dev,
      'test' || 'stage' || 'staging' => EnvironmentType.test,
      'prod' || 'production' => EnvironmentType.prod,
      _ => null,
    };
  }
}
