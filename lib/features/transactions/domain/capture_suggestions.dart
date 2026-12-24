import 'capture_rules.dart';
import 'transaction.dart';

/// Aggregated source row for capture suggestion history.
///
/// The repository returns at most one row per `(type, title)` with its usage
/// count and latest booking values; domain aggregation merges titles that only
/// differ by case, whitespace or diacritics.
class CaptureHistoryEntry {
  const CaptureHistoryEntry({
    required this.transactionId,
    required this.type,
    required this.title,
    required this.occurredAt,
    required this.accountId,
    this.categoryId,
    this.targetAccountId,
    this.count = 1,
  });

  final String transactionId;
  final TransactionType type;
  final String title;
  final String occurredAt;
  final String accountId;
  final String? categoryId;
  final String? targetAccountId;
  final int count;
}

/// One ranked suggestion derived from active booking history.
class CaptureSuggestion {
  const CaptureSuggestion({
    required this.transactionId,
    required this.type,
    required this.title,
    required this.normalizedTitle,
    required this.occurredAt,
    required this.accountId,
    this.categoryId,
    this.targetAccountId,
    required this.count,
  });

  final String transactionId;
  final TransactionType type;
  final String title;
  final String normalizedTitle;
  final String occurredAt;
  final String accountId;
  final String? categoryId;
  final String? targetAccountId;
  final int count;
}

/// Last-used defaults for one capture type.
class CaptureDefaults {
  const CaptureDefaults({
    required this.accountId,
    required this.categoryId,
    required this.targetAccountId,
  });

  final String? accountId;
  final String? categoryId;
  final String? targetAccountId;
}

/// Converts bookings to raw history entries, excluding deleted bookings and
/// adjustments.
List<CaptureHistoryEntry> captureHistoryFromTransactions(
  Iterable<Transaction> transactions,
) {
  final List<CaptureHistoryEntry> entries = <CaptureHistoryEntry>[];
  for (final Transaction transaction in transactions) {
    if (transaction.deletedAt != null ||
        transaction.type == TransactionType.adjustment) {
      continue;
    }
    entries.add(
      CaptureHistoryEntry(
        transactionId: transaction.id,
        type: transaction.type,
        title: transaction.title,
        occurredAt: transaction.occurredAt,
        accountId: transaction.accountId,
        categoryId: transaction.categoryId,
        targetAccountId: transaction.targetAccountId,
      ),
    );
  }
  return entries;
}

bool _isNewer(CaptureHistoryEntry a, CaptureHistoryEntry b) {
  final int byTime = a.occurredAt.compareTo(b.occurredAt);
  if (byTime != 0) {
    return byTime > 0;
  }
  return a.transactionId.compareTo(b.transactionId) > 0;
}

List<CaptureSuggestion> _aggregate(Iterable<CaptureHistoryEntry> history) {
  final Map<String, CaptureSuggestion> grouped = <String, CaptureSuggestion>{};
  for (final CaptureHistoryEntry entry in history) {
    if (entry.type == TransactionType.adjustment) {
      continue;
    }
    final String normalized = normalizeCaptureMatchText(entry.title);
    final String key = '${entry.type.name}|$normalized';
    final CaptureSuggestion? existing = grouped[key];
    if (existing == null) {
      grouped[key] = CaptureSuggestion(
        transactionId: entry.transactionId,
        type: entry.type,
        title: entry.title,
        normalizedTitle: normalized,
        occurredAt: entry.occurredAt,
        accountId: entry.accountId,
        categoryId: entry.categoryId,
        targetAccountId: entry.targetAccountId,
        count: entry.count,
      );
      continue;
    }
    final bool newer =
        entry.occurredAt.compareTo(existing.occurredAt) > 0 ||
        (entry.occurredAt == existing.occurredAt &&
            entry.transactionId.compareTo(existing.transactionId) > 0);
    grouped[key] = CaptureSuggestion(
      transactionId: newer ? entry.transactionId : existing.transactionId,
      type: entry.type,
      title: newer ? entry.title : existing.title,
      normalizedTitle: normalized,
      occurredAt: newer ? entry.occurredAt : existing.occurredAt,
      accountId: newer ? entry.accountId : existing.accountId,
      categoryId: newer ? entry.categoryId : existing.categoryId,
      targetAccountId: newer ? entry.targetAccountId : existing.targetAccountId,
      count: existing.count + entry.count,
    );
  }
  return grouped.values.toList(growable: false);
}

int _compareNewest(CaptureSuggestion a, CaptureSuggestion b) {
  final int byTime = b.occurredAt.compareTo(a.occurredAt);
  if (byTime != 0) {
    return byTime;
  }
  return b.transactionId.compareTo(a.transactionId);
}

int _typeBias(CaptureSuggestion a, CaptureSuggestion b, TransactionType type) {
  final int rankA = a.type == type ? 0 : 1;
  final int rankB = b.type == type ? 0 : 1;
  return rankA.compareTo(rankB);
}

int _compareFrequent(
  CaptureSuggestion a,
  CaptureSuggestion b,
  TransactionType type,
) {
  return _typeBias(a, b, type) != 0
      ? _typeBias(a, b, type)
      : (b.count != a.count
            ? b.count.compareTo(a.count)
            : (_compareNewest(a, b) != 0
                  ? _compareNewest(a, b)
                  : a.title.compareTo(b.title)));
}

int _compareRecent(
  CaptureSuggestion a,
  CaptureSuggestion b,
  TransactionType type,
) {
  if (_typeBias(a, b, type) != 0) {
    return _typeBias(a, b, type);
  }
  if (_compareNewest(a, b) != 0) {
    return _compareNewest(a, b);
  }
  if (a.count != b.count) {
    return b.count.compareTo(a.count);
  }
  return a.title.compareTo(b.title);
}

int _hybridScore(CaptureSuggestion suggestion, DateTime now) {
  final String dateText = suggestion.occurredAt.length >= 10
      ? suggestion.occurredAt.substring(0, 10)
      : suggestion.occurredAt;
  final DateTime? date = DateTime.tryParse(dateText);
  int daysAgo = 30;
  if (date != null) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    daysAgo = today
        .difference(DateTime(date.year, date.month, date.day))
        .inDays;
    if (daysAgo < 0) {
      daysAgo = 0;
    }
  }
  final int bonus = daysAgo < 30 ? 30 - daysAgo : 0;
  return suggestion.count * 2 + bonus;
}

int _compareHybrid(
  CaptureSuggestion a,
  CaptureSuggestion b,
  TransactionType type,
  DateTime now,
) {
  final int bias = _typeBias(a, b, type);
  if (bias != 0) {
    return bias;
  }
  final int scoreA = _hybridScore(a, now);
  final int scoreB = _hybridScore(b, now);
  if (scoreA != scoreB) {
    return scoreB.compareTo(scoreA);
  }
  if (a.count != b.count) {
    return b.count.compareTo(a.count);
  }
  if (_compareNewest(a, b) != 0) {
    return _compareNewest(a, b);
  }
  return a.title.compareTo(b.title);
}

/// Builds at most [max] suggestions (default 3) for [currentType] and [query].
///
/// Without a query the ranking is two most frequent plus one most recent,
/// deduplicated, then filled by hybrid score. With a query, matches are ordered
/// type-biased, `startsWith` before `includes`, then by hybrid score.
List<CaptureSuggestion> buildCaptureSuggestions({
  required Iterable<CaptureHistoryEntry> history,
  required TransactionType currentType,
  String query = '',
  DateTime? now,
  int max = 3,
}) {
  if (max <= 0) {
    return const <CaptureSuggestion>[];
  }
  final DateTime effectiveNow = now ?? DateTime.now();
  final List<CaptureSuggestion> pool = _aggregate(history);
  if (pool.isEmpty) {
    return const <CaptureSuggestion>[];
  }

  final String normalizedQuery = normalizeCaptureMatchText(query);
  if (normalizedQuery.isNotEmpty) {
    final List<CaptureSuggestion> matches = pool.where((CaptureSuggestion s) {
      return s.normalizedTitle.startsWith(normalizedQuery) ||
          s.normalizedTitle.contains(normalizedQuery);
    }).toList();
    matches.sort((CaptureSuggestion a, CaptureSuggestion b) {
      final int bias = _typeBias(a, b, currentType);
      if (bias != 0) {
        return bias;
      }
      final bool aStarts = a.normalizedTitle.startsWith(normalizedQuery);
      final bool bStarts = b.normalizedTitle.startsWith(normalizedQuery);
      if (aStarts != bStarts) {
        return aStarts ? -1 : 1;
      }
      final int hybrid = _compareHybrid(a, b, currentType, effectiveNow);
      if (hybrid != 0) {
        return hybrid;
      }
      return a.title.compareTo(b.title);
    });
    return matches.take(max).toList(growable: false);
  }

  final List<CaptureSuggestion> frequent = List<CaptureSuggestion>.of(pool)
    ..sort((CaptureSuggestion a, CaptureSuggestion b) {
      return _compareFrequent(a, b, currentType);
    });
  final List<CaptureSuggestion> recent = List<CaptureSuggestion>.of(pool)
    ..sort((CaptureSuggestion a, CaptureSuggestion b) {
      return _compareRecent(a, b, currentType);
    });

  final List<CaptureSuggestion> out = <CaptureSuggestion>[];
  void add(CaptureSuggestion suggestion) {
    if (out.length >= max) {
      return;
    }
    if (out.any(
      (CaptureSuggestion existing) =>
          existing.type == suggestion.type &&
          existing.normalizedTitle == suggestion.normalizedTitle,
    )) {
      return;
    }
    out.add(suggestion);
  }

  for (final CaptureSuggestion suggestion in frequent.take(2)) {
    add(suggestion);
  }
  final int beforeRecent = out.length;
  for (final CaptureSuggestion suggestion in recent) {
    add(suggestion);
    if (out.length > beforeRecent) {
      break;
    }
  }
  if (out.length < max) {
    final List<CaptureSuggestion> hybrid = List<CaptureSuggestion>.of(pool)
      ..sort((CaptureSuggestion a, CaptureSuggestion b) {
        return _compareHybrid(a, b, currentType, effectiveNow);
      });
    for (final CaptureSuggestion suggestion in hybrid) {
      add(suggestion);
      if (out.length >= max) {
        break;
      }
    }
  }
  return out.take(max).toList(growable: false);
}

/// Resolves the separated last-used defaults for [type].
CaptureDefaults resolveCaptureDefaults({
  required Iterable<CaptureHistoryEntry> history,
  required TransactionType type,
  required List<String> activeAccountIds,
  required Set<String> activeCategoryIds,
}) {
  final List<CaptureHistoryEntry> entries =
      history
          .where(
            (CaptureHistoryEntry e) => e.type != TransactionType.adjustment,
          )
          .toList()
        ..sort((CaptureHistoryEntry a, CaptureHistoryEntry b) {
          return _isNewer(a, b) ? -1 : (_isNewer(b, a) ? 1 : 0);
        });

  String? accountId;
  for (final CaptureHistoryEntry entry in entries) {
    if (entry.type == type && activeAccountIds.contains(entry.accountId)) {
      accountId = entry.accountId;
      break;
    }
  }
  if (accountId == null) {
    for (final CaptureHistoryEntry entry in entries) {
      if (activeAccountIds.contains(entry.accountId)) {
        accountId = entry.accountId;
        break;
      }
    }
  }
  accountId ??= activeAccountIds.isEmpty ? null : activeAccountIds.first;

  String? categoryId;
  if (type != TransactionType.transfer) {
    for (final CaptureHistoryEntry entry in entries) {
      if (entry.type != type) {
        continue;
      }
      final String? candidate = entry.categoryId;
      if (candidate == null) {
        categoryId = null;
        break;
      }
      if (activeCategoryIds.contains(candidate)) {
        categoryId = candidate;
        break;
      }
    }
  }

  String? targetAccountId;
  if (type == TransactionType.transfer && accountId != null) {
    for (final CaptureHistoryEntry entry in entries) {
      if (entry.type != TransactionType.transfer) {
        continue;
      }
      final String? candidate = entry.targetAccountId;
      if (candidate != null &&
          candidate != accountId &&
          activeAccountIds.contains(candidate)) {
        targetAccountId = candidate;
        break;
      }
    }
    if (targetAccountId == null) {
      for (final String candidate in activeAccountIds) {
        if (candidate != accountId) {
          targetAccountId = candidate;
          break;
        }
      }
    }
  }

  return CaptureDefaults(
    accountId: accountId,
    categoryId: categoryId,
    targetAccountId: targetAccountId,
  );
}
