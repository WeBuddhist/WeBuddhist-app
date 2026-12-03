import 'dart:async';

/// Lets the caller of an upload stop the request while it is sending, so a
/// cancelled clip stops using the member's data at once.
class ChatUploadCancellation {
  final _cancelled = Completer<void>();

  bool get isCancelled => _cancelled.isCompleted;

  /// Completes once [cancel] is called.
  Future<void> get whenCancelled => _cancelled.future;

  void cancel() {
    if (!_cancelled.isCompleted) _cancelled.complete();
  }
}
