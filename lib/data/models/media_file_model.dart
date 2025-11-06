enum MediaType { audio, video, image, unknown }

MediaType mediaTypeFromString(String? s) {
    switch ((s ?? '').toLowerCase()) {
        case 'audio':
            return MediaType.audio;
        case 'video':
            return MediaType.video;
        case 'image':
            return MediaType.image;
        default:
            return MediaType.unknown;
    }
}

class MediaFileModel {
    final String id;
    final String name;
    final String url;
    final MediaType type;
    final Duration? duration; //cho audio/video
    final String? thumbnail; //cho video/image

    MediaFileModel({
        required this.id,
        required this.name,
        required this.url,
        required this.type,
        this.duration,
        this.thumbnail,
    });

    factory MediaFileModel.fromJson(Map<String, dynamic> json) {
        return MediaFileModel(
            id: json['id']?.toString() ?? '',
            name: json['name'] ?? '',
            url: json['url'] ?? '',
            type: mediaTypeFromString(json['type']),
            duration: json['duration'] != null
                ? Duration(seconds: (json['duration'] as num).toInt()) : null,
            thumbnail: json['thumbnail'],
        );
    }

    Map<String, dynamic> toJson() => {
        'id' : id,
        'name': name,
        'url': url,
        'type': type.name,
        'duration': duration?.inSeconds,
        'thumbnail': thumbnail,
    };
}