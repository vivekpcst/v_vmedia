import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:v_media/models/video_item.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

class VideoPlayerView extends ConsumerStatefulWidget {
  final VideoItem? video; // local file
  final String? networkUrl; // remote URL
  final String? networkTitle;

  const VideoPlayerView({
    super.key,
    this.video,
    this.networkUrl,
    this.networkTitle,
  }) : assert(video != null || networkUrl != null);

  // Named constructor for network videos
  const VideoPlayerView.network({
    super.key,
    required String url,
    required String title,
  }) : video = null,
       networkUrl = url,
       networkTitle = title;

  @override
  ConsumerState<VideoPlayerView> createState() => _VideoPlayerViewState();
}

class _VideoPlayerViewState extends ConsumerState<VideoPlayerView> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Force landscape
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
    ]);
    _init();
  }

  Future<void> _init() async {
    try {
      final file = await widget.video?.file;
      if (file == null) {
        setState(() {
          _error = 'Could not read video file';
          _loading = false;
        });
        return;
      }

      final videoController = VideoPlayerController.file(file);
      await videoController.initialize();

      final chewieController = ChewieController(
        videoPlayerController: videoController,
        autoPlay: true,
        looping: false,
        showControls: true,
        allowFullScreen: true,
        allowMuting: true,
        aspectRatio: videoController.value.aspectRatio,
        errorBuilder: (context, errorMessage) => Center(
          child: Text(
            errorMessage,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );

      // Sync state with provider
      videoController.addListener(() {
        // final v = videoController.value;
        // final notifier = ref.read(videoPlaybackProvider.notifier);
        // notifier.setPlaying(v.isPlaying);
        // notifier.setPosition(v.position);
        // if (v.duration > Duration.zero) {
        //   notifier.setDuration(v.duration);
        // }
      });

      if (!mounted) return;
      setState(() {
        _videoController = videoController;
        _chewieController = chewieController;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _videoController?.dispose();
    // Restore orientation
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.5),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          widget.video?.title ?? "",
          style: const TextStyle(color: Colors.white, fontSize: 15),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Center(
        child: _loading
            ? const CircularProgressIndicator()
            : _error != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              )
            : AspectRatio(
                aspectRatio: _videoController!.value.aspectRatio,
                child: Chewie(controller: _chewieController!),
              ),
      ),
    );
  }
}
