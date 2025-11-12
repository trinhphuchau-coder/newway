import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:just_audio/just_audio.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/utils/file_type_helper.dart';

class PlaylistPlayerPage extends StatefulWidget {
    final List<String> filePaths;

    const PlaylistPlayerPage({
        super.key,
        required this.filePaths,
    });

    @override
    State<PlaylistPlayerPage> createState() => _PlaylistPlayerPageState();
}

class _PlaylistPlayerPageState extends State<PlaylistPlayerPage> {
    VideoPlayerController? _videoController;
    AudioPlayer? _audioPlayer;
    WebViewController? _webViewController;
    int _currentIndex = 0;
    FileMediaType? _currentFileType;
    Timer? _imageTimer;
    Timer? _audioTimer;
    Timer? _webTimer; //timer cho webview
    Duration _audioRemaining = Duration.zero;
    bool _isWebViewLoading = true;

    @override
    void initState() {
        super.initState();
        if (widget.filePaths.isNotEmpty) {
            _loadCurrentFile();
        }
    }

    Future<void> _loadCurrentFile() async {
        //dọn dẹp controller cũ
        await _cleanup();

        if (_currentIndex >= widget.filePaths.length) {
            _currentIndex = 0; //quay lại đầu danh sách
        }

        final filePath = widget.filePaths[_currentIndex];
        _currentFileType = FileTypeHelper.getFileType(filePath);

        // Khai báo biến file ở đây với nullable
        File? file;

        //chỉ kiểm tra file tồn tại nếu không phải url
        if (_currentFileType != FileMediaType.url) {
            file = File(filePath);  // Bỏ 'final', chỉ gán giá trị
            if (!file.existsSync()) {
                await _playNext();
                return;
            }
        }

        switch (_currentFileType) {
            case FileMediaType.video:
                if (file != null) {
                    await _playVideo(file);
                } else {
                    await _playNext();
                }
                break;
            case FileMediaType.image:
                await _playImage();
                break;
            case FileMediaType.audio:
                if (file != null) {
                    await _playAudio(file);
                } else {
                    await _playNext();
                }
                break;
            case FileMediaType.url:
                await _playWeb(filePath);
                break;
            default:
                await _playNext();
                break;
        }
    }

    Future<void> _playVideo(File file) async {
        try {
            _videoController = VideoPlayerController.file(file);
            await _videoController!.initialize();
            _videoController!.addListener(_onVideoTick);
            await _videoController!.play();
            if (mounted) setState(() {});
        } catch (e) {
            await _playNext();
        }
    }

    Future<void> _playImage() async {
        //hiển thị ảnh trong 5 giây
        if (mounted) setState(() {});

        _imageTimer?.cancel();
        _imageTimer = Timer(const Duration(seconds: 5), () {
            _playNext();
        });
    }

    Future<void> _playAudio(File file) async {
        try {
            _audioPlayer = AudioPlayer();
            await _audioPlayer!.setFilePath(file.path);

            //lấy duration của audio
            final duration = _audioPlayer!.duration?? Duration.zero;
            _audioRemaining = duration;

            //bắt đầu phát
            await _audioPlayer!.play();

            //bắt đầu timer để đếm ngược
            _audioTimer?.cancel();
            _audioTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
                if (mounted) {
                    setState(() {
                        if (_audioRemaining.inSeconds > 0) {
                            _audioRemaining = Duration(seconds: _audioRemaining.inSeconds - 1);
                        } else {
                            timer.cancel();
                            _playNext();
                        }
                    });
                }
            });

            //lắng nghe khi audio kết thúc
            _audioPlayer!.playerStateStream.listen((state) {
                if (state.processingState == ProcessingState.completed) {
                    _playNext();
                }
            });

            if (mounted) setState(() {});
        } catch (e) {
            await _playNext();
        }
    }

    Future<void> _playWeb(String url) async {
        try {
            //tạo webviewcontroller với các thiết lập ẩn thanh url
            _webViewController = WebViewController()
                ..setJavaScriptMode(JavaScriptMode.unrestricted)
                ..setNavigationDelegate(
                    NavigationDelegate(
                            onPageStarted: (String url) {
                                if (mounted) {
                                    setState(() {
                                        _isWebViewLoading = true;
                                    });
                                }
                            },
                            onPageFinished: (String url) {
                                if (mounted) {
                                    setState(() {
                                        _isWebViewLoading = false;
                                    });
                                }

                                //tự động chuyển trang sau một khoảng thời gian
                                _webTimer?.cancel();
                                _webTimer = Timer(const Duration(seconds: 10), () {
                                    _playNext();
                                });
                            },
                            onWebResourceError: (WebResourceError error) {
                                _playNext();
                            },
                        ),
                    )
                    ..loadRequest(Uri.parse(url));
                if (mounted) setState(() {});
        } catch (e) {
            await _playNext();
        }
    }

    void _onVideoTick() {
        final c = _videoController;
        if (c == null) return;
        if (c.value.isInitialized && !c.value.isPlaying && c.value.position >= c.value.duration) {
            _playNext();
        }
    }

    Future<void> _playNext() async {
        if (widget.filePaths.isEmpty) return;
        _currentIndex = (_currentIndex + 1) % widget.filePaths.length;
        await _loadCurrentFile();
    }

    Future<void> _cleanup() async {
        _imageTimer?.cancel();
        _audioTimer?.cancel();
        _webTimer?.cancel();

        _videoController?.removeListener(_onVideoTick);
        await _videoController?.pause();
        await _videoController?.dispose();
        _videoController = null;

        await _audioPlayer?.stop();
        await _audioPlayer?.dispose();
        _audioPlayer = null;

        _webViewController = null;
        _isWebViewLoading = true;
    }

    String _formatDuration(Duration duration) {
        final hours = duration.inHours;
        final minutes = duration.inMinutes.remainder(60);
        final seconds = duration.inSeconds.remainder(60);

        if (hours > 0) {
            return '${hours.toString().padLeft(2, '0')}:'
                    '${minutes.toString().padLeft(2, '0')}:'
                    '${seconds.toString().padLeft(2, '0')}';
        } else {
            return '${minutes.toString().padLeft(2, '0')}:'
                    '${seconds.toString().padLeft(2, '0')}';
        }
    }

    @override
    void dispose() {
        _cleanup();
        super.dispose();
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            backgroundColor: Colors.black,
            body: _buildContent(),
        );
    }

    Widget _buildContent() {
        switch (_currentFileType) {
            case FileMediaType.video:
                return _buildVideoPlayer();
            case FileMediaType.image:
                return _buildImageView();
            case FileMediaType.audio:
                return _buildAudioView();
            case FileMediaType.url:
                return _buildWebView();
            default:
                return const Center(
                    child: SizedBox(
                        width: 48,
                        height: 48,
                        child: CircularProgressIndicator(color: Colors.white),
                    ),
                );
        }
    }

    Widget _buildVideoPlayer() {
        final c = _videoController;
        if (c == null || !c.value.isInitialized) {
            return const Center(
                child: SizedBox(
                    width: 48,
                    height: 48,
                    child: CircularProgressIndicator(color: Colors.white),
                ),
            );
        }
        
        return Center(
            child: AspectRatio(
                aspectRatio: c.value.aspectRatio == 0 ? 16 / 9 : c.value.aspectRatio,
                child: VideoPlayer(c),
            ),
        );
    }

    Widget _buildImageView() {
        if (_currentIndex >= widget.filePaths.length) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.white),
            );
        }
        
        return Center(
            child: Image.file(
                File(widget.filePaths[_currentIndex]),
                fit: BoxFit.contain,
            ),
        );
    }

    Widget _buildAudioView() {
        return Center(
            child: Text(
                _formatDuration(_audioRemaining),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 72,
                    fontWeight: FontWeight.bold,
                    fontFeatures: [FontFeature.tabularFigures()], // Để số có độ rộng đồng đều
                ),
            ),
        );
    }

    Widget _buildWebView() {
        if (_webViewController == null) {
            return const Center(
                child: SizedBox(
                    width: 48,
                    height: 48,
                    child: CircularProgressIndicator(color: Colors.white),
                ),
            );
        }

        return Stack(
            children: [
                //webview hiển thị toàn màn hình, không có thanh url
                WebViewWidget(controller: _webViewController!),

                //loading indicator khi đang tải
                if (_isWebViewLoading)
                    const Center(
                        child: SizedBox(
                            width: 48,
                            height: 48,
                            child: CircularProgressIndicator(color: Colors.white),
                        ),
                    ),
            ],
        );
    }
}