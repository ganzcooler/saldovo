import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'csv_models.dart';
import 'csv_layout.dart';
import 'csv_validation.dart';

class CsvTaskCancelled implements Exception {
  const CsvTaskCancelled();
}

/// Cooperative cancellation token for parsing/validation tasks.
class CsvCancelToken {
  bool _cancelled = false;
  void Function()? _onCancel;

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) {
      return;
    }
    _cancelled = true;
    final void Function()? callback = _onCancel;
    _onCancel = null;
    callback?.call();
  }

  void throwIfCancelled() {
    if (_cancelled) {
      throw const CsvTaskCancelled();
    }
  }

  void _bind(void Function() callback) {
    _onCancel = callback;
  }

  void _unbind() {
    _onCancel = null;
  }
}

abstract interface class CsvImportEngine {
  Future<CsvParsedLayout> parseLayout(
    Uint8List bytes,
    CsvParseConfig config, {
    CsvCancelToken? cancelToken,
  });

  Future<CsvValidationResult> validate(
    CsvValidationRequest request, {
    void Function(int processed, int total)? onProgress,
    CsvCancelToken? cancelToken,
  });
}

void _layoutIsolateEntry(List<Object?> message) {
  final SendPort reply = message[0]! as SendPort;
  final Uint8List bytes = message[1]! as Uint8List;
  final CsvParseConfig config = message[2]! as CsvParseConfig;
  try {
    final CsvParsedLayout layout = buildCsvParsedLayout(bytes, config);
    reply.send(<Object?>[1, layout]);
    // The isolate must always reply to the parent port, including when a
    // programming error escapes the work callback.
    // ignore: avoid_catching_errors
  } on Object catch (error) {
    reply.send(<Object?>[2, error.toString()]);
  }
}

void _validationIsolateEntry(List<Object?> message) {
  final SendPort reply = message[0]! as SendPort;
  final CsvValidationRequest request = message[1]! as CsvValidationRequest;
  final SendPort? progressPort = message[2] as SendPort?;
  try {
    final CsvValidationResult result = validateCsvRows(
      request,
      onProgress: progressPort == null
          ? null
          : (int processed, int total) {
              progressPort.send(<Object?>[0, processed, total]);
            },
    );
    reply.send(<Object?>[1, result]);
    // The isolate must always reply to the parent port, including when a
    // programming error escapes the work callback.
    // ignore: avoid_catching_errors
  } on Object catch (error) {
    reply.send(<Object?>[2, error.toString()]);
  }
}

Future<T> _runIsolateTask<T>({
  required void Function(List<Object?>) entryPoint,
  required List<Object?> payload,
  required CsvCancelToken? cancelToken,
  void Function(int processed, int total)? onProgress,
}) async {
  if (cancelToken?.isCancelled ?? false) {
    throw const CsvTaskCancelled();
  }
  final ReceivePort progressPort = ReceivePort();
  final ReceivePort replyPort = ReceivePort();
  final Completer<T> completer = Completer<T>();
  Isolate? isolate;

  void finishError(Object error, StackTrace stackTrace) {
    if (!completer.isCompleted) {
      completer.completeError(error, stackTrace);
    }
  }

  final StreamSubscription<dynamic> progressSubscription = progressPort.listen((
    dynamic message,
  ) {
    if (message is List && message.isNotEmpty && message[0] == 0) {
      onProgress?.call(message[1] as int, message[2] as int);
    }
  });
  final StreamSubscription<dynamic> replySubscription = replyPort.listen((
    dynamic message,
  ) {
    if (message is! List || message.isEmpty) {
      return;
    }
    if (message[0] == 1) {
      if (!completer.isCompleted) {
        completer.complete(message[1] as T);
      }
    } else {
      finishError(
        StateError(
          'CSV background task failed: ${message.length > 1 ? message[1] : ''}',
        ),
        StackTrace.current,
      );
    }
  });

  // Keep an error listener attached before awaiting Isolate.spawn: a cancel
  // can complete the completer while spawn is still in flight.
  unawaited(
    completer.future.then<void>(
      (T value) {},
      onError: (Object error, StackTrace stackTrace) {},
    ),
  );

  cancelToken?._bind(() {
    isolate?.kill(priority: Isolate.immediate);
    finishError(const CsvTaskCancelled(), StackTrace.current);
  });

  try {
    isolate = await Isolate.spawn<List<Object?>>(
      entryPoint,
      <Object?>[replyPort.sendPort, ...payload, progressPort.sendPort],
      errorsAreFatal: true,
      onError: replyPort.sendPort,
      onExit: replyPort.sendPort,
    );
    if (cancelToken?.isCancelled ?? false) {
      isolate.kill(priority: Isolate.immediate);
    }
    return await completer.future;
  } finally {
    cancelToken?._unbind();
    await progressSubscription.cancel();
    await replySubscription.cancel();
    progressPort.close();
    replyPort.close();
  }
}

/// Default engine: small files compute without spawning an isolate (keeps
/// previews instant and tests deterministic); large files run in a background
/// isolate and report progress. Exact 50k validation/commit paths always use
/// the background isolate/DB writer.
class IsolateCsvImportEngine implements CsvImportEngine {
  const IsolateCsvImportEngine({
    this.isolateThresholdRows = 500,
    this.isolateThresholdBytes = 64 * 1024,
    this.forceIsolate = false,
  });

  final int isolateThresholdRows;
  final int isolateThresholdBytes;
  final bool forceIsolate;

  @override
  Future<CsvParsedLayout> parseLayout(
    Uint8List bytes,
    CsvParseConfig config, {
    CsvCancelToken? cancelToken,
  }) {
    if (!forceIsolate && bytes.length <= isolateThresholdBytes) {
      return Future<CsvParsedLayout>.sync(() {
        cancelToken?.throwIfCancelled();
        return buildCsvParsedLayout(bytes, config);
      });
    }
    return _runIsolateTask<CsvParsedLayout>(
      entryPoint: _layoutIsolateEntry,
      payload: <Object?>[bytes, config],
      cancelToken: cancelToken,
    );
  }

  @override
  Future<CsvValidationResult> validate(
    CsvValidationRequest request, {
    void Function(int processed, int total)? onProgress,
    CsvCancelToken? cancelToken,
  }) {
    final int rowCount = request.maxRows == null
        ? request.dataRecords.length
        : (request.dataRecords.length < request.maxRows!
              ? request.dataRecords.length
              : request.maxRows!);
    if (!forceIsolate && rowCount <= isolateThresholdRows) {
      return Future<CsvValidationResult>.sync(() {
        cancelToken?.throwIfCancelled();
        return validateCsvRows(request, onProgress: onProgress);
      });
    }
    return _runIsolateTask<CsvValidationResult>(
      entryPoint: _validationIsolateEntry,
      payload: <Object?>[request],
      cancelToken: cancelToken,
      onProgress: onProgress,
    );
  }
}
