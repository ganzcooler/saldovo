import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/database/app_database.dart';
import 'package:saldovo/features/accounts/data/drift_account_repository.dart';
import 'package:saldovo/features/accounts/domain/account.dart';
import 'package:saldovo/features/recurring/data/drift_recurring_repository.dart';
import 'package:saldovo/features/recurring/data/recurring_repository_provider.dart';
import 'package:saldovo/features/recurring/presentation/recurring_catchup_controller.dart';
import 'package:saldovo/features/transactions/data/drift_transaction_repository.dart';

import '../../helpers/database_fixture.dart';

void main() {
  test(
    'controller marks a per-rule failure, keeps a retryable failed state and '
    'clears it after success',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ensureReady();
      final DbFixture fx = DbFixture(db);
      final Account archived = await fx.addAccount(
        id: 'archived',
        name: 'Altkonto',
        archivedAt: DateTime.utc(2026, 1, 1),
      );
      await fx.addRecurringRule(
        id: 'r-fail',
        accountId: archived.id,
        startDate: '2026-01-24',
        anchorMonth: 1,
        anchorDay: 24,
        nextDueDate: '2026-01-24',
      );
      final DriftTransactionRepository transactions =
          DriftTransactionRepository(db);
      final DriftRecurringRepository recurring = DriftRecurringRepository(
        db,
        transactions,
      );
      final ProviderContainer container = ProviderContainer(
        overrides: <Override>[
          recurringRepositoryProvider.overrideWithValue(recurring),
        ],
      );
      addTearDown(container.dispose);
      final DateTime now = DateTime(2026, 1, 24, 12);

      expect(
        container.read(recurringCatchUpControllerProvider).failed,
        isFalse,
      );
      expect(
        await container
            .read(recurringCatchUpControllerProvider.notifier)
            .catchUp(now: now),
        0,
      );
      expect(container.read(recurringCatchUpControllerProvider).failed, isTrue);
      final RecurringRuleRow failed = (await db
          .select(db.recurringRules)
          .getSingle());
      expect(failed.nextDueDate, '2026-01-24');
      expect(failed.lastHandledDate, isNull);
      expect(await db.select(db.transactions).get(), isEmpty);

      await DriftAccountRepository(db).restore(id: archived.id);
      expect(
        await container
            .read(recurringCatchUpControllerProvider.notifier)
            .catchUp(now: now),
        1,
      );
      expect(
        container.read(recurringCatchUpControllerProvider).failed,
        isFalse,
      );
      final RecurringRuleRow recovered = (await db
          .select(db.recurringRules)
          .getSingle());
      expect(recovered.nextDueDate, '2026-02-24');
      expect(recovered.lastHandledDate, '2026-01-24');
      expect(await db.select(db.transactions).get(), hasLength(1));

      expect(
        await container
            .read(recurringCatchUpControllerProvider.notifier)
            .catchUp(now: now),
        0,
      );
      expect(await db.select(db.transactions).get(), hasLength(1));
      expect(
        container.read(recurringCatchUpControllerProvider).failed,
        isFalse,
      );
    },
  );
}
