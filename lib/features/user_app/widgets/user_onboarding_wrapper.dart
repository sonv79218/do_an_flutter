import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/services/genre_preference_service.dart';
import '../screens/genre_selection_screen.dart';
import '../screens/user_home_screen.dart';

/// Wrapper that handles user onboarding flow
/// Checks if user has completed genre selection after login
/// Shows GenreSelectionScreen if not completed
class UserOnboardingWrapper extends StatefulWidget {
  const UserOnboardingWrapper({super.key});

  @override
  State<UserOnboardingWrapper> createState() => _UserOnboardingWrapperState();
}

class _UserOnboardingWrapperState extends State<UserOnboardingWrapper> {
  final GenrePreferenceService _service = GenrePreferenceService();
  bool _isChecking = true;
  bool _needsOnboarding = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkOnboarding();
  }

  Future<void> _checkOnboarding() async {
    try {
      final authController = context.read<AuthController>();
      final userId = authController.userId;

      if (userId.isEmpty) {
        setState(() {
          _isChecking = false;
          _needsOnboarding = false;
        });
        return;
      }

      // Check if user has completed genre selection
      final hasCompleted = await _service.hasCompletedGenreSelection(userId);

      setState(() {
        _isChecking = false;
        _needsOnboarding = !hasCompleted;
      });
    } catch (e) {
      print('[OnboardingWrapper] Error checking onboarding: $e');
      setState(() {
        _isChecking = false;
        _needsOnboarding = false;
        _errorMessage = 'Không thể kiểm tra dữ liệu người dùng';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Loading state
    if (_isChecking) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Đang tải...'),
            ],
          ),
        ),
      );
    }

    // Error state - show home anyway, can retry later
    if (_errorMessage != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.orange[400],
              ),
              const SizedBox(height: 16),
              Text(_errorMessage!),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isChecking = true;
                    _errorMessage = null;
                  });
                  _checkOnboarding();
                },
                child: const Text('Thử lại'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  // Skip and go to home
                  setState(() => _needsOnboarding = false);
                },
                child: const Text('Bỏ qua'),
              ),
            ],
          ),
        ),
      );
    }

    // Needs onboarding
    if (_needsOnboarding) {
      return const GenreSelectionScreen(isEditing: false);
    }

    // User completed onboarding - show home
    return const UserHomeScreen();
  }
}
