/// A speed in bits per second, as the server counts it. A type of its own
/// because mpv counts bytes per second: a plain int hides which one it is.
extension type const Bitrate(int bitsPerSecond) {
  /// How many times [other] fits in this one.
  double operator /(Bitrate other) => bitsPerSecond / other.bitsPerSecond;
}
