class MediaWithDuration {
    final String? filePath;
    final Duration? duration;
    final String? originalUrl;
    final String? webUrl;
    final Duration? startOffset; //giữ lại để backward compatible
    final int? startAtNumber; 
    final int? finishAtNumber;

    MediaWithDuration({
        this.filePath,
        this.duration,
        this.originalUrl,
        this.webUrl,
        this.startOffset,
        this.startAtNumber,
        this.finishAtNumber
    });

}