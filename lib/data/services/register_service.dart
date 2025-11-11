import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/register_response_model.dart';

class RegisterService {
    final String endpoint;
    RegisterService({this.endpoint = 'https://newway.com/register'}); //đây là url mẫu thôi, sau này có api rồi thì thay thế nó

    //keys lưu cache
    static const _kIdKey = 'reg_id';
    static const _kCodeKey = 'reg_code';
    static const _kZoneIdKey = 'reg_zoneId';
    
    Future<RegisterResponseModel> register({
        required String code,
        required Map<String, dynamic> deviceMeta,
    }) async {

        //SAU KHI CÓ API SẼ DÙNG KHỐI CODE NÀY
        // final uri = Uri.parse(endpoint);
        // final body = {
        //     'code': code,
        //     ...deviceMeta,
        // };

        // final response = await http.post(
        //     uri,
        //     headers: {'Content-Type': 'application/json'},
        //     body: jsonEncode(body),
        // );
        
        // if (response.statusCode >= 200 && response.statusCode < 300) {
        //     final jsonData = jsonDecode(response.body) as Map<String, dynamic>;
        //     final model = RegisterResponseModel.fromJson(jsonData);
        //     await _cacheRegister(model);
        //     return model;
        // } else {
        //     throw Exception('Đăng ký thất bại: ${response.statusCode}');
        // }

        //giả lập api: chờ 800ms rồi trả về dữ liệu cứng
        await Future.delayed(const Duration(milliseconds: 800));
        return RegisterResponseModel(
            id: '1',
            code: code,
            zoneId: '1',
        );
    }
    //mock api, Lưu vào shared_preferences
        Future<RegisterResponseModel> registerMock({
            required String code,
            required Map<String, dynamic> deviceMeta,
        }) async {
            await Future.delayed(const Duration(milliseconds: 500));
            final model = RegisterResponseModel(id: '1', code: code, zoneId: '1');
            await _cacheRegister(model);
            return model;
        }

        Future<void> _cacheRegister(RegisterResponseModel m) async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_kIdKey, m.id);
            await prefs.setString(_kCodeKey, m.code);
            await prefs.setString(_kZoneIdKey, m.zoneId);
        }

        Future<RegisterResponseModel?> getCachedRegister() async {
            final prefs = await SharedPreferences.getInstance();
            final id = prefs.getString(_kIdKey);
            final code = prefs.getString(_kCodeKey);
            final zoneId = prefs.getString(_kZoneIdKey);
            if (id == null || code == null || zoneId == null) return null;
            return RegisterResponseModel(id: id, code: code, zoneId: zoneId);
        }

        Future<String?> getCachedZoneId() async {
            final prefs = await SharedPreferences.getInstance();
            return prefs.getString(_kZoneIdKey);
        }

        Future<void> clearCachedRegister() async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove(_kIdKey);
            await prefs.remove(_kCodeKey);
            await prefs.remove(_kZoneIdKey);
        }
}