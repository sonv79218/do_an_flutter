import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/models/user_model.dart';
import '../../auth/screens/login_screen.dart';
import 'user_onboarding_wrapper.dart';

/// Auth Wrapper for USER APP
/// Only allows users with role = "user"
/// Blocks admin users completely
class UserAuthWrapper extends StatelessWidget {
  const UserAuthWrapper({super.key});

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

        // 3. User authenticated → Check role
        
        // SECURITY CHECK: Only allow role = "user" in User App
        if (authController.userRole != UserRole.author && authController.userRole != UserRole.user) {
          // User has admin or other role → Deny access
          return _buildAccessDeniedScreen(context, authController);
        }

        // 4. User is valid → Show onboarding wrapper (checks genre selection)
        return const UserOnboardingWrapper();
      },
    );
  }

  /// Screen shown when user has wrong role (e.g., admin trying to use User app)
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
                  'Ứng dụng này chỉ dành cho người dùng thông thường.\n\n'
                  'Vai trò của bạn: ${authController.userRole.value}\n\n'
                  'Nếu bạn là quản trị viên, vui lòng sử dụng ứng dụng Admin.',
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




