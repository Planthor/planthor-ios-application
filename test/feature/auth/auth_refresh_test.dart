import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:planthor_ios_application/features/auth/domain/entities/auth_token.dart';
import 'package:planthor_ios_application/features/auth/domain/repositories/auth_repository.dart';
import 'package:planthor_ios_application/features/auth/presentation/providers/auth_provider.dart';

import '../../helpers/fakes.dart';

class _FakeRepo implements AuthRepository {
  _FakeRepo(this.initial);

  final AuthToken? initial;
  Completer<AuthToken?>? refreshCompleter;
  Object? refreshError;
  AuthToken? refreshResult;
  int refreshCalls = 0;
  int signOutCalls = 0;

  @override
  Future<AuthToken?> getStoredToken() async => initial;

  @override
  Future<AuthToken?> refreshTokens() async {
    refreshCalls++;
    if (refreshError != null) throw refreshError!;
    if (refreshCompleter != null) return refreshCompleter!.future;
    return refreshResult;
  }

  @override
  Future<void> signOut() async => signOutCalls++;

  @override
  Future<AuthToken> signIn() async => makeToken();

  @override
  Future<String?> getMemberId() async => null;

  @override
  Future<void> saveMemberId(String id) async {}
}

void main() {
  late _FakeRepo repo;
  late ProviderContainer container;

  setUp(() async {
    repo = _FakeRepo(makeToken());
    container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    await container.read(authProvider.future);
  });

  test('concurrent refreshes share one token request', () async {
    repo.refreshCompleter = Completer();
    final notifier = container.read(authProvider.notifier);

    final a = notifier.refreshTokens();
    final b = notifier.refreshTokens();
    final fresh = makeToken();
    repo.refreshCompleter!.complete(fresh);

    expect(await a, fresh);
    expect(await b, fresh);
    expect(repo.refreshCalls, 1);
    expect(container.read(authProvider).value, fresh);
  });

  test('a transient refresh error keeps the session', () async {
    repo.refreshError = Exception('offline');
    final before = container.read(authProvider).value;

    final result = await container.read(authProvider.notifier).refreshTokens();

    expect(result, isNull);
    expect(repo.signOutCalls, 0);
    expect(container.read(authProvider).value, before);
  });

  test('a rejected refresh token signs out', () async {
    repo.refreshResult = null;

    final result = await container.read(authProvider.notifier).refreshTokens();

    expect(result, isNull);
    expect(repo.signOutCalls, 1);
    expect(container.read(authProvider).value, isNull);
  });

  test('a later refresh starts a new request', () async {
    repo.refreshResult = makeToken();
    final notifier = container.read(authProvider.notifier);

    await notifier.refreshTokens();
    await notifier.refreshTokens();

    expect(repo.refreshCalls, 2);
  });
}
