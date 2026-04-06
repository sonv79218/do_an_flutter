import 'package:flutter/material.dart';
import 'package:my_app/data/models/comic.dart';

/// A card widget to display comic information in lists.
/// 
/// Used in:
/// - Search results
/// - Category listings
/// - Popular comics sections
/// 
/// Usage:
/// ```dart
/// ComicCard(
///   comic: comic,
///   onTap: () => navigateToDetail(comic),
/// );
/// ```
class ComicCard extends StatelessWidget {
  final Comic comic;
  final VoidCallback? onTap;
  final bool showViewCount;
  final bool showGenres;

  const ComicCard({
    super.key,
    required this.comic,
    this.onTap,
    this.showViewCount = true,
    this.showGenres = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Comic cover image
            _buildCoverImage(),
            
            // Comic info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      comic.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    
                    const SizedBox(height: 4),
                    
                    // Author
                    if (comic.author.isNotEmpty)
                      Text(
                        comic.author,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).hintColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    
                    const SizedBox(height: 8),
                    
                    // Genres
                    if (showGenres && comic.genres.isNotEmpty)
                      _buildGenres(context),
                    
                    const SizedBox(height: 8),
                    
                    // Stats row
                    _buildStatsRow(context),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverImage() {
    return SizedBox(
      width: 100,
      height: 140,
      child: comic.coverUrl.isNotEmpty
          ? Image.network(
              comic.coverUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return _buildPlaceholder();
              },
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return _buildPlaceholder(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                        : null,
                    strokeWidth: 2,
                  ),
                );
              },
            )
          : _buildPlaceholder(),
    );
  }

  Widget _buildPlaceholder({Widget? child}) {
    return Container(
      color: Colors.grey[300],
      child: Center(
        child: child ?? const Icon(Icons.image, size: 40, color: Colors.grey),
      ),
    );
  }

  Widget _buildGenres(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: comic.genres.take(3).map((genre) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            genre,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontSize: 10,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStatsRow(BuildContext context) {
    return Row(
      children: [
        // Status badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: _getStatusColor(context),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            comic.status.displayName,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.white,
              fontSize: 10,
            ),
          ),
        ),
        
        const SizedBox(width: 8),
        
        // View count
        if (showViewCount) ...[
          Icon(
            Icons.visibility,
            size: 14,
            color: Theme.of(context).hintColor,
          ),
          const SizedBox(width: 4),
          Text(
            _formatViewCount(comic.viewCount),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).hintColor,
            ),
          ),
        ],
        
        const Spacer(),
        
        // Chapter count
        Icon(
          Icons.menu_book,
          size: 14,
          color: Theme.of(context).hintColor,
        ),
        const SizedBox(width: 4),
        Text(
          '${comic.totalChapters} ch',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).hintColor,
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(BuildContext context) {
    switch (comic.status) {
      case ComicStatus.ongoing:
        return Colors.green;
      case ComicStatus.completed:
        return Colors.blue;
      case ComicStatus.hiatus:
        return Colors.orange;
    }
  }

  String _formatViewCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}
