import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:testapp/core/config/api_constant.dart';
import '../../../core/theme/app_colors.dart';
import '../../../routes/app_routes.dart';
import '../../../core/utils/device_info.dart';
import '../../../data/services/register_service.dart';
import '../../../data/services/download_service.dart';
import '../../../core/widgets/loading_screen.dart';


class RegisterPage extends StatefulWidget {
    const RegisterPage({super.key});

    @override
    State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
    final TextEditingController _textController = TextEditingController();
    String _appVersion = '1.0.0';
    bool _isLoading = false;

    @override
    void initState() {
        super.initState();
        _loadAppVersion();
        _restoreCachedRegistration();
    }

    Future<void> _loadAppVersion() async {
        final packageInfo = await PackageInfo.fromPlatform();
        setState(() {
            _appVersion = packageInfo.version;
        });
    }

    Future<void> _restoreCachedRegistration() async {
        final cached = await RegisterService(endpoint: '${ApiConstant.baseUrl}${ApiConstant.register}').getCachedRegister();
        if (cached == null) return;

        //điền sẵn text field (nếu muốn hiển thị cho người dùng)
        _textController.text = cached.code;

        //gọi lại api register để xin token/zone mới -> tự động trigger _handleSubmit() nhưng nhớ set flag tránh lặp vô hạn
        if (!_isLoading) {
            _handleSubmit();
        }
    }

    void _handleSubmit() async {
        FocusScope.of(context).unfocus();
        final inputValue = _textController.text;

        if (inputValue.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Vui lòng nhập code!')),
            );
            return;
        }

        setState(() {
            _isLoading = true;
        });

        //các biến để điều khiển dialog và cập nhật progress
        double dialogProgress = 0.0;
        String dialogMessage = 'Đang tải file...';
        void Function(void Function())? dialogSetState;

        try {
            // print('🔵 [Register] Bắt đầu đăng ký...');
            //lấy thông tin thiết bị
            final meta = await DeviceInfoHelper.fetchDeviceMeta();

            //gọi api để check code (hiện tại đang trả mock từ registerservice)
            final service = RegisterService(endpoint: '${ApiConstant.baseUrl}${ApiConstant.register}');
            final registerResponse = await service.register(
                code: inputValue,
                deviceMeta: meta.toJson(),
            );

            // print('✅ [Register] Đăng ký thành công! Token: ${registerResponse.token != null ? "CÓ" : "KHÔNG CÓ"}');

            //nếu code hợp lệ, bắt đầu download files
            if (registerResponse.token != null && registerResponse.token!.isNotEmpty) {
                // print('🔵 [Register] Mở dialog loading...');
                //mở dialog 1 lần, giữ tham chiếu setState nội bộ để cập nhật progress
                if (mounted) {
                    //không await để không chặn luồng tải, dialog sẽ đóng bằng Navigator
                    //lưu ý: builder được gọi ngay, nên gán được dialogSetState
                    showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) {
                            return StatefulBuilder(
                                builder: (context, setStateDialog) {
                                    dialogSetState = setStateDialog;
                                    return LoadingScreen(
                                        progress: dialogProgress,
                                        message: dialogMessage,
                                    );
                                },
                            );
                        },
                    );
                }

                //tải các file theo zoneId và cập nhật progress trực tiếp vào dialog
                // print('🔵 [Register] Bắt đầu download files...');
                final downloadService = DownLoadService();
                final mediaList = await downloadService.downloadFilesFromZone(
                    zoneId: registerResponse.zoneId,
                    onProgress: (current, total, percentage) {
                        //cập nhật state của dialog, không pop/show lại
                        dialogSetState?.call(() {
                            dialogProgress = percentage;
                            // dialogMessage = 'Đang tải file $current/$total...'; //hiển thị dạng đã tải/tổng số lượng
                            dialogMessage = 'Đang tải ${percentage.toStringAsFixed(1)}%';
                        });
                    },
                );

                // print('✅ [Register] Download xong! Số lượng: ${downloadedPaths.length}');

                //đóng dialog sau khi tải xong
                if (mounted && Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                }

                if (!mounted) return;
                
                //điều hướng sang trang player và truyền danh sách tất cả file
                if (mediaList.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Không có file để phát!')),
                    );
                } else {
                    //điều hướng sang trang player và truyền danh sách tất cả file
                    Navigator.of(context).pushNamed(
                        AppRoutes.player,
                        arguments: mediaList,
                    );
                }                

            } else {
                if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Code không hợp lệ hoặc chưa được gán zone!')),
                    );
                }
            }
        } catch (e) {
            // print('❌ [Register] Lỗi: $e');
            // print('❌ [Register] Stack trace: $stackTrace');
            if (mounted) {
                if (Navigator.canPop(context)) {
                    Navigator.of(context).pop(); //đóng dialog nếu có
                }
                
                String message = e.toString().replaceFirst('Exception: ', '');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Lỗi: $message')),
                );
            }
        } finally {
            if (mounted) {
                setState(() {
                    _isLoading = false;
                });
            }
        }
    }

    @override
    void dispose() {
        _textController.dispose();
        super.dispose();
    }

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            // appBar: AppBar(title: const Text('Newway Register')),
            body: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => FocusScope.of(context).unfocus(),
                child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                            const SizedBox(height: 40),
                            //logo section
                            Image.asset(
                                'assets/images/newway.png',
                                height: 120,
                                width: 120,
                                fit: BoxFit.contain,
                            ),

                            const SizedBox(height: 60),

                            TextField(
                                controller: _textController,
                                enabled: !_isLoading,
                                decoration: const InputDecoration(
                                        labelText: 'Nhập code',
                                        hintText: 'Vui lòng nhập code vào đây',
                                        border: OutlineInputBorder(),
                                ),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton(
                                onPressed: _isLoading ? null: _handleSubmit,
                                style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.textWhite,
                                ),
                                child: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                )
                                : const Text('Xác nhận'),
                            ),
                        ],
                    ),
                ),
            ),
            // bottomNavigationBar: Padding(
            //     padding: const EdgeInsets.only(bottom: 16),
            //     child: Text(
            //         'Phiên bản $_appVersion',
            //         style: TextStyle(
            //             fontSize: 12,
            //             color: Colors.grey[600],
            //         ),
            //     ),
                    
            // ),
        );
    }
}