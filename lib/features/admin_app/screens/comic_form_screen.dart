import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:my_app/data/models/comic.dart';
import 'package:my_app/core/services/comic_service.dart';
import 'package:my_app/services/cloudinary_service.dart';
import 'package:my_app/core/widgets/genre_picker.dart';
import 'package:my_app/core/constants/genres.dart';


class ComicFormScreen extends StatefulWidget {
  final Comic? comic;
  final bool isAdmin;

  const ComicFormScreen({super.key, this.comic, this.isAdmin = false});

  @override
  State<ComicFormScreen> createState() => _ComicFormScreenState();
}

class _ComicFormScreenState extends State<ComicFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ComicService _comicService = ComicService();
  final ImagePicker _imagePicker = ImagePicker();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Form controllers
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _authorController;
  late TextEditingController _artistController;

  // Form state
  ComicStatus _selectedStatus = ComicStatus.ongoing;
  bool _isFree = true;
  // int _coin = 0; // Base coin price (for reference - chapters can override)
  List<String> _genres = [];
  List<String> _tags = [];
  String? _coverUrl;
  String? _existingCoverUrl;

  bool _isLoading = false;
  bool get _isEditing => widget.comic != null;

  @override
  void initState() {
    super.initState();
    
    // Initialize controllers
    _titleController = TextEditingController(text: widget.comic?.title ?? '');
    _descriptionController = TextEditingController(text: widget.comic?.description ?? '');
    _authorController = TextEditingController(text: widget.comic?.author ?? '');
    _artistController = TextEditingController(text: widget.comic?.artist ?? '');

    // Initialize form state from existing comic
    if (widget.comic != null) {
      _selectedStatus = widget.comic!.status;
      _isFree = widget.comic!.isFree;
      // _coin = widget.comic!.coin;
      _genres = List.from(widget.comic!.genres);
      _tags = List.from(widget.comic!.tags);
      _existingCoverUrl = widget.comic!.coverUrl;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _authorController.dispose();
    _artistController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Sửa truyện' : 'Thêm truyện mới'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWideScreen = constraints.maxWidth > 800;
                    
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isWideScreen)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 1, child: _buildCoverSection()),
                              const SizedBox(width: 24),
                              Expanded(flex: 2, child: _buildFormFields()),
                            ],
                          )
                        else
                          Column(
                            children: [
                              _buildCoverSection(),
                              const SizedBox(height: 24),
                              _buildFormFields(),
                            ],
                          ),
                        const SizedBox(height: 24),
                        _buildActionButtons(),
                      ],
                    );
                  },
                ),
              ),
            ),
    );
  }

  Widget _buildCoverSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Ảnh bìa',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 2 / 3,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: (_coverUrl != null || _existingCoverUrl != null)
                ? ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                (_coverUrl ?? _existingCoverUrl!) +
                    '?v=${DateTime.now().millisecondsSinceEpoch}',
                fit: BoxFit.cover,
              )

            )
                : Center(
              child: Icon(Icons.image, size: 64),
            ),

          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _pickCoverImage,
          icon: const Icon(Icons.upload),
          label: Text(_coverUrl != null || _existingCoverUrl != null
              ? 'Đổi ảnh bìa'
              : 'Chọn ảnh bìa'),
        ),
      ],
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Title
        TextFormField(
          controller: _titleController,
          decoration: const InputDecoration(
            labelText: 'Tên truyện *',
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Vui lòng nhập tên truyện';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        // Author & Artist
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _authorController,
                decoration: const InputDecoration(
                  labelText: 'Tác giả *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập tác giả';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: _artistController,
                decoration: const InputDecoration(
                  labelText: 'Họa sĩ *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập họa sĩ';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Description
        TextFormField(
          controller: _descriptionController,
          decoration: const InputDecoration(
            labelText: 'Mô tả *',
            border: OutlineInputBorder(),
            alignLabelWithHint: true,
          ),
          maxLines: 5,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Vui lòng nhập mô tả';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),

        // Status
        DropdownButtonFormField<ComicStatus>(
          value: _selectedStatus,
          decoration: const InputDecoration(
            labelText: 'Trạng thái',
            border: OutlineInputBorder(),
          ),
          items: ComicStatus.values.map((status) {
            return DropdownMenuItem(
              value: status,
              child: Text(status.displayName),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedStatus = value);
            }
          },
        ),
        const SizedBox(height: 16),

        // Free/Paid toggle
        SwitchListTile(
          title: const Text('Miễn phí'),
          subtitle: Text(_isFree ? 'Tất cả chương miễn phí' : 'Chương có thể trả phí'),
          value: _isFree,
          onChanged: (value) {
            setState(() => _isFree = value);
          },
        ),
        const SizedBox(height: 16),

        // Genres - Using GenrePicker with predefined genres
        Text(
          'Thể loại',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        GenrePicker(
          selectedGenres: _genres,
          onChanged: (genres) {
            setState(() => _genres = genres);
          },
          maxSelections: 5,
          label: null,
        ),
        if (_genres.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Vui lòng chọn ít nhất 1 thể loại',
              style: TextStyle(color: Colors.red[400], fontSize: 12),
            ),
          ),
        const SizedBox(height: 16),

        // Tags - free-form input (no validation)
        _buildChipInput(
          label: 'Tags (tự do)',
          hint: 'Nhấn Enter để thêm tag',
          items: _tags,
          onAdd: (value) {
            setState(() => _tags.add(value.toLowerCase().trim()));
          },
          onDelete: (index) {
            setState(() => _tags.removeAt(index));
          },
        ),
      ],
    );
  }

  Widget _buildChipInput({
    required String label,
    required List<String> items,
    required Function(String) onAdd,
    required Function(int) onDelete,
    String? hint,
  }) {
    final controller = TextEditingController();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: label,
                  hintText: hint,
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    onAdd(value.trim());
                    controller.clear();
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  onAdd(controller.text.trim());
                  controller.clear();
                }
              },
            ),
          ],
        ),
        if (items.isNotEmpty) const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.asMap().entries.map((entry) {
            return Chip(
              label: Text(entry.value),
              onDeleted: () => onDelete(entry.key),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        const SizedBox(width: 16),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleSubmit,
          child: Text(_isEditing ? 'Cập nhật' : 'Tạo mới'),
        ),
      ],
    );
  }

  Future<void> _pickCoverImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        maxHeight: 1500,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() => _isLoading = true);

        final file = File(image.path);
        // 🔥 TEST UPLOAD CLOUDINARY
        final cloudUrl = await CloudinaryService.uploadImage(file);
        // debugPrint('COVER URL = $cloudUrl');
        setState(() {
          _coverUrl = cloudUrl; // ⚠️ GIỜ LÀ URL
          _existingCoverUrl = null;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload lỗi: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validate cover image
    if (!_isEditing && _coverUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ảnh bìa')),
      );
      return;
    }

    // Validate genres (must have at least 1)
    if (_genres.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ít nhất 1 thể loại')),
      );
      return;
    }

    // Normalize genres to valid values
    final normalizedGenres = AppGenres.normalizeList(_genres);
    if (normalizedGenres.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thể loại không hợp lệ')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Get current user ID from FirebaseAuth
      final currentUserId = _auth.currentUser?.uid ?? '';

      if (_isEditing) {
        // Update existing comic
        await _comicService.updateComic(
          comicId: widget.comic!.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          author: _authorController.text.trim(),
          artist: _artistController.text.trim(),
          status: _selectedStatus,
          genres: normalizedGenres,
          tags: _tags,
          // coin: _coin,
          isFree: _isFree,
          coverUrl: _coverUrl,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã cập nhật truyện thành công')),
          );
          Navigator.pop(context);
        }
      } else {
        // Create new comic
        // Set approval status based on isAdmin flag
        final approvalStatus = widget.isAdmin
            ? ApprovalStatus.approved
            : ApprovalStatus.pending;

        await _comicService.createComic(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          author: _authorController.text.trim(),
          authorId: currentUserId,
          artist: _artistController.text.trim(),
          status: _selectedStatus,
          approvalStatus: approvalStatus,
          genres: normalizedGenres,
          tags: _tags,
          // coin: _coin,
          isFree: _isFree,
          coverUrl: _coverUrl!,
        );

        if (mounted) {
          final message = widget.isAdmin
              ? 'Đã tạo truyện mới thành công (đã duyệt)'
              : 'Đã tạo truyện mới thành công (đang chờ duyệt)';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}





