// import 'package:flutter_inappwebview/flutter_inappwebview.dart';

// class WebViewPreloadService {
//     static final Map<String, InAppWebViewController> _preloadedControllers = {};

//     //preload một url trong background
//     static Future<void> preloadUrl(String url) async {
//         if (_preloadedControllers.containsKey(url)) {
//             return; //đã preload rồi
//         }

//         final controller = InAppWebViewController.fromInAppWebView(
//             InAppWebView(
//                 initialUrlRequest: URLRequest(url: WebUri(url)),
//                 initialSettings: InAppWebViewSettings(
//                     isHidden: true, //ẩn webview
//                     javaScriptEnabled: true,
//                     cacheEnabled: true,
//                 ),
//             ),
//         );
//         _preloadedControllers[url] = controller;
//     }

//     //lấy controller đã preload
//     static InAppWebViewController? getPreloadedController(String url) {
//         return _preloadedControllers[url];
//     }

//     //cleanup
//     static Future<void> dispose(String url) async {
//         final controller = _preloadedControllers.remove(url);
//         await controller?.dispose();
//     }

//     static Future<void> disposeAll() async {
//         for (var controller in _preloadedControllers.values) {
//             await controller.dispose();
//         }

//         _preloadedControllers.clear();
//     }
// }