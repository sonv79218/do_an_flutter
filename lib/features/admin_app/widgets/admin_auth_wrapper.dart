import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/models/user_model.dart';
import '../../auth/screens/login_screen.dart';
import '../screens/admin_home_screen.dart';

/// Auth Wrapper for ADMIN APP
/// Only allows users with role = "admin"
/// Blocks regular users completely
class AdminAuthWrapper extends StatelessWidget {
  const AdminAuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (context, authController, child) {
        // nếu authController chưa khởi tạo xong (ví dụ: đang kiểm tra trạng thái đăng nhập
        // thì sẽ hiển thị một ô tròn xoay
        if (!authController.isInitialized) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // 2. nếu người dùng chưa đăng nhập → hiển thị màn hình login
        if (!authController.isAuthenticated) {
          return const LoginScreen();
        }

        // 3. nếu người dùng đã đăng nhập → kiểm tra vai trò
        // nếu vai trò của người dùng không phải là admin → hiển thị màn hình từ chối truy cập
        if (authController.userRole != UserRole.admin) {
          return _buildAccessDeniedScreen(context, authController);
        }

        // 4. nếu người dùng có vai trò admin → hiêển thị màn hình admin home
        return const AdminHomeScreen();
      },
    );
  }

  /// Screen shown when user has wrong role (e.g., regular user trying to use Admin app)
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
                  'Ứng dụng này chỉ dành cho quản trị viên.\n\n'
                  'Vai trò của bạn: ${authController.userRole.value}\n\n'
                  'Nếu bạn là người dùng thông thường, vui lòng sử dụng ứng dụng User.',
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




