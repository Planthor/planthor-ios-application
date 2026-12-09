// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'strava_connection_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Manages Strava connection state.

@ProviderFor(StravaConnection)
final stravaConnectionProvider = StravaConnectionProvider._();

/// Manages Strava connection state.
final class StravaConnectionProvider
    extends $AsyncNotifierProvider<StravaConnection, StravaConnectionStatus> {
  /// Manages Strava connection state.
  StravaConnectionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stravaConnectionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stravaConnectionHash();

  @$internal
  @override
  StravaConnection create() => StravaConnection();
}

String _$stravaConnectionHash() => r'1fc99b01f3ce5a1c4340bae6293c03b68ee7aab4';

/// Manages Strava connection state.

abstract class _$StravaConnection
    extends $AsyncNotifier<StravaConnectionStatus> {
  FutureOr<StravaConnectionStatus> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<StravaConnectionStatus>, StravaConnectionStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<StravaConnectionStatus>,
                StravaConnectionStatus
              >,
              AsyncValue<StravaConnectionStatus>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
