import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../routes/app_routes.dart';
import '../../../core/utils/device_info.dart';

class RegisterPage extends StatefulWidget {
    const RegisterPage({super.key});

    @override
    State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
    final TextEditingController _textController = TextEditingController();

    void _handleSubmit() async {
        FocusScope.of(context).unfocus();
        final inputValue = _textController.text;

        if (inputValue.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Vui lòng nhập code!')),
            );
            return;
        }

        //lấy thông tin thiết bị
        final meta = await DeviceInfoHelper.fetchDeviceMeta();

        //gọi api
        // final service = RegisterService();
        // try {
        //     final res = await service.register(
        //         code: inputValue,
        //         deviceMeta: meta.toJson(),
        //     );

        //     if (res.statusCode >= 200 && res.statusCode < 300) {
        //         ScaffoldMessenger.of(context).showSnackBar(
        //             const SnackBar(content: Text('Đăng ký thành công')),
        //         );
        //         //TODO: điều hướng nếu cần
        //     } else {
        //         ScaffoldMessenger.of(context).showSnackBar(
        //             SnackBar(content: Text('Đăng ký thất bại: ${res.statusCode}')),
        //         );
        //     }
        // } catch (e) {
        //     ScaffoldMessenger.of(context).showSnackBar(
        //         SnackBar(content: Text('Lỗi kết nối: $e')),
        //     );
        // }

        //show lên các giá trị của thiết bị đã lấy được
        final msg = [
            'Code: $inputValue',
            'IP: ${meta.ipAddress ?? '-'}',
            'MAC LAN: ${meta.macAddressLan ?? '-'}',
            'MAC WiFi/BSSID: ${meta.macAddressWifi ?? '-'}',
            'OS: ${meta.versionOs}',
        ].join('\n');

        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg),
            duration: const Duration(seconds: 6)),
        );

        //điều hướng sang media list
        // Navigator.of(context).pushReplacementNamed(AppRoutes.mediaList);
    }

    @override
    void dispose() {
        _textController.dispose();
        super.dispose();
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            appBar: AppBar(title: const Text('Newway Register')),
            body: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusScope.of(context).unfocus(),
                child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                            TextField(
                                controller: _textController,
                                decoration: const InputDecoration(
                                        labelText: 'Nhập code',
                                        hintText: 'Vui lòng nhập code vào đây',
                                        border: OutlineInputBorder(),
                                ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton(
                                onPressed: _handleSubmit,
                                style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.textWhite,
                                ),
                                child: const Text('Submit'),
                            ),
                        ],
                    ),
                ),
            ),
        );
    }
}