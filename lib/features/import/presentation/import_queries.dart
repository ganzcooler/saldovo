import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_queries.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_queries.dart';
import '../data/import_repository_provider.dart';
import '../domain/import_models.dart';
import '../domain/import_repository.dart';

part 'import_queries.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

class ImportHistoryItem {
  const ImportHistoryItem({required this.batch, required this.account});

  final ImportBatch batch;
  final Account? account;
}

class ImportHistoryData {
  const ImportHistoryData({required this.items});

  final List<ImportHistoryItem> items;

  bool get isEmpty => items.isEmpty;
}

@Riverpod(keepAlive: true, retry: _noRetry)
Future<ImportHistoryData> importHistory(Ref ref) async {
  final List<Account> accounts = await ref.watch(allAccountsProvider.future);
  final ImportRepository repository = ref.watch(importRepositoryProvider);
  final List<ImportBatch> batches = await repository.getBatches();
  final Map<String, Account> byId = <String, Account>{
    for (final Account account in accounts) account.id: account,
  };
  return ImportHistoryData(
    items: <ImportHistoryItem>[
      for (final ImportBatch batch in batches)
        ImportHistoryItem(batch: batch, account: byId[batch.accountId]),
    ],
  );
}

class ImportBatchDetailData {
  const ImportBatchDetailData({
    required this.batch,
    required this.account,
    required this.problems,
    required this.activeTransactionCount,
    required this.categoryNames,
  });

  final ImportBatch batch;
  final Account? account;
  final List<ImportProblem> problems;
  final int activeTransactionCount;
  final Map<String, String> categoryNames;
}

@Riverpod(keepAlive: true, retry: _noRetry)
Future<ImportBatchDetailData?> importBatchDetail(
  Ref ref,
  String batchId,
) async {
  final ImportRepository repository = ref.watch(importRepositoryProvider);
  final ImportBatch? batch = await repository.getBatch(batchId);
  if (batch == null) {
    return null;
  }
  final List<Account> accounts = await ref.watch(allAccountsProvider.future);
  Account? account;
  for (final Account candidate in accounts) {
    if (candidate.id == batch.accountId) {
      account = candidate;
      break;
    }
  }
  final List<ImportProblem> problems = await repository.getProblems(batchId);
  final int activeCount = await repository.activeTransactionCountForBatch(
    batchId,
  );
  final List<Category> categories = await ref.watch(
    allCategoriesProvider.future,
  );
  return ImportBatchDetailData(
    batch: batch,
    account: account,
    problems: problems,
    activeTransactionCount: activeCount,
    categoryNames: <String, String>{
      for (final Category category in categories) category.id: category.name,
    },
  );
}

/// Resolves accounts/categories for the wizard account and mapping steps.
@Riverpod(keepAlive: true, retry: _noRetry)
Future<({List<Account> accounts})> importWizardAccounts(Ref ref) async {
  final List<Account> accounts = await ref.watch(activeAccountsProvider.future);
  return (accounts: accounts);
}
