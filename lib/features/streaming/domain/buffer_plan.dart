import 'package:flutter/foundation.dart';

/// Bytes in a megabyte, for the budgets below.
const _mb = 1000 * 1000;

/// The memory a device can give to what a stream has loaded. Its limit is
/// in bytes because seconds alone are not one: 60 s of a 4K file are
/// 600 MB, of a song 2 MB.
@immutable
class BufferBudget {
  const BufferBudget({required this.aheadBytes, required this.behindBytes});

  /// 300 MB in all.
  static const desktop = BufferBudget(
    aheadBytes: 240 * _mb,
    behindBytes: 60 * _mb,
  );

  /// 100 MB: Android ends an app that takes much more.
  static const phone = BufferBudget(
    aheadBytes: 80 * _mb,
    behindBytes: 20 * _mb,
  );

  /// 64 MB: a TV has little memory, and the video's own frames in it.
  static const tv = BufferBudget(aheadBytes: 48 * _mb, behindBytes: 16 * _mb);

  /// As a phone's: a browser drops what goes over its own quota (about
  /// 100 to 150 MB of video), so a desktop's budget would not fit.
  static const browser = phone;

  /// What is still to play.
  final int aheadBytes;

  /// What was already played, kept for a jump back.
  final int behindBytes;
}

/// How much of a stream to keep loaded: [ahead], or what fits in [budget]
/// when that is less.
@immutable
class BufferPlan {
  const BufferPlan({
    required this.ahead,
    required this.budget,
    this.startAfter = Duration.zero,
  });

  /// How much to load past the position.
  final Duration ahead;

  /// How much to have loaded before playing; zero plays at once.
  final Duration startAfter;

  final BufferBudget budget;

  @override
  bool operator ==(Object other) =>
      other is BufferPlan &&
      other.ahead == ahead &&
      other.startAfter == startAfter &&
      other.budget == budget;

  @override
  int get hashCode => Object.hash(ahead, startAfter, budget);

  @override
  String toString() =>
      '${ahead.inSeconds} s ahead, at most ${budget.aheadBytes ~/ _mb} MB'
      '${startAfter == Duration.zero ? '' : ', after ${startAfter.inSeconds} s'}';
}
