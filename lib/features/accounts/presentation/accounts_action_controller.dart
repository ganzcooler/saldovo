import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../recurring/presentation/recurring_queries.dart';
import '../data/account_repository_provider.dart';
import '../domain/account.dart';
import 'account_queries.dart';

part 'accounts_action_controller.freezed.dart';
part 'accounts_action_controller.g.dart';

@freezed
abstract class AccountsActionState with _$AccountsActionState {
  const factory AccountsActionState({
    @Default(false) bool busy,
    Object? actionError,
  }) = _AccountsActionState;
}

@Riverpod(keepAlive: true)
class AccountsActionController extends _$AccountsActionController {
  Future<bool> Function()? _retryAction;

  @override
  AccountsActionState build() => const AccountsActionState();

  /// Clears stored action error/retry state owned by the previous screen.
  void reset() {
    if (!ref.mounted) {
      return;
    }
    state = const AccountsActionState();
    _retryAction = null;
  }

  Future<bool> reorder({
    required List<Account> group,
    required int oldIndex,
    required int newIndex,
  }) {
    final List<Account> reordered = List<Account>.of(group);
    final Account moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    final List<String> orderedIds = reordered
        .map((Account account) => account.id)
        .toList(growable: false);
    final AccountType type = group.first.type;
    return _runAction(() async {
      await ref
          .read(accountRepositoryProvider)
          .reorderActive(type: type, orderedIds: orderedIds);
    });
  }

  Future<int?> moveBy({
    required Account account,
    required List<Account> group,
    required int delta,
  }) async {
    final int oldIndex = group.indexWhere(
      (Account item) => item.id == account.id,
    );
    final int newIndex = oldIndex + delta;
    if (oldIndex < 0 || newIndex < 0 || newIndex >= group.length) {
      return null;
    }
    final bool ok = await reorder(
      group: group,
      oldIndex: oldIndex,
      newIndex: newIndex,
    );
    return ok ? newIndex + 1 : null;
  }

  Future<bool> archive({
    required Account account,
    required DateTime archivedAt,
    required Future<bool> Function() confirm,
  }) async {
    final bool confirmed;
    try {
      confirmed = await confirm();
    } on Exception catch (error) {
      if (!ref.mounted) {
        return false;
      }
      state = state.copyWith(busy: false, actionError: error);
      _retryAction = () =>
          archive(account: account, archivedAt: archivedAt, confirm: confirm);
      return false;
    }
    if (!confirmed) {
      return false;
    }
    return _runAction(() async {
      await ref
          .read(accountRepositoryProvider)
          .archive(id: account.id, archivedAt: archivedAt);
    });
  }

  Future<bool> restore({required Account account}) {
    return _runAction(() async {
      await ref.read(accountRepositoryProvider).restore(id: account.id);
    });
  }

  Future<bool> retry() {
    final Future<bool> Function()? retry = _retryAction;
    if (retry == null) {
      return Future<bool>.value(false);
    }
    return retry();
  }

  Future<bool> _runAction(Future<void> Function() operation) async {
    if (!ref.mounted || state.busy) {
      return false;
    }
    state = state.copyWith(busy: true, actionError: null);
    _retryAction = null;
    try {
      await operation();
      if (!ref.mounted) {
        return false;
      }
      ref.invalidate(allAccountsProvider);
      ref.invalidate(recurringListDataProvider);
      state = const AccountsActionState();
      _retryAction = null;
      return true;
    } on Exception catch (error) {
      if (!ref.mounted) {
        return false;
      }
      state = state.copyWith(busy: false, actionError: error);
      _retryAction = () => _runAction(operation);
      return false;
    } finally {
      if (ref.mounted && state.busy) {
        state = state.copyWith(busy: false);
      }
    }
  }
}
