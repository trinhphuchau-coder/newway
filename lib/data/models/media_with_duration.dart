class MediaWithDuration {
    final String filePath;
    final Duration? duration;
    final String? originalUrl;
    final String? webUrl;

    MediaWithDuration({
        required this.filePath,
        this.duration,
        this.originalUrl,
        this.webUrl,
    });
}