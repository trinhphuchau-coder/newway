import '../../../data/models/media_file_model.dart';
import '../../../data/services/media_service.dart';

class MediaListController {
    final MediaService _service;
    MediaListController({MediaService? service}) : _service = service ?? MediaService();

    Future<List<MediaFileModel>> getMediaList() {
        return _service.fetchMediaList();
    }
}