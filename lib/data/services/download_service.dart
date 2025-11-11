import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class DownLoadService {
    final Dio _dio = Dio();

    //callback: (received, total, percentage)
    Future<String> downloadFile({
        required String url,
        required String fileName,
        Function(int received, int total, double percentage)? onProgress,
    }) async {
        try {
            //Lấy thư mục cache
            final directory = await getApplicationCacheDirectory();
            final filePath = path.join(directory.path, fileName);

            //tạo file nếu chưa tồn tại
            final file = File(filePath);
            if (await file.exists()) {
                await file.delete(); //xóa file cũ nếu có
            }

            //Download với progress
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

    //download nhiều file từ zoneId
    Future<List<String>> downloadFilesFromZone({
        required String zoneId,
        Function(int current, int total, double percentage)? onProgress,
    }) async {
        //TODO: gọi api để lấy danh sách file cần download dựa trên zoneId
        //giả sử api trả về: GET /api/zones/{zoneId}/files
        //response: [{url: "...", fileName: "..."}, ...]

        //ví dụ mock data:
        final filesToDownload = [
            {'url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4', 'fileName': 'file1.mp4'},
            {'url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerMeltdowns.mp4', 'fileName': 'file2.mp4'},
            {'url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4', 'fileName': 'file3.mp4'},
            {'url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyrides.mp4', 'fileName': 'file4.mp4'},
        ];

        final downloadedPaths = <String>[];
        final totalFiles = filesToDownload.length;

        for (int i = 0; i < filesToDownload.length; i++) {
            final file = filesToDownload[i];
            final filePath = await downloadFile(
                url: file['url']!,
                fileName: file['fileName']!,
                onProgress: (received, total, filePercentage) {
                    //tính tổng progress của tất cả file
                    final overallPercentage = ((i + (filePercentage / 100)) / totalFiles) * 100;
                    if (onProgress != null) {
                        onProgress(i + 1, totalFiles, overallPercentage);
                    }
                },
            );
            downloadedPaths.add(filePath);
        }
        
        return downloadedPaths;
    }
}