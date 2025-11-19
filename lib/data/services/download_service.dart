import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/config/api_constant.dart';
import '../models/media_with_duration.dart';
import '../models/schedule_item_model.dart';

class DownLoadService {
  final Dio _dio = Dio();
  final String baseUrl;

  DownLoadService({String? baseUrl}) : baseUrl = baseUrl ?? ApiConstant.baseUrl;

  static const _kTokenKey = 'reg_token';

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kTokenKey);
  }

  String _replaceLocalhost(String url) {
    try {
      final baseUri = Uri.parse(baseUrl);
      final serverHost = baseUri.host;
      final serverPort = baseUri.hasPort ? baseUri.port : 80;
      final uri = Uri.parse(url);

      if (uri.host == 'localhost' || uri.host == '127.0.0.1') {
        return uri.replace(host: serverHost, port: serverPort).toString();
      }
      return url;
    } catch (e) {
      print('⚠️ [Download] Lỗi khi fix localhost URL: $e');
      return url;
    }
  }

  Future<String> downloadFile({
    required String url,
    required String fileName,
    Function(int received, int total, double percentage)? onProgress,
  }) async {
    try {
      final directory = await getApplicationCacheDirectory();
      final filePath = path.join(directory.path, fileName);
      final file = File(filePath);

      if (await file.exists()) {
        await file.delete();
      }

      await _dio.download(
        url,
        filePath,
        onReceiveProgress: (received, total) {
          if (total != -1 && onProgress != null) {
            final percentage = (received / total) * 100;
            onProgress(received, total, percentage);
          }
        },
      );

      return filePath;
    } catch (e) {
      throw Exception('Lỗi khi download file: $e');
    }
  }

  Future<List<MediaWithDuration>> downloadFilesFromZone({
    String? zoneId,
    Function(int current, int total, double percentage)? onProgress,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token không tồn tại. Vui lòng đăng ký lại!');
      }

      final apiUrl = '$baseUrl${ApiConstant.getSchedule}';
      final response = await _dio.get(
        apiUrl,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      print('Get Schedule API Response Status: ${response.statusCode}');
      print('Get Schedule API Response Body: ${response.data}');

      if (response.statusCode! < 200 || response.statusCode! >= 300) {
        throw Exception('Lỗi khi gọi API: ${response.statusCode}');
      }

      final responseData = response.data;
      if (responseData is! Map ||
          responseData['success'] != true ||
          responseData['data'] is! Map) {
        throw Exception('API trả về dữ liệu không hợp lệ');
      }

      final data = responseData['data'] as Map<String, dynamic>;

      // Parse scheduleOnDay
      final scheduleItems = (data['scheduleOnDay'] as List? ?? [])
          .map((item) => ScheduleItemModel.fromJson(item as Map<String, dynamic>))
          .toList();

      // Parse media caches
      final mediaUrls = (data['mediaCahes'] as List? ?? [])
          .whereType<String>()
          .map(_replaceLocalhost)
          .toList();

      // Step 1: download and cache all media files
      final cacheMap = <String, String>{}; // remote -> local path (or remote if download fails)
      for (int i = 0; i < mediaUrls.length; i++) {
        final remoteUrl = mediaUrls[i];
        final fixedUrl = _replaceLocalhost(remoteUrl);

        String localPath;
        try {
          localPath = await downloadFile(
            url: fixedUrl,
            fileName: _buildFileName(fixedUrl, i),
            onProgress: (received, total, filePercentage) {
              if (onProgress != null) {
                final fileProgress = total <= 0 ? 0 : received / total;
                final overall = ((i + fileProgress) / mediaUrls.length) * 100;
                onProgress(i + 1, mediaUrls.length, overall);
              }
            },
          );
        } catch (e) {
          print('Lỗi khi download file $fixedUrl: $e');
          localPath = fixedUrl; // fallback: play directly from remote URL
        }

        cacheMap[fixedUrl] = localPath;
      }

      // Step 2: tìm media đang phát theo thời gian hiện tại và tính offset
      // final playlist = <MediaWithDuration>[];
      final now = DateTime.now();
      final currentTimeInSeconds = now.hour * 3600 + now.minute * 60 + now.second;

      ScheduleItemModel? currentPlayingItem;
      Duration? startOffset;

      for (final item in scheduleItems) {
        if (item.startAtNumber <= currentTimeInSeconds &&
          currentTimeInSeconds < item.finishAtNumber) {
            currentPlayingItem = item;
            //tính offset: theo thời gian đã trôi qua từ khi bắt đầu media
            final elapsedSeconds = currentTimeInSeconds - item.startAtNumber;
            startOffset = Duration(seconds: elapsedSeconds);
            // print('🎯 [Schedule] Tìm thấy media đang phát: ${item.name}');
            // print('   Thời gian hiện tại: ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}');
            // print('   StartAt: ${item.startAt} (${item.startAtNumber}s)');
            // print('   FinishAt: ${item.finishAt} (${item.finishAtNumber}s)');
            // print('   Offset: ${elapsedSeconds}s');
            break;
          }
      }

      //step 3: build playlist following schedule order
      final playlist = <MediaWithDuration>[];

      //nếu tìm thấy media đang phát, đưa nó lên đầu playlist với startOffset
      if (currentPlayingItem != null) {
        final duration = currentPlayingItem.duration != null
          ? Duration(milliseconds: (currentPlayingItem.duration! * 1000).round()) : null;
          
        if (currentPlayingItem.url.trim().isNotEmpty) {
          final webUrl = _replaceLocalhost(currentPlayingItem.url);
          playlist.add(
            MediaWithDuration(
              filePath: webUrl,
              originalUrl: webUrl,
              webUrl: webUrl,
              duration: duration,
              startOffset: startOffset, //thêm offset để đồng bộ
            ),
          );
        } else if (currentPlayingItem.path != null && currentPlayingItem.path!.trim().isNotEmpty) {
          final fixedPath = _replaceLocalhost(currentPlayingItem.path!);
          final localPath = cacheMap[fixedPath] ?? fixedPath;

          playlist.add(
            MediaWithDuration(
              filePath: localPath,
              originalUrl: fixedPath,
              duration: duration,
              startOffset: startOffset,
            ),
          );
        }
      }

      //thêm các media còn lại theo thứ tự schedule
      for (final item in scheduleItems) {
        //bỏ qua media đã thêm ở trên
        if (currentPlayingItem != null && item.mediaId == currentPlayingItem.mediaId) {
          continue;
        }

        final duration = item.duration != null
          ? Duration(milliseconds: (item.duration! * 1000).round())
          : null;

        if (item.url.trim().isNotEmpty) {
          final webUrl = _replaceLocalhost(item.url);
          playlist.add(
            MediaWithDuration(
              filePath: webUrl,
              originalUrl: webUrl,
              webUrl: webUrl,
              duration: duration,
              //không có offset cho các media khác
            ),
          );
          continue;
        }

        if (item.path != null && item.path!.trim().isNotEmpty) {
          final fixedPath = _replaceLocalhost(item.path!);
          final localPath = cacheMap[fixedPath] ?? fixedPath;

          playlist.add(
            MediaWithDuration(
              filePath: localPath,
              originalUrl: fixedPath,
              duration: duration,
              //không có offset cho các media khác
            ),
          );
        }
      }

      return playlist;
    } catch (e) {
      print('Lỗi khi gọi API get-schedule: $e');
      throw Exception('Lỗi khi lấy danh sách media: $e');
    }
  }

  String _buildFileName(String url, int index) {
    try {
      final uri = Uri.parse(url);
      if (uri.pathSegments.isNotEmpty) {
        final last = uri.pathSegments.last;
        if (last.contains('.')) return last;
      }
    } catch (_) {}
    return 'file_$index';
  }
}