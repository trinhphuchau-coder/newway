import 'dart:io';

enum FileMediaType { video, image, audio, url, unknown }

class FileTypeHelper {
    static FileMediaType getFileType(String filePath) {
        final lower = filePath.toLowerCase().trim();

        //kiểm tra nếu là URL
        if (lower.startsWith('http://') || lower.startsWith('https://')) {
            return FileMediaType.url;
        }

        if (lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.m4v') ||
        lower.endsWith('.avi') ||
        lower.endsWith('.mkv')) {
            return FileMediaType.video;
        } else if (lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp')) {
            return FileMediaType.image;
        } else if (lower.endsWith('.mp3') ||
        lower.endsWith('.wav') ||
        lower.endsWith('.aac') ||
        lower.endsWith('.m4a') ||
        lower.endsWith('.ogg')) {
            return FileMediaType.audio;
        }
        return FileMediaType.unknown;
    }
}