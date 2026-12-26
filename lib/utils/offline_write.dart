import 'dart:async';

/// How a write to Firestore ended.
enum WriteResult {
  /// The server confirmed the change.
  synced,

  /// There is no connection. The change is saved on the phone and
  /// Firestore will send it when the connection is back.
  savedOffline,
}

/// How long we wait for the server before we say "saved on the phone".
const Duration defaultWriteTimeout = Duration(seconds: 3);

/// Runs a Firestore write without waiting forever.
///
/// Offline, a Firestore write is kept in a queue on the phone and its
/// Future only completes when the server confirms it. A screen that
/// awaits it would show a loading spinner for as long as the phone is
/// offline. After [timeout] we stop waiting and return
/// [WriteResult.savedOffline]; the change is still sent later.
///
/// Real errors (for example permission denied) are not hidden: they are
/// thrown again so the caller can show its error message.
Future<WriteResult> writeWithOfflineFallback(
  Future<Object?> Function() write, {
  Duration timeout = defaultWriteTimeout,
}) async {
  try {
    await write().timeout(timeout);
    return WriteResult.synced;
  } on TimeoutException {
    return WriteResult.savedOffline;
  }
}