/* import 'dart:developer';

import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pip/pip.dart';
import 'package:mo7spa/core/services/audio_controller/audio_cubit.dart';
import 'package:mo7spa/shared/widgets/image_handler.dart';
import 'package:video_player/video_player.dart';

import 'package:audio_service/audio_service.dart';

class VideoPlayerWidget extends StatefulWidget {
  const VideoPlayerWidget({
    super.key,
    required this.image,
    this.title,
    this.artist,
  });

  final String image;
  final String? title;
  final String? artist;

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget>
    with WidgetsBindingObserver {
  final _pip = Pip();
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _isPlayerInitialized = false;

  // Audio service handler for media notifications

  // GlobalKey to get video widget size and position
  final GlobalKey _videoPlayerKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // preparePip();
  }

  // Initialize Audio Service for media notifications

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        // _pip.start();
        break;
      case AppLifecycleState.resumed:
        _pip.stop();
        break;
      default:
        break;
    }
    super.didChangeAppLifecycleState(state);
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _chewieController?.dispose();

    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _initializePlayer(String url) async {
    try {
      await _videoController?.dispose();
      _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
      await _videoController!.initialize();

      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: true,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        aspectRatio: _videoController!.value.aspectRatio,
      );

      // Setup media notification
      await _setupMediaNotification(url);

      // Listen to video controller changes
      _videoController!.addListener(_onVideoControllerChange);

      if (mounted) {
        setState(() {
          _isPlayerInitialized = true;
        });
      }
    } catch (e) {
      log('Video player initialization error: $e', name: 'VideoPlayerWidget');
    }
  }

  // Setup media notification with video metadata
  Future<void> _setupMediaNotification(String url) async {
    try {
      final mediaItem = MediaItem(
        id: url,
        album: "Video Player",
        title: widget.title ?? "Video",
        artist: widget.artist ?? "Unknown",
        duration: _videoController?.value.duration,
        artUri: Uri.parse(widget.image),
        extras: {'isVideo': true, 'url': url},
      );

      await AudioCubit.get(context).audioHandler?.updateMediaItem(mediaItem);

      await AudioCubit.get(
        context,
      ).audioHandler?.setVideoController(_videoController!);
    } catch (e) {
      log('Media notification setup error: $e', name: 'MediaNotification');
    }
  }

  // Handle video controller state changes
  void _onVideoControllerChange() {
    if (_videoController != null &&
        AudioCubit.get(context).audioHandler != null) {
      final isPlaying = _videoController!.value.isPlaying;
      final position = _videoController!.value.position;

      // Update playback state in notification
      AudioCubit.get(context).audioHandler?.updatePlaybackState(
        isPlaying: isPlaying,
        position: position,
      );
    }
  }

  void preparePip() async {
    final pipSupported = await _pip.isSupported();
    log('PiP supported: $pipSupported', name: 'pip');

    if (pipSupported) {
      try {
        final RenderBox? box =
            _videoPlayerKey.currentContext?.findRenderObject() as RenderBox?;
        if (box == null) {
          log('Video player RenderBox is null', name: 'pip');
          return;
        }
        final Offset position = box.localToGlobal(Offset(0, 300));
        final Size size = box.size;

        log('Video player position: $position, size: $size', name: 'pip');

        await _pip.setup(
          PipOptions(
            autoEnterEnabled: true,
            aspectRatioX: size.width.toInt(),
            aspectRatioY: size.height.toInt(),
            sourceRectHintLeft: position.dx.toInt(),
            sourceRectHintTop: position.dy.toInt() + 300,
            sourceRectHintRight: (position.dx + size.width).toInt(),
            sourceRectHintBottom: (position.dy + size.height).toInt() + 300,
          ),
        );
      } catch (e) {
        log('Error starting PiP: $e', name: 'pip');
      }
    } else {
      log(
        'PiP not supported or player not initialized, skipping PiP start',
        name: 'pip',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: _videoPlayerKey,
      child: _chewieController != null
          ? Chewie(controller: _chewieController!)
          : ImageHandler(imageUrl: widget.image),
    );
  }
}

// Audio handler class for managing media notifications
class VideoAudioHandler extends BaseAudioHandler {
  VideoPlayerController? _videoController;

  Future<void> setVideoController(VideoPlayerController controller) async {
    _videoController = controller;
  }

  @override
  Future<void> updateMediaItem(MediaItem mediaItem) async {
    this.mediaItem.add(mediaItem);
  }

  Future<void> updatePlaybackState({
    required bool isPlaying,
    required Duration position,
  }) async {
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.rewind,
          if (isPlaying) MediaControl.pause else MediaControl.play,
          MediaControl.fastForward,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: AudioProcessingState.ready,
        playing: isPlaying,
        updatePosition: position,
        bufferedPosition: position,
        speed: 1.0,
      ),
    );
  }

  @override
  Future<void> play() async {
    await _videoController?.play();
  }

  @override
  Future<void> pause() async {
    await _videoController?.pause();
  }

  @override
  Future<void> seek(Duration position) async {
    await _videoController?.seekTo(position);
  }

  @override
  Future<void> rewind() async {
    final currentPosition = _videoController?.value.position ?? Duration.zero;
    final newPosition = currentPosition - const Duration(seconds: 10);
    await _videoController?.seekTo(
      newPosition > Duration.zero ? newPosition : Duration.zero,
    );
  }

  @override
  Future<void> fastForward() async {
    final currentPosition = _videoController?.value.position ?? Duration.zero;
    final duration = _videoController?.value.duration ?? Duration.zero;
    final newPosition = currentPosition + const Duration(seconds: 10);
    await _videoController?.seekTo(
      newPosition < duration ? newPosition : duration,
    );
  }

  @override
  Future<void> stop() async {
    await _videoController?.pause();
    await _videoController?.seekTo(Duration.zero);
    super.stop();
  }
}
 */
