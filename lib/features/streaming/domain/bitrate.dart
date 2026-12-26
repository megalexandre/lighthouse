/// A speed in bits per second, as the server counts it. A type of its own
/// because mpv counts bytes per second: a plain int hides which one it is.
extension type const Bitrate(int bitsPerSecond) {
  const Bitrate.bytes(int perSecond) : this(perSecond * 8);

  /// How many times [other] fits in this one.
  double operator /(Bitrate other) => bitsPerSecond / other.bitsPerSecond;

  /// For the log: "94.3 Mbps".
  String get megabits => '${(bitsPerSecond / 1000000).toStringAsFixed(1)} Mbps';
}
