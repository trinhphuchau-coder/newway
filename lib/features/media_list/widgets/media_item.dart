import 'package:flutter/material.dart';
import '../../../data/models/media_file_model.dart';
import '../../../core/utils/helpers.dart';

IconData _iconOf(MediaType type) {
    switch (type) {
        case MediaType.audio:
            return Icons.audiotrack;
        case MediaType.video:
            return Icons.videocam;
        case MediaType.image:
            return Icons.image;
        default:
            return Icons.insert_drive_file;
    }
}

class MediaItem extends StatelessWidget {
    final MediaFileModel media;
    final VoidCallback? onTap;

    const MediaItem({super.key, required this.media, this.onTap});

    @override
    Widget build(BuildContext context) {
        return ListTile(
            leading: Icon(_iconOf(media.type)),
            title: Text(media.name),
            subtitle: Text([
                media.type.name,
                if (media.duration != null) formatDuration(media.duration),
            ].where((e) => e.isNotEmpty).join(' • ')),
            onTap: onTap,
            trailing: const Icon(Icons.chevron_right),
        );
    }
}