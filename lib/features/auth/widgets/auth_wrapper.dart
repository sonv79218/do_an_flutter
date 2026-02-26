import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/models/user_model.dart';
import '../screens/login_screen.dart';
import '../../../features/user_app/screens/user_home_screen.dart';
import '../../../features/admin_app/screens/admin_home_screen.dart';

/// Auth Wrapper - Centralized Navigation Logic
/// 
/// Responsibilities:
/// - Handle ALL navigation based on auth state and role
/// - Show appropriate screens based on user role
/// 
/// Navigation Logic:
/// - Not initialized → Loading screen
/// - Not authenticated → LoginScreen
/// - role == "admin" → AdminHomeScreen
/// - role == "user" → UserHomeScreen
/// - Otherwise → AccessDeniedScreen
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, authController, child) {
        // 1. Waiting for initialization
        if (!authController.isInitialized) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // 2. User not authenticated → Show Login
        if (!authController.isAuthenticated) {
          return const LoginScreen();
        }

        // 3. User authenticated → Route based on role
        final userRole = authController.userRole;

        if (userRole == UserRole.admin) {
          // Admin user → Show Admin Home
          return const AdminHomeScreen();
        } else if (userRole == UserRole.user) {
          // Regular user → Show User Home
          return const UserHomeScreen();
        } else {
          // Invalid role → Show Access Denied
          return _buildAccessDeniedScreen(context, authController);
        }
      },
    );
  }

  /// Screen shown when user has invalid role
  Widget _buildAccessDeniedScreen(
    BuildContext context,
    AuthController authController,
  ) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.block,
                  size: 80,
                  color: Colors.red[400],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Truy cập bị từ chối',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Vai trò của bạn không được phép truy cập ứng dụng này.\n\n'
                  'Vai trò hiện tại: ${authController.userRole.value}\n\n'
                  'Vui lòng liên hệ quản trị viên để được hỗ trợ.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[700],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () async {
                    await authController.logout();
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    backgroundColor: Colors.red,
                  ),
                  child: const Text(
                    'Đăng xuất',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
