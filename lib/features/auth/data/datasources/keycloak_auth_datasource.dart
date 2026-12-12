import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:planthor_ios_application/core/config/app_config.dart';
import 'package:planthor_ios_application/features/auth/domain/entities/auth_token.dart';

class KeycloakAuthDatasource {
  KeycloakAuthDatasource({
    FlutterAppAuth? appAuth,
    FlutterSecureStorage? storage,
  }) : _appAuth = appAuth ?? const FlutterAppAuth(),
       _storage = storage ?? const FlutterSecureStorage();
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _tokenExpiryKey = 'token_expiry';
  static const _memberIdKey = 'member_id';

  final FlutterAppAuth _appAuth;
  final FlutterSecureStorage _storage;

  Future<AuthToken> signIn() async {
    final result = await _appAuth.authorizeAndExchangeCode(
      AuthorizationTokenRequest(
        AppConfig.clientId,
        AppConfig.redirectUri,
        serviceConfiguration: AuthorizationServiceConfiguration(
          authorizationEndpoint: AppConfig.authEndpoint,
          tokenEndpoint: AppConfig.tokenEndpoint,
          endSessionEndpoint: AppConfig.endSessionUrl,
        ),
        scopes: AppConfig.scopes,
        additionalParameters: const {'kc_idp_hint': 'facebook'},
        allowInsecureConnections: AppConfig.allowInsecureConnections,
      ),
    );

    if (result.accessToken == null ||
        result.accessTokenExpirationDateTime == null) {
      throw Exception('Sign in failed: no token received from Keycloak');
    }

    final token = AuthToken(
      accessToken: result.accessToken!,
      refreshToken: result.refreshToken,
      expiresAt: result.accessTokenExpirationDateTime!,
    );

    await _persistToken(token);
    return token;
  }

  Future<AuthToken?> getStoredToken() async {
    final accessToken = await _storage.read(key: _accessTokenKey);
    final expiryStr = await _storage.read(key: _tokenExpiryKey);

    if (accessToken == null || expiryStr == null) return null;

    final token = AuthToken(
      accessToken: accessToken,
      refreshToken: await _storage.read(key: _refreshTokenKey),
      expiresAt: DateTime.parse(expiryStr),
    );

    if (token.isExpired) {
      // Remove access token but keep refresh token for silent refresh.
      await Future.wait([
        _storage.delete(key: _accessTokenKey),
        _storage.delete(key: _tokenExpiryKey),
      ]);
      return null;
    }

    return token;
  }

  Future<AuthToken?> refreshTokens() async {
    final refreshToken = await _storage.read(key: _refreshTokenKey);
    if (refreshToken == null) return null;

    final TokenResponse result;
    try {
      result = await _appAuth.token(
        TokenRequest(
          AppConfig.clientId,
          AppConfig.redirectUri,
          refreshToken: refreshToken,
          serviceConfiguration: AuthorizationServiceConfiguration(
            authorizationEndpoint: AppConfig.authEndpoint,
            tokenEndpoint: AppConfig.tokenEndpoint,
            endSessionEndpoint: AppConfig.endSessionUrl,
          ),
          grantType: GrantType.refreshToken,
          allowInsecureConnections: AppConfig.allowInsecureConnections,
        ),
      );
    } on FlutterAppAuthPlatformException catch (e) {
      // Only a definitive rejection means the session is gone. Network and
      // server errors are rethrown so the caller keeps the refresh token.
      if (e.platformErrorDetails.error ==
          FlutterAppAuthOAuthError.invalidGrant) {
        await clearTokens();
        return null;
      }
      rethrow;
    }

    if (result.accessToken == null ||
        result.accessTokenExpirationDateTime == null) {
      await clearTokens();
      return null;
    }

    final token = AuthToken(
      accessToken: result.accessToken!,
      refreshToken: result.refreshToken ?? refreshToken,
      expiresAt: result.accessTokenExpirationDateTime!,
    );

    await _persistToken(token);
    return token;
  }

  Future<String?> getMemberId() => _storage.read(key: _memberIdKey);

  Future<void> saveMemberId(String id) =>
      _storage.write(key: _memberIdKey, value: id);

  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: _accessTokenKey),
      _storage.delete(key: _refreshTokenKey),
      _storage.delete(key: _tokenExpiryKey),
      // _memberIdKey is intentionally kept across sign-out
    ]);
  }

  Future<void> _persistToken(AuthToken token) async {
    await Future.wait([
      _storage.write(key: _accessTokenKey, value: token.accessToken),
      _storage.write(
        key: _tokenExpiryKey,
        value: token.expiresAt.toIso8601String(),
      ),
      if (token.refreshToken != null)
        _storage.write(key: _refreshTokenKey, value: token.refreshToken!),
    ]);
  }
}
