import 'package:flutter/foundation.dart';

import 'download.dart';

/// A file to download.
@immutable
class DownloadRequest {
  const DownloadRequest({
    required this.id,
    required this.title,
    required this.url,
    required this.headers,
    required this.target,
  });

  /// The item's: one download each.
  final String id;

  /// What the system's notification calls it.
  final String title;
  final Uri url;

  /// Carry the access token: never log them.
  final Map<String, String> headers;

  /// The file it becomes, once whole.
  final Uri target;
}

/// Brings files from the server to the device, a few at a time, and says how
/// it goes. It goes on through lost networks by itself, from where it was.
abstract interface class DownloadEngine {
  /// What happens to the downloads. One that finished while the app was
  /// closed is told after [start].
  Stream<DownloadEvent> get events;

  /// Listens to what goes on already. Call once, before anything else.
  Future<void> start();

  /// The downloads under way or waiting, from an earlier run too.
  Future<Set<String>> active();

  /// Starts [request], from what an earlier try left when there is any.
  Future<void> download(DownloadRequest request);

  /// Stops the download [id], keeping what came.
  Future<void> pause(String id);

  /// Stops the download [id] and drops what came of it.
  Future<void> cancel(String id);
  Future<void> cancelAll();

  /// Whether to download over Wi-Fi only, from now on.
  Future<void> setWifiOnly({required bool wifiOnly});

  /// Asks to show the downloads' notification, where that takes asking.
  Future<void> askToNotify();
}

@immutable
sealed class DownloadEvent {
  const DownloadEvent(this.id);
  final String id;
}

final class DownloadWaiting extends DownloadEvent {
  const DownloadWaiting(super.id, {this.forWifi = false});
  final bool forWifi;
}

final class DownloadProgressed extends DownloadEvent {
  const DownloadProgressed(super.id, this.received, this.total);
  final int received;

  /// Null while the server did not say.
  final int? total;
}

/// The whole file is in its place.
final class DownloadFinished extends DownloadEvent {
  const DownloadFinished(super.id);
}

final class DownloadFailed extends DownloadEvent {
  const DownloadFailed(super.id, this.problem);
  final DownloadProblem problem;
}

/// The engine gave up on a server that does not answer. The download is
/// still wanted: it is to be asked for again.
final class DownloadInterrupted extends DownloadEvent {
  const DownloadInterrupted(super.id);
}

/// Paused from outside the app: the notification's button.
final class DownloadPaused extends DownloadEvent {
  const DownloadPaused(super.id);
}

/// Cancelled from outside the app: the notification's button.
final class DownloadCancelled extends DownloadEvent {
  const DownloadCancelled(super.id);
}

/// The problem an HTTP [status] means; null for one worth another try.
DownloadProblem? problemOfStatus(int status) => switch (status) {
  // 12.4 answers 400 when the item cannot be downloaded.
  400 || 401 || 403 => DownloadProblem.refused,
  404 || 410 => DownloadProblem.gone,
  >= 500 || 408 || 429 => null,
  _ => DownloadProblem.other,
};
