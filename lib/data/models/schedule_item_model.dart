class ScheduleItemModel {
    final int mediaId;
    final String name;
    final String startAt;
    final String finishAt;
    final int startAtNumber;
    final int finishAtNumber;
    final double? duration;
    final bool fullPlay;
    final String categoryId;
    final String url;
    final String? path;

    ScheduleItemModel({
        required this.mediaId,
        required this.name,
        required this.startAt,
        required this.finishAt,
        required this.startAtNumber,
        required this.finishAtNumber,
        this.duration,
        required this.fullPlay,
        required this.categoryId,
        required this.url,
        this.path,
    });

    factory ScheduleItemModel.fromJson(Map<String, dynamic> json) {
        return ScheduleItemModel(
            mediaId: json['mediaId'] as int,
            name: json['name'] as String? ?? '',
            startAt: json['startAt'] as String? ?? '',
            finishAt: json['finishAt'] as String? ?? '',
            startAtNumber: json['startAtNumber'] as int? ?? 0,
            finishAtNumber: json['finishAtNumber'] as int? ?? 0,
            duration: json['duration'] != null ? (json['duration'] as num).toDouble() : null,
            fullPlay: json['fullPlay'] as bool? ?? true,
            categoryId: json['categoryId']?.toString() ?? '',
            url: json['url'] as String? ?? '',
            path: json['path'] as String?,
        );
    }
}