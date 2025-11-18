import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/register_response_model.dart';

class RegisterService {
    final String endpoint;
    RegisterService({required this.endpoint});

    //keys lưu cache
    static const _kIdKey = 'reg_id';
    static const _kCodeKey = 'reg_code';
    static const _kZoneIdKey = 'reg_zoneId';
    static const _kTokenKey = 'reg_token';
    
    Future<RegisterResponseModel> register({
        required String code,
        required Map<String, dynamic> deviceMeta,
    }) async {

        //SAU KHI CÓ API SẼ DÙNG KHỐI CODE NÀY
        final uri = Uri.parse(endpoint);
        final body = {
            'code': code,
            ...deviceMeta,
        };

        try {
            final response = await http.post(
                uri,
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode(body),
            );

            //debug
            print('register api response status: ${response.statusCode}');
            print('register api response body: ${response.body}');
        
            if (response.statusCode >= 200 && response.statusCode < 300) {
                final jsonData = jsonDecode(response.body) as Map<String, dynamic>;

                //check success field
                if (jsonData.containsKey('success') && jsonData['success'] == true) {
                    final model = RegisterResponseModel.fromJson(jsonData);
                    await _cacheRegister(model);
                    return model;
                } else {
                    throw Exception('Đăng ký thất bại: API trả về success = false');
                }
                
            } else {
                //Lấy error message từ response nếu có
                String errorMessage = 'Đăng ký thất bại: ${response.statusCode}';
                try {
                    final errorData = jsonDecode(response.body);
                    if (errorData is Map && errorData.containsKey('message')) {
                        // errorMessage = errorData['message'] as String; //dòng này lấy message từ response về
                        errorMessage = 'Đăng ký thất bại: ${response.statusCode} - ${errorData['message']}';
                    }
                } catch (_) {
                    errorMessage = 'Đăng ký thất bại: ${response.statusCode}\n${response.body}';
                }
                throw Exception(errorMessage);
            }
        } catch (e) {
            if (e is Exception) {
                rethrow;
            }
            throw Exception('Lỗi kết nối: $e');
        }
        
    }

    Future<void> _cacheRegister(RegisterResponseModel m) async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kIdKey, m.id);
        await prefs.setString(_kCodeKey, m.code);
        if (m.zoneId != null && m.zoneId!.isNotEmpty) {
            await prefs.setString(_kZoneIdKey, m.zoneId!);
        } else {
            await prefs.remove(_kZoneIdKey);
        }
        //lưu token
        if (m.token != null && m.token!.isNotEmpty) {
            await prefs.setString(_kTokenKey, m.token!);
        } else {
            await prefs.remove(_kTokenKey);
        }
    }

    Future<RegisterResponseModel?> getCachedRegister() async {
        final prefs = await SharedPreferences.getInstance();
        final id = prefs.getString(_kIdKey);
        final code = prefs.getString(_kCodeKey);
        final zoneId = prefs.getString(_kZoneIdKey);
        final token = prefs.getString(_kTokenKey);
        if (id == null || code == null) return null;
        return RegisterResponseModel(id: id, code: code, zoneId: zoneId, token: token);
    }

    Future<String?> getCachedZoneId() async {
        final prefs = await SharedPreferences.getInstance();
        return prefs.getString(_kZoneIdKey);
    }

    Future<String?> getCachedToken() async {
        final prefs = await SharedPreferences.getInstance();
        return prefs.getString(_kTokenKey);
    }

    Future<void> clearCachedRegister() async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_kIdKey);
        await prefs.remove(_kCodeKey);
        await prefs.remove(_kZoneIdKey);
        await prefs.remove(_kTokenKey);
    }
}