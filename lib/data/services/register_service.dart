import 'dart:convert';
import 'package:http/http.dart' as http;

class RegisterService {
    final String endpoint;
    RegisterService({this.endpoint = 'https://newway.com/register'}); //đây là url mẫu thôi, sau này có api rồi thì thay thế nó
    
    Future<http.Response> register({
        required String code,
        required Map<String, dynamic> deviceMeta,
    }) async {
        final uri = Uri.parse(endpoint);
        final body = {
            'code': code,
            ...deviceMeta,
        };
        return await http.post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
        );
    }
}