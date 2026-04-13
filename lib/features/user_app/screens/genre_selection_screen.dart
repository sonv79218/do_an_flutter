import 'package:flutter/material.dart';
import 'package:my_app/features/user_app/screens/user_home_screen.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/genres.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/services/genre_preference_service.dart';

/// Genre Selection Screen
/// Allows users to select their favorite genres
/// Used for both onboarding and editing preferences
class GenreSelectionScreen extends StatefulWidget {
  final bool isEditing;

  const GenreSelectionScreen({
    super.key,
    this.isEditing = false,
  });

  @override
  State<GenreSelectionScreen> createState() => _GenreSelectionScreenState();
}

class _GenreSelectionScreenState extends State<GenreSelectionScreen> {
  final Set<String> _selectedGenres = {};
  final GenrePreferenceService _service = GenrePreferenceService();
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      _loadExistingGenres();
    }
  }

  Future<void> _loadExistingGenres() async {
    final authController = context.read<AuthController>();
    final userId = authController.userId;

    if (userId.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final existingGenres = await _service.loadManualGenres(userId);
      setState(() {
        _selectedGenres.addAll(existingGenres);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Không thể tải thể loại đã chọn';
      });
    }
  }

  Future<void> _saveGenres() async {
    final authController = context.read<AuthController>();
    final userId = authController.userId;

    if (userId.isEmpty) {
      setState(() => _errorMessage = 'Vui lòng đăng nhập lại');
      return;
    }

    if (_selectedGenres.isEmpty) {
      setState(() => _errorMessage = 'Vui lòng chọn ít nhất 1 thể loại');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    print('[GenreSelection] Starting save with genres: ${_selectedGenres.toList()}');

    try {
      // Use service to save with diff logic (add +5, remove -5)
      await _service.saveManualGenresWithFavorites(
        userId,
        _selectedGenres.toList(),
      );

      print('[GenreSelection] Save completed successfully');

      if (!mounted) return;

      // Clear loading state
      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditing
                ? 'Đã cập nhật thể loại yêu thích'
                : 'Đã lưu thể loại yêu thích',
          ),
          backgroundColor: Colors.green,
        ),
      );

      if (widget.isEditing) {
        Navigator.pop(context, _selectedGenres.toList());
      } else {
        // Onboarding: replace with home screen
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const UserHomeScreen()),
              (route) => false,
        );
      }
    } catch (e) {
      print('[GenreSelection] Save FAILED: $e');

      if (!mounted) return;

      // Ensure loading state is cleared
      setState(() {
        _isSaving = false;
        _errorMessage = 'Lỗi lưu thể loại. Vui lòng thử lại.';
      });
    }
  }

  Future<void> _skipOnboarding() async {
    // Skip is only allowed in onboarding mode, not editing
    if (widget.isEditing) return;

    final authController = context.read<AuthController>();
    final userId = authController.userId;

    if (userId.isEmpty) {
      // Navigate anyway
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Call service to initialize empty preferences
      await _service.skipOnboarding(userId);

      print('[GenreSelection] Skipped onboarding');

      if (!mounted) return;

      setState(() => _isSaving = false);

      // Navigate to home
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
        (route) => false,
      );
    } catch (e) {
      print('[GenreSelection] Skip FAILED: $e');

      // Even if skip fails, navigate anyway
      if (!mounted) return;

      setState(() => _isSaving = false);

      // Navigator.pushNamedAndRemoveUntil(
      //   context,
      //   '/home',
      //   (route) => false,
      // );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const UserHomeScreen()),
            (route) => false,
      );
    }
  }

  void _toggleGenre(String genre) {
    setState(() {
      if (_selectedGenres.contains(genre)) {
        _selectedGenres.remove(genre);
      } else {
        _selectedGenres.add(genre);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Skip button is only shown in onboarding mode (not editing)
    final showSkipButton = !widget.isEditing;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Chỉnh sửa sở thích' : 'Chọn thể loại yêu thích',
        ),
        automaticallyImplyLeading: widget.isEditing,
        actions: [
          // Skip button (onboarding only)
          if (showSkipButton)
            TextButton(
              onPressed: _isSaving ? null : _skipOnboarding,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Bỏ qua'),
            ),
          // Save button
          TextButton(
            onPressed: _isSaving ? null : _saveGenres,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Lưu'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.isEditing
                            ? 'Cập nhật thể loại yêu thích'
                            : 'Chọn thể loại bạn thích',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Chúng tôi sẽ đề xuất truyện phù hợp với sở thích của bạn',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Đã chọn: ${_selectedGenres.length} thể loại',
                        style: TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Error message
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red[700]),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.red[700]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Genre grid
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 2.5,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: AppGenres.all.length,
                    itemBuilder: (context, index) {
                      final genre = AppGenres.all[index];
                      final isSelected = _selectedGenres.contains(genre);
                      final genreColor = AppGenres.getColor(genre);

                      return _GenreChip(
                        genre: genre,
                        isSelected: isSelected,
                        color: genreColor,
                        onTap: () => _toggleGenre(genre),
                      );
                    },
                  ),
                ),

                // Skip hint (onboarding only)
                if (showSkipButton)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        'Bạn có thể bỏ qua và chọn sau trong Cài đặt',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _GenreChip extends StatelessWidget {
  final String genre;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _GenreChip({
    required this.genre,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? color.withOpacity(0.2) : Colors.grey[100],
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : Colors.grey[300]!,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.check_circle : Icons.circle_outlined,
                color: isSelected ? color : Colors.grey,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppGenres.getDisplayName(genre),
                  style: TextStyle(
                    color: isSelected ? color : Colors.grey[700],
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}