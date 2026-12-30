import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../accounts/domain/account_opening.dart';
import '../data/onboarding_repository_provider.dart';

part 'onboarding_controller.freezed.dart';
part 'onboarding_controller.g.dart';

@freezed
abstract class OnboardingState with _$OnboardingState {
  const factory OnboardingState({
    @Default(false) bool submitting,
    Object? error,
  }) = _OnboardingState;
}

@Riverpod(keepAlive: true)
class OnboardingController extends _$OnboardingController {
  @override
  OnboardingState build() => const OnboardingState();

  Future<bool> skip() async {
    if (state.submitting) {
      return false;
    }
    state = const OnboardingState(submitting: true);
    try {
      await ref.read(onboardingRepositoryProvider).completeWithoutAccount();
      if (ref.mounted) {
        state = const OnboardingState();
      }
      return true;
    } on Exception catch (error) {
      if (ref.mounted) {
        state = OnboardingState(error: error);
      }
      return false;
    } finally {
      if (ref.mounted && state.submitting) {
        state = const OnboardingState();
      }
    }
  }

  Future<void> completeWithAccount(AccountOpening opening) async {
    if (state.submitting) {
      return;
    }
    state = const OnboardingState(submitting: true);
    try {
      await ref.read(onboardingRepositoryProvider).completeWithAccount(opening);
      if (ref.mounted) {
        state = const OnboardingState();
      }
    } finally {
      if (ref.mounted && state.submitting) {
        state = const OnboardingState();
      }
    }
  }
}
