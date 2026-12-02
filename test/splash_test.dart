import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zankoswap/features/splash/video_splash_screen.dart';

void main() {
  test('first launch plays the whole video, later launches only the end', () {
    expect(VideoSplash.startFor(seenBefore: false), Duration.zero);
    expect(VideoSplash.startFor(seenBefore: true), VideoSplash.shortStart);
  });

  testWidgets('opens the app even when the video cannot play', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(home: VideoSplash(onFinished: () => finished = true)),
    );
    // There is no video player in widget tests, so the splash gives up.
    for (var i = 0; i < 90 && !finished; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finished, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a tap skips the splash', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var finished = 0;
    await tester.pumpWidget(
      MaterialApp(home: VideoSplash(onFinished: () => finished++)),
    );
    await tester.tap(find.byType(VideoSplash));
    expect(finished, 1);
    // Finishing again (e.g. the safety timer) must not open the app twice.
    await tester.pump(const Duration(seconds: 9));
    expect(finished, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
