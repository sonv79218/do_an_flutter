import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import '../../firebase_options.dart';
import '../../core/controllers/auth_controller.dart';
import '../../core/controllers/recharge_controller.dart';
import 'widgets/user_auth_wrapper.dart';

/// Main entry point for USER APP
/// For readers only - blocks admin users
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const UserApp());
}

class UserApp extends StatelessWidget {
  const UserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Auth
        ChangeNotifierProvider(
          create: (_) => AuthController(),
        ),

        // Recharge - phụ thuộc Auth
        ChangeNotifierProxyProvider<AuthController, RechargeController>(
          create: (_) => RechargeController(initialCoins: 0),
          update: (context, authController, previous) {
            final coins = authController.user?.coins ?? 0;

            if (previous == null) {
              return RechargeController(initialCoins: coins);
            }

            previous.updateCoins(coins);
            return previous;
          },
        ),
      ],
      child: MaterialApp(
        title: 'Comic Reader',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: Brightness.light,
          ),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: Brightness.dark,
          ),
        ),
        themeMode: ThemeMode.system,
        home: const UserAuthWrapper(),
      ),
    );
  }
}




