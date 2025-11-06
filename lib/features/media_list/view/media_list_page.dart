import 'package:flutter/material.dart';
import '../../../core/widgets/custom_loading.dart';
import '../../media_list/controller/media_list_controller.dart';
import '../../../data/models/media_file_model.dart';
import '../widgets/media_item.dart';

class MediaListPage extends StatefulWidget {
    const MediaListPage({super.key});

    @override
    State<MediaListPage> createState() => _MediaListPageState();
}

class _MediaListPageState extends State<MediaListPage> {
    final _controller = MediaListController();
    late Future<List<MediaFileModel>> _future;

    @override
    void initState() {
        super.initState();
        _future = _controller.getMediaList();
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            appBar: AppBar(
                title: const Text('Media List'),
            ),
            body: FutureBuilder<List<MediaFileModel>>(
                future: _future,
                builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                        return const CustomLoading(message: 'Đang tải dữ liệu ...');
                    }
                    if (snapshot.hasError) {
                        return Center(
                            child: Text('Lỗi: ${snapshot.error}'),
                        );
                    }
                    final items = snapshot.data ?? [];
                    if (items.isEmpty) {
                        return const Center(child: Text('Không có dữ liệu'));
                    }
                    return ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                            final media = items[index];
                            return MediaItem(
                                media: media,
                                onTap: () {
                                    //TODO: điều hướng qua trang chi tiết / player
                                },
                            );
                        },
                    );
                },
            ),
        );
    }
}