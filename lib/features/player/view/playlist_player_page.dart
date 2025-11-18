import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:just_audio/just_audio.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/utils/file_type_helper.dart';
import '../../../data/models/media_with_duration.dart';

class PlaylistPlayerPage extends StatefulWidget {
    final List<MediaWithDuration> mediaList;

    const PlaylistPlayerPage({
        super.key,
        required this.mediaList,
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
    bool _isAudioLoading = true;
    bool _isSwitching = false;

    @override
    void initState() {
        super.initState();
        if (widget.mediaList.isNotEmpty) {
            _loadCurrentFile();
        }
    }

    Future<void> _loadCurrentFile() async {
        if (_isSwitching) return; //tránh gọi đồng thời
        _isSwitching = true;
        //dọn dẹp controller cũ
        await _cleanup();

        if (_currentIndex >= widget.mediaList.length) {
            _currentIndex = 0; //quay lại đầu danh sách
        }

        final media = widget.mediaList[_currentIndex];
        _currentFileType = FileTypeHelper.getFileType(
            media.filePath,
            webUrl: media.webUrl,
            );

        //set loading state trước khi load
        _isAudioLoading = (_currentFileType == FileMediaType.audio);

        // Khai báo biến file và kiểm tra tồn tại nếu không phải url
        File? file = (_currentFileType != FileMediaType.url) ? File(media.filePath) : null;
        if (file != null && !file.existsSync()) {
            await _playNext();
            _isSwitching = false;
            return;
        }

        // Set state để hiển thị đúng UI ngay lập tức
        if (mounted) {
            setState(() {});
        }

        print('[filetype]: $_currentFileType');

        switch (_currentFileType) {
            case FileMediaType.video:
                await _playVideo(file!);
                break;
            case FileMediaType.image:
                await _playImage(media.duration!.inSeconds);
                break;
            case FileMediaType.audio:
                await _playAudio(file!, media.duration);
                break;
            case FileMediaType.url:
                await _playWeb(media.webUrl ?? media.filePath, media.duration!.inSeconds);
                break;
            default:
                await _playNext();
                break;
        }
        _isSwitching = false;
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

    Future<void> _playImage(int duration) async {
        //hiển thị ảnh trong 5 giây
        if (mounted) setState(() {});

        _imageTimer?.cancel();
        _imageTimer = Timer(Duration(seconds: duration), () {
            _playNext();
        });
    }

    Future<void> _playAudio(File file, Duration? apiDuration) async {
        try {
            _isAudioLoading = true; // Set loading state
            if (mounted) setState(() {});
            
            _audioPlayer = AudioPlayer();
            
            // Nếu có duration từ API, dùng luôn
            if (apiDuration != null && apiDuration != Duration.zero) {
                _audioRemaining = apiDuration;
                _isAudioLoading = false;
                
                if (mounted) setState(() {});

                print('[playlist]: audio duration từ API: $_audioRemaining');

                //set file path và phát (không cần đợi duration)
                await _audioPlayer!.setFilePath(file.path);
                _audioPlayer!.play();
            } else {
                _isAudioLoading = false;
                if (mounted) setState(() {});

                if (mounted) {
                    showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                            title: const Text("lỗi dữ liệu"),
                            content: Text(
                                "MediaId không có duration trong API.\n Không thể phát audio"
                            ),
                            actions: [
                                TextButton(
                                    child: const Text("Bỏ qua"),
                                    onPressed: () {
                                        Navigator.of(ctx).pop();
                                        _playNext();
                                    },
                                )
                            ],
                        ),
                    );
                }
                return;
            }

            // Bắt đầu timer để đếm ngược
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

            // Lắng nghe khi audio kết thúc
            _audioPlayer!.playerStateStream.listen((state) {
                if (state.processingState == ProcessingState.completed) {
                    _playNext();
                }
            });

            if (mounted) setState(() {});
        } catch (e) {
            print('[playlist]: loi la: $e');
            _isAudioLoading = false;
            if (mounted) setState(() {});
            await _playNext();
        }
    }

    Future<void> _playWeb(String url, int duration) async {
        try {
            print('[web] start load: $url');  // trước khi tạo controller
            //tạo webviewcontroller với các thiết lập ẩn thanh url
            _webViewController = WebViewController()
                ..setJavaScriptMode(JavaScriptMode.unrestricted)
                ..setNavigationDelegate(
                    NavigationDelegate(
                      onPageStarted: (String url) {
                        print('[web] onPageStarted: $url');
                          if (mounted) {
                              setState(() {
                                  _isWebViewLoading = true;
                              });
                          }
                      },
                      onPageFinished: (String url) {
                        print('[web] onPageFinished: $url');
                          if (mounted) {
                              setState(() {
                                  _isWebViewLoading = false;
                              });
                          }
                          //tự động chuyển trang sau một khoảng thời gian
                          _webTimer?.cancel();
                          _webTimer = Timer(Duration(seconds: duration), () {
                              _playNext();
                          });
                      },
                      onWebResourceError: (WebResourceError error) {
                            print('[web][error] code=${error.errorCode} '
                                    'type=${error.errorType} '
                                    'desc=${error.description} ');
                          _playNext();
                      },
                    ),
                  )
                ..loadRequest(Uri.parse(url));
                if (mounted) setState(() {});
        } catch (e) {
            print('[web][exception] $e');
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
        print('[player] next from index=$_currentIndex type=$_currentFileType');
        if (widget.mediaList.isEmpty) return;
        await _cleanup(); //đảm bảo cleanup xong trước
        _currentIndex = (_currentIndex + 1) % widget.mediaList.length;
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

        //reset audio state khi clean up
        _isAudioLoading = true;
        _audioRemaining = Duration.zero;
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
        if (_currentIndex >= widget.mediaList.length) {
            return const Center(
                child: CircularProgressIndicator(color: Colors.white),
            );
        }
        
        return Center(
            child: Image.file(
                File(widget.mediaList[_currentIndex].filePath),
                fit: BoxFit.contain,
            ),
        );
    }

    Widget _buildAudioView() {
        // Hiển thị loading nếu đang load duration
        if (_isAudioLoading && _audioRemaining == Duration.zero) {
            return const Center(
                child: SizedBox(
                    width: 48,
                    height: 48,
                    child: CircularProgressIndicator(color: Colors.white),
                ),
            );
        }

        //nếu đã có duration (dù đang loading hay không), hiển thị đồng hồ
        if (_audioRemaining != Duration.zero) {
            return Center(
                child: Text(
                    _formatDuration(_audioRemaining),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 72,
                        fontWeight: FontWeight.bold,
                        fontFeatures: [FontFeature.tabularFigures()],
                    ),
                ),
            );
        }

        //fallback: nếu vẫn chưa có gì, hiển thị loading
        return const Center(
            child: SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(color: Colors.white),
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