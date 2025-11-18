import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:network_info_plus/network_info_plus.dart';

class DeviceMeta {
    final String? ipAddress;
    final String? macAddressWifi;
    final String? macAddressLan;
    final String versionOs;
    final String deviceVersion;

    DeviceMeta({
        required this.ipAddress,
        required this.macAddressWifi,
        required this.macAddressLan,
        required this.versionOs,
        required this.deviceVersion
    });

    Map<String, dynamic> toJson() => {
        'ipAddress': ipAddress,
        'macAddressLan': macAddressLan,
        'macAddressWifi': macAddressWifi,
        'versionOs': versionOs,
        'deviceVersion': deviceVersion
    };
}

class DeviceInfoHelper {
    static Future<DeviceMeta> fetchDeviceMeta() async {
        final info = NetworkInfo();
        final deviceInfo = DeviceInfoPlugin();

        String? ipAddress;
        String? macAddressWifi; //trước mắt cứ để null
        String? macAddressLan; //trước mắt cứ để null
        String versionOs = 'unknown';
        String deviceVersion = '1.0.0'; //mặc định

        try {
            ipAddress = await info.getWifiIP(); // ví dụ 192.168.1.x (khi có wifi)
        } catch (e) {
            print('bị lỗi khi lấy địa chỉ ip, lỗi : ${e}');
        }

        try {
            // macAddressWifi = await info.getWifiBSSID(); //MAC của AP (không phải device MAC)
            macAddressWifi = '123';
        } catch (_) {
            print('bị lỗi khi lấy địa chỉ mac wifi');
        }

        // OS + version
        try {
            if (Platform.isAndroid) {
                final a = await deviceInfo.androidInfo;
                versionOs = 'Android ${a.version.release} (SDK ${a.version.sdkInt})';
            } else {
                versionOs = Platform.operatingSystem;
            }
        } catch (e) {
            print('bị lỗi khi lấy version của os, lỗi: ${e}');
        }

        //mac LAN của thiết bị: không khả dụng trên mobile hiện tại -> để null
        macAddressLan = '123';

        return DeviceMeta(
            ipAddress: ipAddress,
            macAddressWifi: macAddressWifi,
            macAddressLan: macAddressLan,
            versionOs: versionOs,
            deviceVersion: deviceVersion,
        );
    }
}