import 'dart:async';
import 'dart:isolate';

import 'backup_errors.dart';

enum BackupStage { writing, checking, extracting }

/// "File [done] of [total]" of a [stage].
typedef BackupProgress = ({BackupStage stage, int done, int total});

/// Called after each of the [total] files; throws [BackupCancelled] when
/// Eric cancelled.
typedef BackupTick = Future<void> Function(int total);

/// Lets Eric stop a backup, or the reading of one.
class BackupCancellation {
  bool _cancelled = false;
  void Function()? _listener;

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
    _listener?.call();
  }

  void throwIfCancelled() {
    if (_cancelled) throw const BackupCancelled();
  }
}

/// Runs [work] on [job] out of the screen's way, relaying the progress one
/// way and the cancellation the other. [work] is a top-level function: it is
/// sent to the isolate with [job].
Future<R> runBackupWork<J, R>(
  Future<R> Function(J job, BackupTick Function(BackupStage) ticker) work,
  J job, {
  required BackupCancellation cancel,
  void Function(BackupProgress)? onProgress,
}) async {
  cancel.throwIfCancelled();
  final messages = ReceivePort();
  SendPort? control;
  final subscription = messages.listen((message) {
    switch (message) {
      case final SendPort port:
        control = port;
        if (cancel.isCancelled) port.send(null);
      case final BackupProgress progress:
        onProgress?.call(progress);
    }
  });
  cancel._listener = () => control?.send(null);
  try {
    final result = await _spawn(work, job, messages.sendPort);
    cancel.throwIfCancelled();
    return result;
  } finally {
    cancel._listener = null;
    await subscription.cancel();
    messages.close();
  }
}

/// Apart from [runBackupWork]: the closure sent to the isolate must only
/// hold what can be sent.
Future<R> _spawn<J, R>(
  Future<R> Function(J job, BackupTick Function(BackupStage) ticker) work,
  J job,
  SendPort progress,
) => Isolate.run(() => _run(work, job, progress));

Future<R> _run<J, R>(
  Future<R> Function(J job, BackupTick Function(BackupStage) ticker) work,
  J job,
  SendPort progress,
) async {
  final control = ReceivePort();
  var cancelled = false;
  control.listen((_) => cancelled = true);
  progress.send(control.sendPort);

  BackupTick ticker(BackupStage stage) {
    var done = 0;
    return (total) async {
      // Gives the cancellation a chance to come in.
      await Future<void>.delayed(Duration.zero);
      if (cancelled) throw const BackupCancelled();
      progress.send((stage: stage, done: ++done, total: total));
    };
  }

  try {
    return await work(job, ticker);
  } finally {
    control.close();
  }
}
