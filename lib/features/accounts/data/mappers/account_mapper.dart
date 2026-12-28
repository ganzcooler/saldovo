import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/time/wall_clock.dart';
import '../../domain/account.dart';

extension AccountRowMapper on AccountRow {
  Account toDomain() {
    return Account(
      id: id,
      name: name,
      type: switch (type) {
        'asset' => AccountType.asset,
        'liability' => AccountType.liability,
        _ => throw const StorageFailure(kind: StorageFailureKind.corrupt),
      },
      icon:
          AccountIcon.values.asNameMap()[icon] ??
          (throw const StorageFailure(kind: StorageFailureKind.corrupt)),
      sortOrder: sortOrder,
      iban: iban,
      archivedAt: archivedAt == null ? null : WallClock.parseUtc(archivedAt!),
    );
  }
}

extension AccountDomainMapper on Account {
  AccountsCompanion toCompanion({required String nameKey}) {
    return AccountsCompanion(
      id: Value(id),
      name: Value(name),
      nameKey: Value(nameKey),
      type: Value(type.name),
      icon: Value(icon.name),
      sortOrder: Value(sortOrder),
      iban: Value(iban),
      archivedAt: Value(
        archivedAt == null ? null : WallClock.formatUtc(archivedAt!),
      ),
    );
  }
}
