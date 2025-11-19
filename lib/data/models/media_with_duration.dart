class MediaWithDuration {
    final String filePath;
    final Duration? duration;
    final String? originalUrl;
    final String? webUrl;
    final Duration? startOffset;

    MediaWithDuration({
        required this.filePath,
        this.duration,
        this.originalUrl,
        this.webUrl,
        this.startOffset,
    });
}