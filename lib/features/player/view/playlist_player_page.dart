import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class PlaylistPlayerPage extends StatefulWidget {
    final List<String> videoPaths;

    const PlaylistPlayerPage({
        super.key,
        required this.videoPaths,
    });

    @override
    State<PlaylistPlayerPage> createState() => _PlaylistPlayerPageState();
}

class _PlaylistPlayerPageState extends State<PlaylistPlayerPage> {
    VideoPlayerController? _controller;
    int _currentIndex = 0;

    @override
    void initState() {
        super.initState();
        if (widget.videoPaths.isNotEmpty) {
            _initializeAndPlay(widget.videoPaths[_currentIndex]);
        }
    }

    Future<void> _initializeAndPlay(String filePath) async {
        await _controller?.pause();
        await _controller?.dispose();

        final file = File(filePath);
        if (!file.existsSync()) {
            //bỏ qua file này, phát file tiếp theo
            await _playNext();
            return;
        } 
        final controller = VideoPlayerController.file(file);
        _controller = controller;

        try {
            await controller.initialize();
        } catch (e) {
            //nếu initialize lỗi, bỏ qua
            await _playNext();
            return;
        }

        
        controller.addListener(_onVideoTick);
        controller.play();
        if (mounted) setState(() {});
    }

    void _onVideoTick() {
        final c = _controller;
        if (c == null) return;
        if (c.value.isInitialized && !c.value.isPlaying && c.value.position >= c.value.duration) {
            _playNext();
        }
    }

    Future<void> _playNext() async {
        if (widget.videoPaths.isEmpty) return;
        _currentIndex = (_currentIndex + 1) % widget.videoPaths.length;
        await _initializeAndPlay(widget.videoPaths[_currentIndex]);
    }

    @override
    void dispose() {
        _controller?.removeListener(_onVideoTick);
        _controller?.dispose();
        super.dispose();
    }

    @override
    Widget build(BuildContext context) {
        final c = _controller;
        return Scaffold(
            backgroundColor: Colors.black,
            body: Center(
                child: (c != null && c.value.isInitialized)
                ? AspectRatio(
                    aspectRatio: c.value.aspectRatio == 0 ? 16 / 9 : c.value.aspectRatio,
                    child: VideoPlayer(c),
                )
                : const SizedBox(
                    width: 48, height: 48, child: CircularProgressIndicator(),
                ),
            ),
            // floatingActionButton: (c != null && c.value.isInitialized)
            // ? FloatingActionButton(
            //     onPressed: () {
            //         if (c.value.isPlaying) {
            //             c.pause();
            //         } else {
            //             c.play();
            //         }
            //         setState(() {});
            //     },
            //     child: Icon(c.value.isPlaying? Icons.pause : Icons.play_arrow),
            // )
            // : null,
        );
    }
}