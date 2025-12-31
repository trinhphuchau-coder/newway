import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:just_audio/just_audio.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../../../core/utils/file_type_helper.dart';
import '../../../data/models/media_with_duration.dart';
// import '../../../data/services/webview_preload_service.dart';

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
    int _currentIndex = 0;
    FileMediaType? _currentFileType;
    Timer? _imageTimer;
    Timer? _audioTimer;
    Timer? _webTimer; //timer cho webview
    Duration _audioRemaining = Duration.zero;
    bool _isWebViewLoading = true;
    bool _isAudioLoading = true;
    bool _isSwitching = false;

    //preload controllers cho media tiếp theo
    VideoPlayerController? _preloadedVideoController;
    AudioPlayer? _preloadedAudioPlayer;
    FileMediaType? _preloadedFileType;
    int _preloadedIndex = -1;
    ImageProvider? _preloadedImage;

    //preload url
    InAppWebViewController? _preloadedWebViewController;
    InAppWebViewController? _webViewController;
    String? _preloadedWebUrl;
    String? _preloadedWebCurrentUrl;
    bool _showPreloadedWeb = false;

    //hàm tìm index của media đang được phát hiện tại
    int _findCurrentMediaIndex() {
        if (widget.mediaList.isEmpty) return 0;

        final now = DateTime.now();
        final currentTimeInSeconds = now.hour * 3600 + now.minute * 60 + now.second;

        //tìm media đang phát (startAtNumber < curentTimeInSeconds < finishAtNumber)
        int index = 0;

        for (int i = 0; i < widget.mediaList.length; i++) {
            final media = widget.mediaList[i];
            if (media.startAtNumber != null) {
                if (media.startAtNumber! < currentTimeInSeconds && currentTimeInSeconds < media.finishAtNumber!) {
                    index = i;
                }
            }
        }

        return index;
    }

    @override
    void initState() {
        super.initState();
        if (widget.mediaList.isNotEmpty) {
            //tìm index của media đang phát hiện tại
            _currentIndex = _findCurrentMediaIndex();
            _loadCurrentFile();
            //preload media tiếp theo ngay sau khi load xong media hiện tại
            _preloadNextMedia();
        }
    }

    //thêm helper method để tính offset động
    Duration? _calculateDynamicOffset(MediaWithDuration media) {
        if (media.startAtNumber == null) {
            //fallback về startOffset cũ nếu không có startAtNumber
            return media.startOffset;
        }

        final now = DateTime.now();
        final currentTimeInSeconds = now.hour * 3600 + now.minute * 60 + now.second;
        final elapsedSeconds = currentTimeInSeconds - media.startAtNumber!;

        if (elapsedSeconds < 0) {
            return Duration.zero;
        }

        return Duration(seconds: elapsedSeconds);
    }

    //preload media tiếp theo trong background
    Future<void> _preloadNextMedia() async {
        if (widget.mediaList.isEmpty) return;

        final nextIndex = (_currentIndex + 1) % widget.mediaList.length;
        if (nextIndex == _preloadedIndex) return;

        final nextMedia = widget.mediaList[nextIndex];
        final nextFileType = FileTypeHelper.getFileType(
            nextMedia.filePath!,
            webUrl: nextMedia.webUrl,
        );

        //nếu là unknow -> bỏ qua
        if (nextFileType == FileMediaType.unknown) {
                _preloadedIndex = -1;
                _preloadedFileType = null;
                return;
            }

        //cleanup preload cũ nếu có
        await _cleanupPreload();

        _preloadedIndex = nextIndex;
        _preloadedFileType = nextFileType;

        print('[debug_preload] : nextmedia type: ${nextFileType}');
        try {
            switch (nextFileType) {
                case FileMediaType.video:
                    print('[debug_preload] : vào được case filemediatype.video');
                    final file = File(nextMedia.filePath!);
                    if (file.existsSync()) {
                        _preloadedVideoController = VideoPlayerController.file(file);
                        await _preloadedVideoController!.initialize();
                        //tính offset động ngay sau khi initialize
                        final dynamicOffset = _calculateDynamicOffset(nextMedia);
                        if (dynamicOffset != null && dynamicOffset.inSeconds > 0) {
                            final maxPosition = _preloadedVideoController!.value.duration; //đoạn này nên lấy duration từ nextmedia thay vì controller
                            final seekPosition = dynamicOffset < maxPosition
                                ? dynamicOffset
                                : maxPosition;
                            await _preloadedVideoController!.seekTo(seekPosition);
                        }
                        // print('✅ [Preload] Video đã sẵn sàng: index=$nextIndex');
                    }
                    break;
                case FileMediaType.audio:
                    print('[debug_preload] : vào được case filemediatype.audio');
                    final file = File(nextMedia.filePath!);
                    if (file.existsSync()) {
                        _preloadedAudioPlayer = AudioPlayer();
                        await _preloadedAudioPlayer!.setFilePath(file.path);
                        //tính offset động ngay sau khi setFilePath
                        final dynamicOffset = _calculateDynamicOffset(nextMedia);
                        if (dynamicOffset != null && dynamicOffset.inSeconds > 0) {
                            await _preloadedAudioPlayer!.seek(dynamicOffset);
                        }
                        // print('✅ [Preload] Audio đã sẵn sàng: index=$nextIndex');
                    }
                    break;
                case FileMediaType.image:
                    print('[debug_preload] : vào được case filemediatype.image');
                    final file = File(nextMedia.filePath!);
                    if (file.existsSync()) {
                        _preloadedImage = FileImage(file);
                        //preload image vào memory
                        final imageProvider = _preloadedImage as FileImage;
                        imageProvider.resolve(ImageConfiguration.empty);
                        // print('✅ [Preload] Image đã sẵn sàng: index=$nextIndex');
                    }
                    break;
                case FileMediaType.url:
                    if (nextMedia.webUrl != null) {
                        //tạo widget ẩn để preload
                        print('[debug_preload] : vào được case filemediatype.url');
                        _preloadWebViewUrl(nextMedia.webUrl!);
                    }
                    break;
                default:
                    break;
            } 
        } catch (e) {
            // print('⚠️ [Preload] Lỗi khi preload media $nextIndex: $e');
            _preloadedIndex = -1;
        }
    }

    void _preloadWebViewUrl(String url) {
        
        if (_preloadedWebUrl == url) return;
        //khoong dispose controller ngay đây - dọn sạch cũ trong _cleanupPreload()
        _preloadedWebUrl = url;
        _preloadedWebCurrentUrl = null;
        _showPreloadedWeb = false;
        if (mounted) setState(() {});
        
    }

    Future<void> _cleanupPreload() async {
        await _preloadedVideoController?.dispose();
        _preloadedVideoController = null;
        
        await _preloadedAudioPlayer?.dispose();
        _preloadedAudioPlayer = null;

               _preloadedImage = null;
        _preloadedFileType = null;

        // dispose preloaded webview controller and reset
        _preloadedWebViewController?.dispose();
        _preloadedWebViewController = null;
        _preloadedWebUrl = null;
        _preloadedWebCurrentUrl = null;
        _showPreloadedWeb = false;
    }

    Future<void> _loadCurrentFile() async {
        if (_isSwitching) return; //tránh gọi đồng thời
        _isSwitching = true;

        // kiểm tra preload có thật sự sẵn sàng không
        final hasPreloadedController =
            (_preloadedFileType == FileMediaType.video && _preloadedVideoController != null) ||
            (_preloadedFileType == FileMediaType.audio && _preloadedAudioPlayer != null) ||
            (_preloadedFileType == FileMediaType.image && _preloadedImage != null);

        if (_preloadedIndex == _currentIndex && hasPreloadedController) {
            final media = widget.mediaList[_currentIndex];
            _currentFileType = FileTypeHelper.getFileType(
                media.filePath!,
                webUrl: media.webUrl,
            );
            if (mounted) setState(() {});
    
            await _cleanup();
            _swapPreloadToCurrent();
            _isSwitching = false;
    
            _preloadNextMedia();
            return;
        } else if (_preloadedIndex == _currentIndex && !hasPreloadedController) {
            // đã đánh dấu preload nhưng controller không tồn tại => reset cờ để chạy luồng thường
            _preloadedIndex = -1;
            _preloadedFileType = null;
        }

        //dọn dẹp controller cũ
        await _cleanup();

        if (_currentIndex >= widget.mediaList.length) {
            _currentIndex = 0; //quay lại đầu danh sách
        }

        final media = widget.mediaList[_currentIndex];
        _currentFileType = FileTypeHelper.getFileType(
            media.filePath!,
            webUrl: media.webUrl,
            );

        //set loading state trước khi load
        _isAudioLoading = (_currentFileType == FileMediaType.audio);

        // Khai báo biến file và kiểm tra tồn tại nếu không phải url
        File? file = (_currentFileType != FileMediaType.url) ? File(media.filePath!) : null;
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
                await _playWeb(media.webUrl ?? media.filePath!, media.duration!.inSeconds);
                break;
            default:
                await _playNext();
                break;
        }
        _isSwitching = false;
        //preload media tiếp theo sau khi load xong
        _preloadNextMedia();
    }
    
    //swap preloaded controller thành curent controller
    void _swapPreloadToCurrent() {
        if (_preloadedIndex != _currentIndex) return;

        switch (_preloadedFileType) {
            case FileMediaType.video:
                if (_preloadedVideoController != null) {
                    _videoController = _preloadedVideoController;
                    _preloadedVideoController = null;
                    _videoController!.addListener(_onVideoTick);
                    _videoController!.play();
                    if (mounted) setState(() {});
                }
                break;
            case FileMediaType.audio:
                if (_preloadedAudioPlayer != null) {
                    _audioPlayer = _preloadedAudioPlayer;
                    _preloadedAudioPlayer = null;

                    final media = widget.mediaList[_currentIndex];
                    if (media.duration != null && media.duration != Duration.zero) {
                        final dynamicOffset = _calculateDynamicOffset(media);
                        if (dynamicOffset != null && dynamicOffset.inSeconds > 0) {
                            //tính thời gian còn lại sau khi offset
                            final remainingDuration = media.duration! - dynamicOffset;
                            if (remainingDuration.inSeconds > 0) {
                                _audioRemaining = remainingDuration;
                            } else {
                                //nếu đã hết thời gian, chuyển sang media tiếp theo
                                _audioRemaining = Duration.zero;
                                _playNext();
                                return;
                            }
                        } else {
                            _audioRemaining = media.duration!;
                        }

                        _isAudioLoading = false;
                        if (mounted) setState(() {});

                        _audioPlayer!.play();

                        //bắt đầu timer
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

                        _audioPlayer!.playerStateStream.listen((state) {
                            if (state.processingState == ProcessingState.completed) {
                                _playNext();
                            }
                        });
                    }
                }
                break;
            case FileMediaType.image:
                if (_preloadedImage != null) {
                    //image đã được preload, chỉ cần set state
                    if (mounted) setState(() {});

                    final media = widget.mediaList[_currentIndex];
                    _imageTimer?.cancel();
                    _imageTimer = Timer(Duration(seconds: media.duration!.inSeconds), () {
                        _playNext();
                    });
                }
                break;
            default:
                break;
        }
        _preloadedIndex = -1;
        _preloadedFileType = null;
    }

    

    Future<void> _playVideo(File file) async {
        try {
            _videoController = VideoPlayerController.file(file);
            await _videoController!.initialize();
            
            //tính offset ngay trước khi seek (sau khi initialize)
            final media = widget.mediaList[_currentIndex];
            final dynamicOffset = _calculateDynamicOffset(media);

            if (dynamicOffset != null && dynamicOffset.inSeconds > 0) {
                final maxPosition = _videoController!.value.duration;
                final seekPosition = dynamicOffset! < maxPosition
                    ? dynamicOffset
                    : maxPosition;
                await _videoController!.seekTo(seekPosition);
            }
            
            _videoController!.addListener(_onVideoTick);
            await _videoController!.play();
            if (mounted) setState(() {});
        } catch (e) {
            await _playNext();
        }
    }

    Future<void> _playImage(int duration) async {
        if (mounted) setState(() {});

        final media = widget.mediaList[_currentIndex];
        //tính offset động dựa trên thời gian hiện tại
        final dynamicOffset = _calculateDynamicOffset(media);

        int remainingSeconds = duration;
        if (dynamicOffset != null && dynamicOffset.inSeconds > 0) {
            //tính thời gian còn lại sau khi offset
            remainingSeconds = duration - dynamicOffset.inSeconds;
            if (remainingSeconds <= 0) {
                //nếu đã hết thời gian, chuyển sang media tiếp theo
                await _playNext();
                return;
            }
        }
        
        _imageTimer?.cancel();
        _imageTimer = Timer(Duration(seconds: remainingSeconds), () {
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
                final media = widget.mediaList[_currentIndex];
                
                //tính offset ngay trước khi seek (sau khi initialize)
                final dynamicOffset = _calculateDynamicOffset(media);
                if (dynamicOffset != null && dynamicOffset.inSeconds > 0) {
                    //tính lại duration còn lại sau khi seek
                    final remainingDuration = apiDuration - dynamicOffset;
                    if (remainingDuration.inSeconds > 0) {
                        _audioRemaining = remainingDuration;
                    } else {
                        //nếu đã hết thời gian, chuyển sang media tiếp theo
                        await _playNext();
                        _isSwitching = false;
                        return;
                    }
                } else {
                    _audioRemaining = apiDuration;
                }
                // _audioRemaining = apiDuration;
                _isAudioLoading = false;
                
                if (mounted) setState(() {});

                //set file path và seek đến vị trí offset
                await _audioPlayer!.setFilePath(file.path);
                if (dynamicOffset != null && dynamicOffset.inSeconds > 0) {
                    await _audioPlayer!.seek(dynamicOffset);
                }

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
            // print('[playlist]: loi la: $e');
            _isAudioLoading = false;
            if (mounted) setState(() {});
            await _playNext();
        }
    }

    Future<void> _playWeb(String url, int duration) async {
        try {
            final media = widget.mediaList[_currentIndex];
            //tính offset động dựa trên thời gian hiện tại
            final dynamicOffset = _calculateDynamicOffset(media);

            // nếu preloaded web đã load cùng URL => show trực tiếp (không tạo WebView mới)
            if (_preloadedWebCurrentUrl == url && _preloadedWebViewController != null) {
                _showPreloadedWeb = true;
                _webViewController = _preloadedWebViewController;
                // preloaded controller sẽ giữ nguyên; không dispose ở đây
                if (mounted) {
                    setState(() {
                        _isWebViewLoading = false;
                    });
                }
                // bắt timer cho remainingSeconds phía dưới như bình thường
            }

            int remainingSeconds = duration;

// Nếu chưa bật _showPreloadedWeb ở trên (chưa preload sẵn), thì widget sẽ tạo WebView mới
            if (!_showPreloadedWeb) {
                _webViewController = null;
                if (mounted) {
                    setState(() {
                        _isWebViewLoading = true;
                    });
                }
            }

            _webTimer?.cancel();
            _webTimer = Timer(Duration(seconds: remainingSeconds), () {
                _playNext();
            });

            if (mounted) setState(() {});
        } catch (e) {
            // print('[web][exception] $e');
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
        // print('[player] next from index=$_currentIndex type=$_currentFileType');
        if (widget.mediaList.isEmpty) return;

        //preload media tiếp theo trước khi cleanup
        final nextIndex = (_currentIndex + 1) % widget.mediaList.length;
        if (nextIndex != _preloadedIndex) {
            _preloadNextMedia();
        } 

        await _cleanup(); //đảm bảo cleanup xong trước
        _currentIndex = nextIndex;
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
        _cleanupPreload();
        super.dispose();
    }

    @override
    Widget build(BuildContext context) {
        // return Scaffold(
        //     backgroundColor: Colors.black,
        //     body: _buildContent(),
        // );
                return Scaffold(
            backgroundColor: Colors.black,
            // render main content + một InAppWebView ẩn dùng để preload
            body: Stack(
                children: [
                    _buildContent(),
                    // preloader webview (offstage) — sẽ được tạo khi _preloadedWebUrl != null
                    if (_preloadedWebUrl != null || _preloadedWebViewController != null)
                        Positioned.fill(
                            child: Offstage(
                                offstage: !_showPreloadedWeb,
                                child: InAppWebView(
                                    initialUrlRequest: _preloadedWebUrl != null
                                        ? URLRequest(url: WebUri(_preloadedWebUrl!))
                                        : null,
                                    initialSettings: InAppWebViewSettings(
                                        javaScriptEnabled: true,
                                        cacheEnabled: true,
                                    ),
                                    onWebViewCreated: (controller) {
                                        // lưu controller preload
                                        _preloadedWebViewController = controller;
                                        _preloadedWebCurrentUrl = _preloadedWebUrl;
                                        if (mounted) setState(() {});
                                    },
                                    onLoadStart: (controller, url) {
                                        _preloadedWebCurrentUrl = url?.toString();
                                    },
                                    onLoadStop: (controller, url) {
                                        // đánh dấu preload đã load xong
                                        _preloadedWebCurrentUrl = url?.toString();
                                        if (mounted) setState(() {});
                                    },
                                    onReceivedError: (controller, request, error) {
                                        // lỗi preload => dọn
                                        _preloadedWebCurrentUrl = null;
                                    },
                                ),
                            ),
                        ),
                ],
            ),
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

        final media = widget.mediaList[_currentIndex];

        //sử dụng preloaded image nếu có
        if (_preloadedImage != null && _preloadedIndex == _currentIndex) {
            return Center(
                child: Image(
                    image: _preloadedImage!,
                    fit: BoxFit.contain,
                ),
            );
        }
        
        return Center(
            child: Image.file(
                File(media.filePath!),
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
        final media = widget.mediaList[_currentIndex];
        final url = media.webUrl ?? media.filePath!;

        return Stack(
            children: [
                // Sử dụng InAppWebView thay vì WebViewWidget
                InAppWebView(
                    initialUrlRequest: URLRequest(url: WebUri(url)),
                    initialSettings: InAppWebViewSettings(
                        javaScriptEnabled: true,
                        cacheEnabled: true,
                    ),
                    onWebViewCreated: (controller) {
                        // Lưu controller khi được tạo
                        _webViewController = controller;
                        if (mounted) setState(() {});
                    },
                    onLoadStart: (controller, url) {
                        if (mounted) {
                            setState(() {
                                _isWebViewLoading = true;
                            });
                        }
                    },
                    onLoadStop: (controller, url) {
                        if (mounted) {
                            setState(() {
                                _isWebViewLoading = false;
                            });
                        }
                        // Tự động chuyển trang sau một khoảng thời gian
                        _webTimer?.cancel();
                        _webTimer = Timer(Duration(seconds: media.duration?.inSeconds ?? 10), () {
                            _playNext();
                        });
                    },
                    onReceivedError: (controller, request, error) {
                        // Xử lý lỗi
                        _playNext();
                    },
                ),

                // Loading indicator khi đang tải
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