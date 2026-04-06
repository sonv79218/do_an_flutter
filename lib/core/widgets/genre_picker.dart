import 'package:flutter/material.dart';
import '../../../core/constants/genres.dart';

/// Genre picker widget with multi-select chips
/// 
/// Features:
/// - Multi-select using ChoiceChip/FilterChip
/// - Visual feedback with colors and icons
/// - Optional popular genres only mode
/// - Customizable max selections
/// - Helper methods for common use cases
class GenrePicker extends StatelessWidget {
  /// Currently selected genres
  final List<String> selectedGenres;

  /// Callback when selection changes
  final ValueChanged<List<String>> onChanged;

  /// Maximum number of selections allowed (null = unlimited)
  final int? maxSelections;

  /// Show only popular genres
  final bool popularOnly;

  /// Show genres in a scrollable wrap or grid
  final bool useScrollable;

  /// Pre-filtered list of genres to show (null = show all)
  final List<String>? genresToShow;

  /// Show label above the picker
  final String? label;

  /// Whether the picker is enabled (for read-only mode)
  final bool enabled;

  const GenrePicker({
    super.key,
    required this.selectedGenres,
    required this.onChanged,
    this.maxSelections,
    this.popularOnly = false,
    this.useScrollable = true,
    this.genresToShow,
    this.label,
    this.enabled = true,
  });

  /// Get the list of genres to display
  List<String> get _genresToDisplay {
    if (genresToShow != null) return genresToShow!;
    if (popularOnly) return AppGenres.popular;
    return AppGenres.all;
  }

  void _toggleGenre(String genre) {
    if (!enabled) return;

    final currentSelected = List<String>.from(selectedGenres);
    
    if (currentSelected.contains(genre)) {
      // Deselect
      currentSelected.remove(genre);
    } else {
      // Select (check max limit)
      if (maxSelections != null && currentSelected.length >= maxSelections!) {
        // Already at max, ignore
        return;
      }
      currentSelected.add(genre);
    }

    onChanged(currentSelected);
  }

  @override
  Widget build(BuildContext context) {
    final genres = _genresToDisplay;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label
        if (label != null) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label!,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (maxSelections != null)
                Text(
                  '${selectedGenres.length}/$maxSelections',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],

        // Genre chips
        if (useScrollable)
          _buildScrollableChips(genres, theme)
        else
          _buildGridChips(genres, theme),

        // Validation message
        if (selectedGenres.isEmpty && label != null) ...[
          const SizedBox(height: 4),
          Text(
            'Vui lòng chọn ít nhất 1 thể loại',
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.red[400],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildScrollableChips(List<String> genres, ThemeData theme) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: genres.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final genre = genres[index];
          final isSelected = selectedGenres.contains(genre);
          final isDisabled = !enabled ||
              (maxSelections != null &&
               selectedGenres.length >= maxSelections! &&
               !isSelected);

          return _GenreChip(
            genre: genre,
            isSelected: isSelected,
            isDisabled: isDisabled,
            onTap: () => _toggleGenre(genre),
          );
        },
      ),
    );
  }

  Widget _buildGridChips(List<String> genres, ThemeData theme) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: genres.map((genre) {
        final isSelected = selectedGenres.contains(genre);
        final isDisabled = !enabled ||
            (maxSelections != null &&
             selectedGenres.length >= maxSelections! &&
             !isSelected);

        return _GenreChip(
          genre: genre,
          isSelected: isSelected,
          isDisabled: isDisabled,
          onTap: () => _toggleGenre(genre),
        );
      }).toList(),
    );
  }
}

/// Individual genre chip widget
class _GenreChip extends StatelessWidget {
  final String genre;
  final bool isSelected;
  final bool isDisabled;
  final VoidCallback onTap;

  const _GenreChip({
    required this.genre,
    required this.isSelected,
    required this.isDisabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final genreColor = AppGenres.getColor(genre);
    final genreIcon = AppGenres.getIcon(genre);
    final genreName = AppGenres.getDisplayName(genre);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isDisabled ? null : onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? genreColor.withOpacity(0.15)
                : Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? genreColor : Colors.grey.withOpacity(0.3),
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                genreIcon,
                size: 16,
                color: isSelected ? genreColor : Colors.grey[600],
              ),
              const SizedBox(width: 6),
              Text(
                genreName,
                style: TextStyle(
                  color: isSelected ? genreColor : Colors.grey[700],
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 13,
                ),
              ),
              if (isSelected) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.check,
                  size: 16,
                  color: genreColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact horizontal genre display (read-only)
class GenreTags extends StatelessWidget {
  final List<String> genres;
  final int? maxDisplay;
  final bool showAll;
  final double fontSize;

  const GenreTags({
    super.key,
    required this.genres,
    this.maxDisplay,
    this.showAll = false,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    if (genres.isEmpty) return const SizedBox.shrink();

    final displayGenres = maxDisplay != null && !showAll
        ? genres.take(maxDisplay!).toList()
        : genres;
    final remaining = genres.length - displayGenres.length;

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        ...displayGenres.map((genre) => _GenreTag(genre: genre, fontSize: fontSize)),
        if (remaining > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '+$remaining',
              style: TextStyle(
                fontSize: fontSize - 1,
                color: Colors.grey[600],
              ),
            ),
          ),
      ],
    );
  }
}

/// Single genre tag (read-only)
class _GenreTag extends StatelessWidget {
  final String genre;
  final double fontSize;

  const _GenreTag({
    required this.genre,
    this.fontSize = 11,
  });

  @override
  Widget build(BuildContext context) {
    final genreColor = AppGenres.getColor(genre);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: genreColor.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: genreColor.withOpacity(0.3),
        ),
      ),
      child: Text(
        AppGenres.getDisplayName(genre),
        style: TextStyle(
          fontSize: fontSize,
          color: genreColor,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Filter chip version for list filtering
class GenreFilterChips extends StatelessWidget {
  final List<String> selectedGenres;
  final ValueChanged<List<String>> onChanged;
  final List<String>? genresToShow;

  const GenreFilterChips({
    super.key,
    required this.selectedGenres,
    required this.onChanged,
    this.genresToShow,
  });

  @override
  Widget build(BuildContext context) {
    final genres = genresToShow ?? AppGenres.all;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // "All" chip
          FilterChip(
            label: const Text('Tất cả'),
            selected: selectedGenres.isEmpty,
            onSelected: (_) => onChanged([]),
          ),
          const SizedBox(width: 8),
          ...genres.map((genre) {
            final isSelected = selectedGenres.contains(genre);
            final genreColor = AppGenres.getColor(genre);

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(AppGenres.getDisplayName(genre)),
                avatar: isSelected
                    ? Icon(Icons.check, size: 16, color: genreColor)
                    : null,
                selected: isSelected,
                selectedColor: genreColor.withOpacity(0.2),
                checkmarkColor: genreColor,
                onSelected: (selected) {
                  final current = List<String>.from(selectedGenres);
                  if (selected) {
                    current.add(genre);
                  } else {
                    current.remove(genre);
                  }
                  onChanged(current);
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Helper widget for selecting primary genre (single select)
class PrimaryGenreSelector extends StatelessWidget {
  final String? selectedGenre;
  final ValueChanged<String?> onChanged;
  final List<String>? genresToShow;

  const PrimaryGenreSelector({
    super.key,
    required this.selectedGenre,
    required this.onChanged,
    this.genresToShow,
  });

  @override
  Widget build(BuildContext context) {
    final genres = genresToShow ?? AppGenres.all;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Thể loại chính',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: selectedGenre,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          hint: const Text('Chọn thể loại chính'),
          items: genres.map((genre) {
            return DropdownMenuItem(
              value: genre,
              child: Row(
                children: [
                  Icon(
                    AppGenres.getIcon(genre),
                    size: 18,
                    color: AppGenres.getColor(genre),
                  ),
                  const SizedBox(width: 8),
                  Text(AppGenres.getDisplayName(genre)),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
