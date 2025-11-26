import 'dart:io';
import 'package:flutter/material.dart';
import '../../../config/app_colors.dart';

/// Reusable widget for displaying and managing avatar
class AvatarCard extends StatelessWidget {
  final String? avatarPath;
  final VoidCallback onTap;
  final double size;

  const AvatarCard({
    super.key,
    required this.avatarPath,
    required this.onTap,
    this.size = 100,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.primary,
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipOval(
          child: avatarPath != null
              ? Image.file(
                  File(avatarPath!),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildPlaceholder();
                  },
                )
              : _buildPlaceholder(),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Image.asset(
      'assets/images/placeholder.jpg',
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: AppColors.primary.withOpacity(0.1),
          child: Icon(
            Icons.person,
            size: size * 0.6,
            color: AppColors.primary,
          ),
        );
      },
    );
  }
}

