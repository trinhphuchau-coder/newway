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

        //ví dụ mock data - có thể thêm URL để test
        final filesToDownload = [
            {'url': 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQf6hi8NtHmiE5QnTYez_yCKvV0I7sSUyi2eA&s', 'fileName': 'file1.png'},
            {'url': 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerMeltdowns.mp4', 'fileName': 'file2.mp4'},
            {'url': 'https://e1.pngegg.com/pngimages/724/564/png-clipart-doraemon-doraemon.png', 'fileName': 'file3.png'},
            // Thêm URL để test WebView (không cần fileName cho URL)
            {'url': 'https://urekamedia.com', 'fileName': null},  // URL sẽ không được download
        ];

        final downloadedPaths = <String>[];
        final totalFiles = filesToDownload.length;
        int downloadedCount = 0;  // Đếm số file đã xử lý (download hoặc URL)

        for (int i = 0; i < filesToDownload.length; i++) {
            final file = filesToDownload[i];
            final url = file['url']!;
            final fileName = file['fileName'];

            // Kiểm tra nếu là URL (bắt đầu bằng http:// hoặc https://) và không có fileName
            // Hoặc có thể kiểm tra nếu fileName null hoặc rỗng
            final isUrl = url.toLowerCase().startsWith('http://') || 
                         url.toLowerCase().startsWith('https://');

            if (isUrl && (fileName == null || fileName.isEmpty)) {
                // Đây là URL website, không download, thêm trực tiếp vào danh sách
                downloadedPaths.add(url);
                downloadedCount++;

                // Cập nhật progress (giả sử URL load nhanh, tính như đã xong 100%)
                if (onProgress != null) {
                    final overallPercentage = ((downloadedCount) / totalFiles) * 100;
                    onProgress(downloadedCount, totalFiles, overallPercentage);
                }
            } else {
                // Đây là file cần download
                try {
                    final filePath = await downloadFile(
                        url: url,
                        fileName: fileName ?? 'file_$i',
                        onProgress: (received, total, filePercentage) {
                            //tính tổng progress của tất cả file
                            // Progress = (số file đã xong + progress của file hiện tại) / tổng số file
                            final fileProgress = filePercentage / 100;
                            final overallPercentage = ((downloadedCount + fileProgress) / totalFiles) * 100;
                            if (onProgress != null) {
                                onProgress(downloadedCount + 1, totalFiles, overallPercentage);
                            }
                        },
                    );
                    downloadedPaths.add(filePath);
                    downloadedCount++;
                } catch (e) {
                    // Nếu download lỗi, có thể bỏ qua hoặc log lỗi
                    print('Lỗi khi download file: $e');
                    // Có thể bỏ qua file lỗi hoặc thêm URL gốc vào danh sách
                    // downloadedPaths.add(url); // Uncomment nếu muốn thêm URL gốc khi download lỗi
                }
            }
        }

        return downloadedPaths;
    }
}