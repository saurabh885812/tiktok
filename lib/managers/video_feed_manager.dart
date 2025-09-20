import 'dart:io';
import 'package:video_player/video_player.dart';
import '../helpers/video_cache_helper.dart';

class VideoFeedManager {
  final List<String> urls;
  final Map<int, VideoPlayerController> _controllers = {};
  final int buffer; // how many ahead/behind to keep

  VideoFeedManager(this.urls, {this.buffer = 1});

  bool _isYouTube(String url) {
    return url.contains("youtube.com") || url.contains("youtu.be");
  }

  Future<void> preloadAround(int index) async {
    // Dispose far controllers (only for mp4 controllers)
    _controllers.keys
        .where((i) => (i - index).abs() > buffer)
        .toList()
        .forEach((i) {
      _controllers[i]?.dispose();
      _controllers.remove(i);
    });

    // Preload current ± buffer (only if not YouTube)
    for (int i = index - buffer; i <= index + buffer; i++) {
      if (i < 0 || i >= urls.length) continue;
      if (_isYouTube(urls[i])) continue; // ✅ skip YouTube videos

      if (!_controllers.containsKey(i)) {
        try {
          final safeUrl = urls[i].startsWith("http://")
              ? urls[i].replaceFirst("http://", "https://")
              : urls[i];

          File file = await VideoCacheHelper.getCachedVideo(safeUrl);
          final controller = VideoPlayerController.file(file)
            ..setLooping(true);
          await controller.initialize();
          _controllers[i] = controller;
        } catch (e) {
          print("Preload error at $i: $e");
        }
      }
    }
  }

  VideoPlayerController? getController(int index) {
    return _controllers[index];
  }

  void dispose() {
    for (var c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
  }
}
