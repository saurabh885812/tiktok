import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'helpers/video_cache_helper.dart';

class VideoPost extends StatefulWidget {
  final String url;
  final bool active;
  final String username;
  final String caption;
  final String music;
  final VideoPlayerController? controller;

  const VideoPost({
    super.key,
    required this.url,
    required this.active,
    required this.username,
    required this.caption,
    required this.music,
    this.controller,
  });

  @override
  State<VideoPost> createState() => _VideoPostState();
}

class _VideoPostState extends State<VideoPost>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  VideoPlayerController? _controller;
  YoutubePlayerController? _ytController;
  bool _initialized = false;
  bool _isPaused = false;
  bool _liked = false;

  late AnimationController _heartController;
  bool _showHeart = false;
  bool get isYouTube => widget.url.contains("youtube.com") || widget.url.contains("youtu.be");

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _initController();
  }

  String fixYouTubeUrl(String url) {
    if (url.contains("shorts/")) {
      final id = url.split("shorts/").last;
      return "https://www.youtube.com/watch?v=$id";
    }
    return url;
  }


  Future<void> _initController() async {
    if (isYouTube) {
      final fixedUrl = fixYouTubeUrl(widget.url);
      final videoId = YoutubePlayer.convertUrlToId(widget.url);
      if (videoId != null) {
        _ytController = YoutubePlayerController(
          initialVideoId: videoId,
          flags: const YoutubePlayerFlags(
            autoPlay: true,
            loop: true,
            mute: false,
          ),
        );
        setState(() => _initialized = true);
      }
      return;
    }

    if (widget.controller != null) {
      _controller = widget.controller;
      setState(() => _initialized = _controller!.value.isInitialized);
      _updatePlayback();
      return;
    }

    final safeUrl = widget.url.startsWith("http://")
        ? widget.url.replaceFirst("http://", "https://")
        : widget.url;

    try {
      final File file = await VideoCacheHelper.getCachedVideo(safeUrl);
      final controller = VideoPlayerController.file(file)..setLooping(true);
      await controller.initialize();
      if (mounted) {
        setState(() {
          _controller = controller;
          _initialized = true;
        });
        _updatePlayback();
      }
    } catch (e) {
      debugPrint("Video init error: $e");
    }
  }

  void _updatePlayback() {
    if (!_initialized) return;
    if (isYouTube) {
      if (widget.active) {
        _ytController?.play();
      } else {
        _ytController?.pause();
      }
    } else if (_controller != null) {
      if (widget.active && !_isPaused) {
        _controller!.play();
      } else {
        _controller!.pause();
      }
    }
  }

  @override
  void didUpdateWidget(covariant VideoPost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _updatePlayback();
    }
  }

  @override
  void dispose() {
    _heartController.dispose();
    if (isYouTube) {
      _ytController?.dispose();
    } else if (widget.controller == null) {
      _controller?.dispose();
    }
    super.dispose();
  }

  void _togglePlayPause() {
    if (!_initialized) return;

    if (isYouTube) {
      if (_ytController!.value.isPlaying) {
        _ytController!.pause();
      } else {
        _ytController!.play();
      }
    } else if (_controller != null) {
      setState(() {
        _isPaused = !_isPaused;
        _isPaused ? _controller!.pause() : _controller!.play();
      });
    }
  }

  void _onDoubleTap() {
    setState(() {
      _liked = true;
      _showHeart = true;
    });
    _heartController.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _showHeart = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return VisibilityDetector(
      key: ValueKey(widget.url),
      onVisibilityChanged: (_) => _updatePlayback(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!_initialized)
            const Center(child: CircularProgressIndicator(color: Colors.white))
          else if (isYouTube && _ytController != null)
            YoutubePlayer(
              controller: _ytController!,
              showVideoProgressIndicator: true,
            )
          else if (_controller != null)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              ),

          // Tap layers
          GestureDetector(
            onTap: _togglePlayPause,
            onDoubleTap: _onDoubleTap,
            behavior: HitTestBehavior.opaque,
            child: Container(color: Colors.transparent),
          ),

          // Pause/play overlay (only for mp4 videos)
          if (!isYouTube && _isPaused && widget.active)
            const Center(
              child: Icon(Icons.play_arrow_rounded,
                  size: 86, color: Colors.white70),
            ),

          // Heart animation
          FadeTransition(
            opacity: _heartController.drive(CurveTween(curve: Curves.easeOut)),
            child: const Center(
              child: Icon(Icons.favorite, size: 120, color: Colors.white),
            ),
          ),

          // Captions + right actions (same as before)
          _BottomCaption(
            username: widget.username,
            caption: widget.caption,
            music: widget.music,
          ),

          Positioned(
            right: 12,
            bottom: 110,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _CircleIconButton(icon: Icons.account_circle, onPressed: () {}),
                const SizedBox(height: 18),
                _ActionButton(
                  icon: _liked ? Icons.favorite : Icons.favorite_border,
                  label: _liked ? '1' : '0',
                  color: _liked ? Colors.pinkAccent : Colors.white,
                  onPressed: () => setState(() => _liked = !_liked),
                ),
                const SizedBox(height: 18),
                _ActionButton(icon: Icons.comment, label: '12', onPressed: () {}),
                const SizedBox(height: 18),
                _ActionButton(icon: Icons.share, label: 'Share', onPressed: () {}),
                const SizedBox(height: 18),
                _ActionButton(icon: Icons.more_horiz, label: '', onPressed: () {}),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomCaption extends StatelessWidget {
  final String username;
  final String caption;
  final String music;

  const _BottomCaption({
    required this.username,
    required this.caption,
    required this.music,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 12,
      right: 80,
      bottom: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(username,
              style:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Text(caption, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.music_note, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Expanded(child: Text(music, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _CircleIconButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white24,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Icon(icon, size: 32, color: Colors.white),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IconButton(
            onPressed: onPressed,
            icon: Icon(icon, color: color ?? Colors.white, size: 30)),
        if (label.isNotEmpty)
          Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
