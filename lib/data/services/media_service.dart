import 'dart:async';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../../core/config/api_constant.dart';
import '../models/media_file_model.dart';

class MediaService {
    final String baseUrl;
    MediaService({String? baseUrl}) : baseUrl = baseUrl ?? ApiConstant.baseUrl;

    Future<List<MediaFileModel>> fetchMediaList()  async {
        //todo: gọi api thật
        final res = await http.get(Uri.parse('$baseUrl${ApiConstant.mediaList}'));
        if (res.statusCode >= 200 && res.statusCode < 300) {
            final data = jsonDecode(res.body) as List;
            return data.map((e) => MediaFileModel.fromJson(e)).toList();
        } else {
            throw Exception('Lỗi khi lấy danh sách media: ${res.statusCode}');
        }
    }
}