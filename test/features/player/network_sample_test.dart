import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/features/player/data/mpv_native.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';

void main() {
  test("mpv's cache state: bytes per second become bits", () {
    final sample = networkSample(
      '{"cache-end":63.4,"reader-pts":3.4,"cache-duration":60.02,"eof":false,'
      '"underrun":false,"idle":false,"total-bytes":60000000,'
      '"fw-bytes":52900000,"raw-input-rate":1250000,"seekable-ranges":[]}',
    )!;
    expect(sample.speed, const Bitrate(10000000));
    expect(sample.ahead, const Duration(milliseconds: 60020));
    expect(sample.aheadBytes, 52900000);
    expect(sample.complete, isFalse);
  });

  test('loaded to the end', () {
    final sample = networkSample(
      '{"eof":true,"fw-bytes":10,"raw-input-rate":0}',
    )!;
    expect(sample.complete, isTrue);
    expect(sample.ahead, Duration.zero);
  });

  test('nothing open, or no speed known yet: nothing to tell', () {
    expect(networkSample(''), isNull);
    expect(networkSample('{"eof":false,"fw-bytes":0}'), isNull);
  });
}
