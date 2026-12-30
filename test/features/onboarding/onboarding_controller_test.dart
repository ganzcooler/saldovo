import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/accounts/domain/account_opening.dart';
import 'package:saldovo/features/onboarding/data/onboarding_repository_provider.dart';
import 'package:saldovo/features/onboarding/domain/onboarding_repository.dart';
import 'package:saldovo/features/onboarding/presentation/onboarding_controller.dart';

class _RecordingOnboardingRepository implements OnboardingRepository {
  int skipCalls = 0;
  AccountOpening? lastOpening;
  bool failSkip = false;
  bool failAccount = false;
  bool crashSkip = false;
  bool crashAccount = false;

  @override
  Future<void> completeWithAccount(AccountOpening opening) async {
    lastOpening = opening;
    if (crashAccount) {
      throw StateError('programming error');
    }
    if (failAccount) {
      throw const StorageFailure();
    }
  }

  @override
  Future<void> completeWithoutAccount() async {
    skipCalls++;
    if (crashSkip) {
      throw StateError('programming error');
    }
    if (failSkip) {
      throw const StorageFailure();
    }
  }
}

void main() {
  late _RecordingOnboardingRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = _RecordingOnboardingRepository();
    container = ProviderContainer(
      overrides: <Override>[
        onboardingRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
  });

  test('skip succeeds, completes once and clears submitting', () async {
    final OnboardingController controller = container.read(
      onboardingControllerProvider.notifier,
    );
    expect(container.read(onboardingControllerProvider).submitting, isFalse);

    expect(await controller.skip(), isTrue);

    final OnboardingState state = container.read(onboardingControllerProvider);
    expect(repo.skipCalls, 1);
    expect(state.submitting, isFalse);
    expect(state.error, isNull);
  });

  test(
    'skip failure stores StorageFailure, returns false and retry clears it',
    () async {
      repo.failSkip = true;
      final OnboardingController controller = container.read(
        onboardingControllerProvider.notifier,
      );

      expect(await controller.skip(), isFalse);

      OnboardingState state = container.read(onboardingControllerProvider);
      expect(state.error, isA<StorageFailure>());
      expect(state.submitting, isFalse);

      repo.failSkip = false;
      expect(await controller.skip(), isTrue);

      state = container.read(onboardingControllerProvider);
      expect(repo.skipCalls, 2);
      expect(state.error, isNull);
      expect(state.submitting, isFalse);
    },
  );

  test(
    'completeWithAccount forwards the opening and rethrows failures',
    () async {
      const AccountOpening opening = AccountOpening(
        name: 'Girokonto',
        type: AccountType.asset,
        icon: AccountIcon.bank,
      );
      final OnboardingController controller = container.read(
        onboardingControllerProvider.notifier,
      );

      await controller.completeWithAccount(opening);
      expect(repo.lastOpening, opening);
      expect(container.read(onboardingControllerProvider).submitting, isFalse);

      repo.failAccount = true;
      await expectLater(
        controller.completeWithAccount(opening),
        throwsA(isA<StorageFailure>()),
      );

      final OnboardingState state = container.read(
        onboardingControllerProvider,
      );
      expect(state.submitting, isFalse);
      expect(state.error, isNull);
    },
  );

  test('skip programming error propagates and clears submitting', () async {
    repo.crashSkip = true;
    final OnboardingController controller = container.read(
      onboardingControllerProvider.notifier,
    );

    await expectLater(controller.skip(), throwsA(isA<StateError>()));

    final OnboardingState state = container.read(onboardingControllerProvider);
    expect(repo.skipCalls, 1);
    expect(state.submitting, isFalse);
    expect(state.error, isNull);
  });

  test(
    'completeWithAccount programming error propagates and clears submitting',
    () async {
      const AccountOpening opening = AccountOpening(
        name: 'Girokonto',
        type: AccountType.asset,
        icon: AccountIcon.bank,
      );
      repo.crashAccount = true;
      final OnboardingController controller = container.read(
        onboardingControllerProvider.notifier,
      );

      await expectLater(
        controller.completeWithAccount(opening),
        throwsA(isA<StateError>()),
      );

      final OnboardingState state = container.read(
        onboardingControllerProvider,
      );
      expect(repo.lastOpening, opening);
      expect(state.submitting, isFalse);
      expect(state.error, isNull);
    },
  );
}
