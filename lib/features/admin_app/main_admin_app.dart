import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import '../../firebase_options.dart';
import '../../core/controllers/auth_controller.dart';
import 'widgets/admin_auth_wrapper.dart';

/// Main entry point for ADMIN APP
/// For content management - blocks regular users
///
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      // tạo một instance của AuthController
      // AuthController sẽ quản lý trạng thái xác thực của người dùng trong ứng dụng
      create: (_) => AuthController(),
      child: MaterialApp(
        title: 'Comic Admin',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.orange,
            brightness: Brightness.light,
          ),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.orange,
            brightness: Brightness.dark,
          ),
        ),
        themeMode: ThemeMode.system,
        home: const AdminAuthWrapper(),
      ),
    );
  }
}




