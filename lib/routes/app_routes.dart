import 'package:flutter/material.dart';
import '../features/register/view/register_page.dart';
import '../features/player/view/playlist_player_page.dart';
import '../data/models/media_with_duration.dart';

class AppRoutes {

    static const String registerPage = '/';
    static const String player = '/player';

    static Map<String, WidgetBuilder> get routes => {
        registerPage: (_) => const RegisterPage(),
        player: (ctx) {
            final args = ModalRoute.of(ctx)?.settings.arguments;
            final mediaList = (args is List<MediaWithDuration>)
                ? args
                : <MediaWithDuration>[];
            return PlaylistPlayerPage(mediaList: mediaList);
        },
    };
}