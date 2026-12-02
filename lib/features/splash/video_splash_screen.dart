import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

const splashBackground = Color(0xFF071D16);

/// The gold "ZankoSwap" signature video. The whole video plays on the first
/// launch; later launches only show its last part. A tap skips it.
class VideoSplash extends StatefulWidget {
  const VideoSplash({super.key, required this.onFinished});

  final VoidCallback onFinished;

  static const asset = 'assets/splash/zankoswap_splash.mp4';
  static const seenKey = 'video_splash_seen';
  static const shortStart = Duration(milliseconds: 3500);

  /// Where the video starts: from the beginning the first time only.
  static Duration startFor({required bool seenBefore}) =>
      seenBefore ? shortStart : Duration.zero;

  @override
  State<VideoSplash> createState() => _VideoSplashState();
}

class _VideoSplashState extends State<VideoSplash> {
  final _video = VideoPlayerController.asset(
    VideoSplash.asset,
    videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
  );
  Timer? _safety;
  bool _ready = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    // Never keep people waiting if the video cannot play.
    _safety = Timer(const Duration(seconds: 8), _finish);
    _start();
  }

  Future<void> _start() async {
    var seen = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      seen = prefs.getBool(VideoSplash.seenKey) == true;
      if (!seen) await prefs.setBool(VideoSplash.seenKey, true);
    } catch (_) {}
    try {
      await _video.initialize().timeout(const Duration(seconds: 3));
      // Browsers only autoplay muted videos.
      await _video.setVolume(0);
      await _video.seekTo(VideoSplash.startFor(seenBefore: seen));
      _video.addListener(_onTick);
      await _video.play();
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      _finish();
    }
  }

  void _onTick() {
    final value = _video.value;
    if (value.hasError) return _finish();
    if (value.isInitialized &&
        value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(milliseconds: 80)) {
      // Hold the finished signature for a moment before the app appears.
      Timer(const Duration(milliseconds: 400), _finish);
      _video.removeListener(_onTick);
    }
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    _safety?.cancel();
    widget.onFinished();
  }

  @override
  void dispose() {
    _safety?.cancel();
    _video.removeListener(_onTick);
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: ColoredBox(
        color: splashBackground,
        child: Center(
          child: AnimatedOpacity(
            opacity: _ready ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            child: _video.value.isInitialized
                ? AspectRatio(
                    aspectRatio: _video.value.aspectRatio,
                    child: VideoPlayer(_video),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
