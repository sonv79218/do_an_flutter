import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../state/theme_controller.dart';
import '../../../config/app_colors.dart';

/// Reusable widget for theme toggle switch
/// Displays a ListTile with icon and switch to toggle between light and dark themes
class ThemeToggleWidget extends StatelessWidget {
  /// Optional custom padding for the ListTile
  final EdgeInsets? contentPadding;
  
  /// Optional custom title text
  final String? title;
  
  /// Optional custom icon
  final IconData? icon;

  const ThemeToggleWidget({
    super.key,
    this.contentPadding,
    this.title,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeController>(
      builder: (context, themeController, child) {
        // Determine if dark mode is active
        // For system mode, check the current brightness
        final isDarkMode = themeController.themeMode == ThemeMode.dark ||
            (themeController.themeMode == ThemeMode.system &&
                MediaQuery.of(context).platformBrightness == Brightness.dark);

        return ListTile(
          contentPadding: contentPadding ?? EdgeInsets.zero,
          leading: Icon(
            icon ?? Icons.color_lens,
            color: AppColors.primary,
          ),
          title: Text(
            title ?? 'Dark Mode',
            style: TextStyle(
              color: Theme.of(context).textTheme.titleMedium?.color,
            ),
          ),
          trailing: Switch(
            value: isDarkMode,
            onChanged: (_) => themeController.toggleTheme(),
            activeColor: AppColors.primary,
          ),
        );
      },
    );
  }
}

