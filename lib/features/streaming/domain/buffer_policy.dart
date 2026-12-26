import 'bitrate.dart';
import 'buffer_plan.dart';
import 'network_estimate.dart';

/// Decides how much of a stream to keep loaded: the less the network has to
/// spare over the stream's bitrate, the more, to ride out its slow moments.
class BufferPolicy {
  const BufferPolicy(this.budget);

  final BufferBudget budget;

  /// Not known how the network does: enough for a short drop.
  static const _unknown = Duration(minutes: 2);

  /// Longer than any film: what fits in the budget decides.
  static const _allThatFits = Duration(hours: 12);

  /// [stream]: the bitrate of what is about to play. Without it or
  /// [network], the same plan for every stream.
  BufferPlan planFor({Bitrate? stream, NetworkEstimate? network}) {
    if (stream == null || stream.bitsPerSecond <= 0 || network == null) {
      return _plan(_unknown);
    }
    return switch (network.measured / stream) {
      >= 4 => _plan(const Duration(minutes: 1)),
      >= 2 => _plan(const Duration(minutes: 2)),
      >= 1.3 => _plan(
        const Duration(minutes: 5),
        startAfter: const Duration(seconds: 5),
      ),
      _ => _plan(_allThatFits, startAfter: const Duration(seconds: 10)),
    };
  }

  BufferPlan _plan(Duration ahead, {Duration startAfter = Duration.zero}) =>
      BufferPlan(ahead: ahead, startAfter: startAfter, budget: budget);
}
