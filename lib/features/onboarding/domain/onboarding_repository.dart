import '../../accounts/domain/account_opening.dart';

/// Atomic completion paths of the onboarding flow.
abstract interface class OnboardingRepository {
  /// Creates the first account (optionally with opening balance), seeds the
  /// 16 default categories and marks onboarding completed in one transaction.
  ///
  /// Calling this again after onboarding completed is a no-op.
  Future<void> completeWithAccount(AccountOpening opening);

  /// Marks onboarding completed and seeds the 16 default categories in one
  /// transaction without creating an account or booking.
  ///
  /// Calling this again after onboarding completed is a no-op.
  Future<void> completeWithoutAccount();
}
