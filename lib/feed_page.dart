import 'package:flutter/material.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'data/videos.dart';
import 'video_post.dart';
import 'managers/video_feed_manager.dart';

class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  final PageController _pageController = PageController();
  late VideoFeedManager _manager;
  int _current = 0;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    VisibilityDetectorController.instance.updateInterval =
    const Duration(milliseconds: 120);

    // 🔥 Change buffer size here
    _manager = VideoFeedManager(demoVideos, buffer: 2);

    _manager.preloadAround(0).then((_) {
      if (mounted) {
        setState(() => _ready = true);
      }
    });
  }


  @override
  void dispose() {
    _pageController.dispose();
    _manager.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) async {
    setState(() => _current = index);
    await _manager.preloadAround(index);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      // ✅ show loader while first video is preloading
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return Stack(
      children: [
        PageView.builder(
          scrollDirection: Axis.vertical,
          controller: _pageController,
          onPageChanged: _onPageChanged,
          itemCount: demoVideos.length,
          itemBuilder: (ctx, i) {
            final controller = _manager.getController(i);
            return VideoPost(
              key: ValueKey('post_$i'),
              url: demoVideos[i],
              active: _current == i,
              username: 'Saurabh Username',
              caption: 'Sample video #${i + 1} • Flutter demo',
              music: 'Original • Flutter Beats',
              controller: controller, // ✅ use preloaded controller
            );
          },
        ),
        const _TopUI(),
      ],
    );
  }
}

class _TopUI extends StatelessWidget {
  const _TopUI();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        height: kToolbarHeight + 32,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.black54, Colors.transparent],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
      ),
    );
  }
}
