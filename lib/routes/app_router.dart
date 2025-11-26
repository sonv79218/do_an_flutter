import 'package:flutter/material.dart';
import '../modules/home/home_screen.dart';
import '../modules/auth/login_screen.dart';
import '../modules/auth/register_screen.dart';
import '../modules/comic/comic_detail_screen.dart';
import '../modules/comic/reader_screen.dart';
import '../modules/comic/full_book_reader_screen.dart';
import '../config/app_routes.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.login:
        return MaterialPageRoute(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );
      case AppRoutes.register:
        return MaterialPageRoute(
          builder: (_) => const RegisterScreen(),
          settings: settings,
        );
      case AppRoutes.home:
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );
      case AppRoutes.comicDetail:
        return MaterialPageRoute(
          builder: (_) => const ComicDetailScreen(),
          settings: settings,
        );
      case AppRoutes.reader:
        return MaterialPageRoute(
          builder: (_) => const ReaderScreen(),
          settings: settings,
        );
      case AppRoutes.fullBookReader:
        return MaterialPageRoute(
          builder: (_) => const FullBookReaderScreen(),
          settings: settings,
        );
      default:
        return MaterialPageRoute(
          builder: (_) => const HomeScreen(),
          settings: settings,
        );
    }
  }
}
