import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/input_kind.dart';
import '../../../core/platform.dart';
import '../../../core/tizen.dart';
import '../domain/bitrate.dart';
import '../domain/buffer_plan.dart';
import '../domain/buffer_policy.dart';

/// The memory this device gives to a stream. A TV first: it is Android or
/// a browser too.
final bufferBudgetProvider = Provider<BufferBudget>((ref) {
  if (ref.watch(televisionProvider) || ref.watch(tizenTvProvider) != null) {
    return BufferBudget.tv;
  }
  if (onWeb) return BufferBudget.browser;
  return onAndroid ? BufferBudget.phone : BufferBudget.desktop;
});

final streamingAdvisorProvider = Provider<StreamingAdvisor>(
  (ref) => StreamingAdvisor(BufferPolicy(ref.watch(bufferBudgetProvider))),
);

/// Where the player asks how to stream: it knows none of the rules, and the
/// rules know nothing of it. Nothing measures the network yet (R2 in
/// docs/PLAN.md), so the policy plans without an estimate.
class StreamingAdvisor {
  const StreamingAdvisor(this._buffer);

  final BufferPolicy _buffer;

  /// How much to keep loaded of a stream of this [bitrate] (null: not
  /// known, e.g. a transcode).
  BufferPlan bufferFor(Bitrate? bitrate) => _buffer.planFor(stream: bitrate);
}
