import 'package:flutter/services.dart' show appFlavor;

/// Centralized app configuration with environment-aware switching.
///
/// Use `--flavor prod` to target cloud services and the production app identity.
/// Use `--flavor staging` for the prod identity against the staging API.
/// Defaults to `dev` (local infrastructure via Docker Compose).
abstract final class AppConfig {
  // Native flavor takes precedence so ENV cannot mismatch the installed app.
  // Retain ENV as a fallback for tests and platforms without native flavors.
  static const _env =
      appFlavor ?? String.fromEnvironment('ENV', defaultValue: 'dev');
  static bool get isProduction => _env == 'prod';
  static bool get isStaging => _env == 'staging';

  /// Staging mirrors prod everywhere except the Resource API host.
  static bool get _isCloud => isProduction || isStaging;
  static String get displayName => _isCloud ? 'Planthor' : 'Planthor Dev';

  static String get _defaultScheme => _isCloud ? 'https' : 'http';

  // ── Keycloak ──────────────────────────────────────────────────────────

  /// Base URL for Keycloak.
  /// Resolves in this order:
  /// 1. --dart-define=KEYCLOAK_URL=... (e.g. https://my-auth.example.com)
  /// 2. --dart-define=KEYCLOAK_SCHEME/KEYCLOAK_HOST/KEYCLOAK_PORT
  /// 3. Dev defaults (uses API_HOST or localhost, port 8180) / Prod defaults
  static String get keycloakBase {
    const customUrl = String.fromEnvironment('KEYCLOAK_URL');
    if (customUrl.isNotEmpty) return '$customUrl/realms/planthor';

    const scheme = String.fromEnvironment('KEYCLOAK_SCHEME');
    const host = String.fromEnvironment('KEYCLOAK_HOST');
    const port = String.fromEnvironment('KEYCLOAK_PORT');

    final finalScheme = scheme.isNotEmpty ? scheme : _defaultScheme;
    final finalHost = host.isNotEmpty
        ? host
        : (_isCloud
              ? 'auth.planthor.space'
              : const String.fromEnvironment(
                  'API_HOST',
                  defaultValue: 'localhost',
                ));
    final defaultPort = _isCloud ? '' : '8180';
    final finalPort = port.isNotEmpty
        ? ':$port'
        : (defaultPort.isNotEmpty ? ':$defaultPort' : '');

    return '$finalScheme://$finalHost$finalPort/realms/planthor';
  }

  static String get authEndpoint =>
      '$keycloakBase/protocol/openid-connect/auth';
  static String get tokenEndpoint =>
      '$keycloakBase/protocol/openid-connect/token';
  static String get endSessionUrl =>
      '$keycloakBase/protocol/openid-connect/logout';

  static const clientId = 'planthor-ios';
  static String get callbackScheme => _isCloud ? 'planthor' : 'planthor-dev';
  static String get redirectUri => '$callbackScheme://callback';
  static String get postLogoutUri => redirectUri;
  static const scopes = ['openid', 'profile', 'email', 'offline_access'];

  /// Keycloak account console page where the user changes their password.
  static String get accountSecurityUrl =>
      '$keycloakBase/account/account-security/signing-in';

  /// Keycloak account console page listing active sessions and devices.
  /// The user can sign out other devices from here.
  static String get accountDevicesUrl =>
      '$keycloakBase/account/account-security/device-activity';

  // ── Legal ─────────────────────────────────────────────────────────────

  /// Override with --dart-define=PRIVACY_POLICY_URL=...
  static const privacyPolicyUrl = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
    defaultValue: 'https://planthor.space/privacy',
  );

  /// Override with --dart-define=TERMS_OF_SERVICE_URL=...
  static const termsOfServiceUrl = String.fromEnvironment(
    'TERMS_OF_SERVICE_URL',
    defaultValue: 'https://planthor.space/terms',
  );

  /// `true` for dev (localhost HTTP), `false` for prod (HTTPS).
  static bool get allowInsecureConnections => !keycloakBase.startsWith('https');

  // ── Resource API ──────────────────────────────────────────────────────

  /// Base URL for the Resource API.
  /// Resolves in this order:
  /// 1. --dart-define=API_URL=... (e.g. https://my-api.example.com)
  /// 2. --dart-define=API_SCHEME/API_HOST/API_PORT
  /// 3. Dev defaults (localhost, port 5008) / Staging / Prod defaults
  static String get apiBase {
    const customUrl = String.fromEnvironment('API_URL');
    if (customUrl.isNotEmpty) return customUrl;

    const scheme = String.fromEnvironment('API_SCHEME');
    const host = String.fromEnvironment('API_HOST');
    const port = String.fromEnvironment('API_PORT');

    final finalScheme = scheme.isNotEmpty ? scheme : _defaultScheme;
    final finalHost = host.isNotEmpty
        ? host
        : (isProduction
              ? 'api.planthor.space'
              : isStaging
              ? 'planthor-api.honle.fun'
              : 'localhost');
    final defaultPort = _isCloud ? '' : '5008';
    final finalPort = port.isNotEmpty
        ? ':$port'
        : (defaultPort.isNotEmpty ? ':$defaultPort' : '');

    return '$finalScheme://$finalHost$finalPort';
  }
}
