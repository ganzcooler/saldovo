// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Opens the on-device SQLite database in a background writer isolate.

@ProviderFor(appDatabaseOpener)
final appDatabaseOpenerProvider = AppDatabaseOpenerProvider._();

/// Opens the on-device SQLite database in a background writer isolate.

final class AppDatabaseOpenerProvider
    extends
        $FunctionalProvider<
          AppDatabaseOpener,
          AppDatabaseOpener,
          AppDatabaseOpener
        >
    with $Provider<AppDatabaseOpener> {
  /// Opens the on-device SQLite database in a background writer isolate.
  AppDatabaseOpenerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseOpenerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseOpenerHash();

  @$internal
  @override
  $ProviderElement<AppDatabaseOpener> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AppDatabaseOpener create(Ref ref) {
    return appDatabaseOpener(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabaseOpener value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabaseOpener>(value),
    );
  }
}

String _$appDatabaseOpenerHash() => r'4a27d779295ad39ade80d13d0221ba794e4121c3';

/// Holds the single database instance once bootstrap opened it.
///
/// Tests and bootstrap can attach an instance directly; the rest of the app
/// reads through [appDatabaseProvider].

@ProviderFor(DatabaseHolder)
final databaseHolderProvider = DatabaseHolderProvider._();

/// Holds the single database instance once bootstrap opened it.
///
/// Tests and bootstrap can attach an instance directly; the rest of the app
/// reads through [appDatabaseProvider].
final class DatabaseHolderProvider
    extends $NotifierProvider<DatabaseHolder, AppDatabase?> {
  /// Holds the single database instance once bootstrap opened it.
  ///
  /// Tests and bootstrap can attach an instance directly; the rest of the app
  /// reads through [appDatabaseProvider].
  DatabaseHolderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'databaseHolderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$databaseHolderHash();

  @$internal
  @override
  DatabaseHolder create() => DatabaseHolder();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase?>(value),
    );
  }
}

String _$databaseHolderHash() => r'082bea9a20a8457009ca981193c0be431cbd7bfb';

/// Holds the single database instance once bootstrap opened it.
///
/// Tests and bootstrap can attach an instance directly; the rest of the app
/// reads through [appDatabaseProvider].

abstract class _$DatabaseHolder extends $Notifier<AppDatabase?> {
  AppDatabase? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppDatabase?, AppDatabase?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppDatabase?, AppDatabase?>,
              AppDatabase?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'3a74aa3e35ce128fedb0fe70202602565e084a40';
