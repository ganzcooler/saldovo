import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/name_key.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ids/uuid_v7.dart';
import '../../../core/time/wall_clock.dart';
import '../../transactions/data/mappers/transaction_mapper.dart';
import '../../transactions/domain/transaction.dart';
import '../domain/account.dart';
import '../domain/account_opening.dart';
import '../domain/account_validation.dart';
import 'mappers/account_mapper.dart';

/// Validates and inserts a new account plus its optional opening balance.
///
/// The caller owns the surrounding transaction so onboarding can include the
/// category seed and preference update in the same atomic commit.
Future<Account> writeNewAccount({
  required AppDatabase db,
  required AccountOpening opening,
  required DateTime now,
}) async {
  final Account candidate = normalizeAndValidateAccount(
    Account(
      id: generateUuidV7(),
      name: opening.name,
      type: opening.type,
      icon: opening.icon,
      sortOrder: 0,
      iban: opening.iban,
    ),
  );

  final String nameKey = normalizeNameKey(candidate.name);
  final AccountRow? nameConflict =
      await (db.select(db.accounts)
            ..where((Accounts table) => table.nameKey.equals(nameKey))
            ..limit(1))
          .getSingleOrNull();
  if (nameConflict != null) {
    throw const ValidationFailure(field: 'nameDuplicate');
  }
  final String? iban = candidate.iban;
  if (iban != null) {
    final AccountRow? ibanConflict =
        await (db.select(db.accounts)
              ..where((Accounts table) => table.iban.equals(iban))
              ..limit(1))
            .getSingleOrNull();
    if (ibanConflict != null) {
      throw const ValidationFailure(field: 'ibanDuplicate');
    }
  }

  final int? balanceCents = opening.openingBalanceCents;
  final bool hasOpeningBalance = balanceCents != null && balanceCents != 0;
  String? openingOccurredAt;
  if (hasOpeningBalance) {
    final String? date = opening.openingBalanceDate;
    if (date == null) {
      throw const ValidationFailure(field: 'openingBalanceDate');
    }
    final DateTime? parsedDate = DateTime.tryParse(date);
    if (!WallClock.isValidDate(date) ||
        parsedDate == null ||
        WallClock.formatDate(parsedDate) != date) {
      throw const ValidationFailure(field: 'openingBalanceDate');
    }
    final DateTime localNow = now.isUtc ? now.toLocal() : now;
    if (date.compareTo(WallClock.formatDate(localNow)) > 0) {
      throw const ValidationFailure(field: 'openingBalanceDate');
    }
    openingOccurredAt = '${date}T00:00';
  }

  final QueryRow nextSortOrderRow = await db
      .customSelect(
        'SELECT COALESCE(MAX(sort_order), -1) + 1 AS next '
        'FROM accounts WHERE type = ?',
        variables: <Variable<Object>>[Variable<String>(opening.type.name)],
      )
      .getSingle();
  final int sortOrder = nextSortOrderRow.read<int>('next');
  final Account account = candidate.copyWith(sortOrder: sortOrder);

  await db.into(db.accounts).insert(account.toCompanion(nameKey: nameKey));

  if (hasOpeningBalance) {
    final Transaction openingTransaction = Transaction(
      id: generateUuidV7(),
      type: TransactionType.adjustment,
      amountCents: balanceCents,
      occurredAt: openingOccurredAt!,
      accountId: account.id,
      title: 'Anfangsbestand',
    );
    await db
        .into(db.transactions)
        .insert(openingTransaction.toInsertCompanion());
  }

  return account;
}
