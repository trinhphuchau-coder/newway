
enum FileMediaType { video, image, audio, url, unknown }

class FileTypeHelper {
    static FileMediaType getFileType(String filePath, {String? webUrl}) { //dùng static để gọi hàm không cần tạo object
        if (webUrl != null && webUrl.trim().isNotEmpty) {
            return FileMediaType.url;
        }
        final lower = filePath.toLowerCase().trim();

        if (lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.m4v') ||
        lower.endsWith('.avi') ||
        lower.endsWith('.mkv')) {
            return FileMediaType.video;
        } else if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.gift') ||
        lower.endsWith('.webp')) {
            return FileMediaType.image;
        } else if (lower.endsWith('.mp3') ||
        lower.endsWith('.mpeg') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.aac') ||
        lower.endsWith('.m4a') ) {
            return FileMediaType.audio;
        }
        return FileMediaType.unknown;
    }
}