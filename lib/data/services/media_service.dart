import 'dart:async';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
import '../../core/config/api_constant.dart';
import '../models/media_file_model.dart';

class MediaService {
    final String baseUrl;
    MediaService({String? baseUrl}) : baseUrl = baseUrl ?? ApiConstant.baseUrl;

    Future<List<MediaFileModel>> fetchMediaList()  async {
        //todo: gọi api thật
        //final res = await http.get(Uri.parse('$baseUrl${ApiConstant.mediaList}'));
        //final data = jsonDecode(res.body) as List;
        //return data.map((e) => MediaFileModel.fromJson(e)).toList();

        //mock data tạm thời
        await Future.delayed(const Duration(milliseconds: 500));
        return [
            MediaFileModel(
                id: '1',
                name: 'Relaxing Piano',
                url: 'https://example.com/audio1.mp3',
                type: MediaType.audio,
                duration: const Duration(minutes: 3, seconds: 12)
            ),
            MediaFileModel(
                id: '2',
                name: 'Travel Vlog',
                url: 'https://example.com/video1.mp4',
                type: MediaType.video,
                duration: const Duration(minutes: 8, seconds: 5),
                thumbnail: 'https://example.com/thumb1.jpg',
            ),
            MediaFileModel(
                id: '3',
                name: 'Beautiful Sunset',
                url: 'https://example.com/image1.png',
                type: MediaType.image,
                thumbnail: 'https://example.com/image1.png',
            ),
        ];
    }
}