import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lighthouse/core/input_kind.dart';
import 'package:lighthouse/core/tizen.dart';
import 'package:lighthouse/features/streaming/application/streaming_advisor.dart';
import 'package:lighthouse/features/streaming/domain/bitrate.dart';
import 'package:lighthouse/features/streaming/domain/buffer_plan.dart';

import '../../support/fakes.dart';

void main() {
  BufferPlan planOn({bool television = false, TizenTv? tizen}) =>
      ProviderContainer.test(
        overrides: [
          televisionProvider.overrideWithValue(television),
          tizenTvProvider.overrideWithValue(tizen),
        ],
      ).read(streamingAdvisorProvider).bufferFor(const Bitrate(8000000));

  test("a desktop's budget (the tests run on Linux)", () {
    expect(planOn().budget, BufferBudget.desktop);
  });

  test("a TV's own, Android TV or Samsung", () {
    expect(planOn(television: true).budget, BufferBudget.tv);
    expect(planOn(tizen: FakeTizenTv()).budget, BufferBudget.tv);
  });

  test('two minutes ahead while nothing measures the network', () {
    expect(planOn().ahead, const Duration(minutes: 2));
  });
}
