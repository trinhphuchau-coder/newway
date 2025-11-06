import 'package:flutter/material.dart';
import '../features/media_list/view/media_list_page.dart';
import '../features/register/view/register_page.dart';

class AppRoutes {

    static const String registerPage = '/';
    static const String mediaList = '/media';

    static Map<String, WidgetBuilder> get routes => {
        registerPage: (_) => const RegisterPage(),
        mediaList: (_) => const MediaListPage(),
    };
}