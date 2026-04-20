import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/controllers/auth_controller.dart';
import '../../../core/services/chapter_service.dart';
import '../../../data/models/comic.dart';
import '../../../data/models/chapter.dart';
import '../../../services/cloudinary_service.dart';

/// Chapter Form Screen for Admin and Author
/// Create or Edit chapter with multiple image uploads
/// Authors create chapters with pending status, Admins create approved chapters
class ChapterFormScreen extends StatefulWidget {
  final Comic comic;
  final Chapter? chapter; // null = create, non-null = edit
  final bool isAdmin; // true = admin, false = author

  const ChapterFormScreen({
    super.key,
    required this.comic,
    this.chapter,
    this.isAdmin = true,
  });

  @override
  State<ChapterFormScreen> createState() => _ChapterFormScreenState();
}

class _ChapterFormScreenState extends State<ChapterFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ChapterService _chapterService = ChapterService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late TextEditingController _numberController;
  late TextEditingController _titleController;
  late TextEditingController _coinController;

  bool _isFree = false;
  List<File> _selectedImages = [];
  List<String> _existingImageUrls = [];
  bool _isLoading = false;
  double _uploadProgress = 0.0;
  int _uploadedCount = 0;
  int _totalImages = 0;

  @override
  void initState() {
    super.initState();

    final isComicFree = widget.comic.isFree ?? false;

    _numberController = TextEditingController(
      text: widget.chapter?.number.toString() ?? '',
    );
    _titleController = TextEditingController(
      text: widget.chapter?.title ?? '',
    );

    _isFree = isComicFree || (widget.chapter?.isFree ?? false);

    _coinController = TextEditingController(
      text: _isFree ? '0' : (widget.chapter?.coin.toString() ?? '0'),
    );
  }

  @override
  void dispose() {
    _numberController.dispose();
    _titleController.dispose();
    _coinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.chapter != null;
    final hasImages = _selectedImages.isNotEmpty || _existingImageUrls.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit
            ? 'Chỉnh sửa chương'
            : (widget.isAdmin ? 'Thêm chương mới' : 'Gửi chương mới')),
        actions: [
          if (!widget.isAdmin && !isEdit)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                avatar: const Icon(Icons.pending, size: 16),
                label: const Text('Cần duyệt'),
                backgroundColor: Colors.orange.withOpacity(0.2),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Comic Info Card
            Card(
              child: ListTile(
                leading: widget.comic.coverUrl.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.network(
                          widget.comic.coverUrl,
                          width: 40,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 40,
                            height: 60,
                            color: Colors.grey[300],
                            child: const Icon(Icons.book),
                          ),
                        ),
                      )
                    : Container(
                        width: 40,
                        height: 60,
                        color: Colors.grey[300],
                        child: const Icon(Icons.book),
                      ),
                title: Text(
                  widget.comic.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('${widget.comic.totalChapters} chương'),
              ),
            ),
            const SizedBox(height: 16),

            // Chapter Number
            TextFormField(
              controller: _numberController,
              decoration: const InputDecoration(
                labelText: 'Số chương *',
                border: OutlineInputBorder(),
                helperText: 'Ví dụ: 1, 2, 3...',
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng nhập số chương';
                }
                if (int.tryParse(value) == null) {
                  return 'Số chương không hợp lệ';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Chapter Title
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Tiêu đề chương *',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng nhập tiêu đề';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Is Free Switch
            // SwitchListTile(
            //   title: const Text('Miễn phí'),
            //   subtitle: const Text('Người dùng có thể đọc miễn phí'),
            //   value: _isFree,
            //   onChanged: (value) {
            //     setState(() {
            //       _isFree = value;
            //       if (value) {
            //         _coinController.text = '0';
            //       }
            //     });
            //   },
            // ),
            SwitchListTile(
              title: const Text('Miễn phí'),
              value: _isFree,
              onChanged: widget.comic.isFree
                  ? null // 🔥 disable nếu comic free
                  : (value) {
                setState(() {
                  _isFree = value;
                  if (value) _coinController.text = '0';
                });
              },
            ),
            const SizedBox(height: 16),

            // Coin Input (only if not free)
            if (!_isFree)
              TextFormField(
                controller: _coinController,
                decoration: const InputDecoration(
                  labelText: 'Giá (xu) *',
                  border: OutlineInputBorder(),
                  helperText: 'Số xu cần để mở chương này',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (!_isFree) {
                    if (value == null || value.isEmpty) {
                      return 'Vui lòng nhập giá xu';
                    }
                    final coin = int.tryParse(value);
                    if (coin == null || coin <= 0) {
                      return 'Giá phải lớn hơn 0';
                    }
                  }
                  return null;
                },
              ),

            if (!_isFree) const SizedBox(height: 16),

            // Author notice
            if (!widget.isAdmin && !isEdit)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.orange),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Chương của bạn sẽ được gửi để duyệt trước khi hiển thị công khai.',
                        style: TextStyle(color: Colors.orange[800]),
                      ),
                    ),
                  ],
                ),
              ),

            // Image Upload Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ảnh chương (JPG, PNG, WEBP)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Chọn nhiều ảnh để tải lên',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Selected Images Preview
                    if (_selectedImages.isNotEmpty) ...[
                      Text(
                        'Đã chọn ${_selectedImages.length} ảnh mới:',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 80,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _selectedImages.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.file(
                                      _selectedImages[index],
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _selectedImages.removeAt(index);
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Existing Images Preview (Edit mode)
                    if (_existingImageUrls.isNotEmpty) ...[
                      Text(
                        '${_existingImageUrls.length} ảnh hiện có:',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 80,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _existingImageUrls.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  _existingImageUrls[index],
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      width: 80,
                                      height: 80,
                                      color: Colors.grey[300],
                                      child: const Icon(Icons.broken_image),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Image Count Display
                    if (hasImages) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.image, color: Colors.green),
                            const SizedBox(width: 12),
                            Text(
                              'Tổng số ảnh: ${_selectedImages.length + _existingImageUrls.length}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Pick Images Button
                    ElevatedButton.icon(
                      onPressed: _pickImages,
                      icon: const Icon(Icons.add_photo_alternate),
                      label: const Text('Chọn ảnh'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                      ),
                    ),

                    // Clear Images Button (if in edit mode)
                    if (isEdit && _selectedImages.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedImages.clear();
                          });
                        },
                        child: const Text('Hủy ảnh mới'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Upload Progress
            if (_isLoading) ...[
              LinearProgressIndicator(value: _uploadProgress),
              const SizedBox(height: 8),
              Text(
                'Đang tải lên: $_uploadedCount/$_totalImages ảnh (${(_uploadProgress * 100).toStringAsFixed(0)}%)',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
            ],

            // Submit Button
            ElevatedButton(
              onPressed: _isLoading ? null : _submitForm,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                isEdit
                    ? 'Cập nhật chương'
                    : (widget.isAdmin ? 'Tạo chương' : 'Gửi chương'),
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImages() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      allowMultiple: true,
    );

    if (result != null && result.files.isNotEmpty) {
      int addedCount = 0;
      int duplicateCount = 0;

      setState(() {
        for (final file in result.files) {
          if (file.path != null) {
            final isDuplicate = _selectedImages.any(
              (existingFile) => existingFile.path == file.path,
            );

            if (!isDuplicate) {
              _selectedImages.add(File(file.path!));
              addedCount++;
            } else {
              duplicateCount++;
            }
          }
        }
      });

      if (!mounted) return;

      String message = '';
      if (addedCount > 0 && duplicateCount > 0) {
        message = 'Đã thêm $addedCount ảnh mới, bỏ qua $duplicateCount ảnh trùng lặp';
      } else if (addedCount > 0) {
        message = 'Đã thêm $addedCount ảnh';
      } else if (duplicateCount > 0) {
        message = 'Tất cả ảnh đã tồn tại, không thêm mới';
      }

      if (message.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final hasNewImages = _selectedImages.isNotEmpty;
    final hasExistingImages = _existingImageUrls.isNotEmpty;

    if (!hasNewImages && !hasExistingImages) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn ít nhất một ảnh'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _uploadProgress = 0.0;
      _uploadedCount = 0;
      _totalImages = _selectedImages.length;
    });

    try {
      final isEdit = widget.chapter != null;
      final chapterNumber = int.parse(_numberController.text);
      final authController = context.read<AuthController>();
      final currentUserId = authController.user?.uid;

      // Check for duplicate chapter number
      final existingChapters = await _firestore
          .collection('comics')
          .doc(widget.comic.id)
          .collection('chapters')
          .where('number', isEqualTo: chapterNumber)
          .get();

      if (existingChapters.docs.isNotEmpty) {
        if (isEdit && existingChapters.docs.first.id == widget.chapter!.id) {
          // Allow update of same chapter
        } else {
          throw Exception('Chương số $chapterNumber đã tồn tại');
        }
      }

      // Upload new images if any
      List<String> imageUrls = List.from(_existingImageUrls);

      if (hasNewImages) {
        final uploadFutures = <Future<String>>[];

        for (int i = 0; i < _selectedImages.length; i++) {
          final file = _selectedImages[i];

          uploadFutures.add(
            CloudinaryService.uploadImage(file).then((url) {
              if (mounted) {
                setState(() {
                  _uploadedCount++;
                  _uploadProgress = _uploadedCount / _totalImages;
                });
              }
              return url;
            }),
          );
        }

        final uploadedUrls = await Future.wait(uploadFutures);
        imageUrls = uploadedUrls;
      }

      // Determine approval status
      // - Admin: always approved
      // - Author creating: pending
      // - Author editing their own chapter: keep original status or pending if was pending
      final ChapterApprovalStatus approvalStatus;
      if (isEdit && widget.chapter != null) {
        // When editing, keep the original approval status
        approvalStatus = widget.chapter!.approvalStatus;
      } else if (widget.isAdmin) {
        approvalStatus = ChapterApprovalStatus.approved;
      } else {
        approvalStatus = ChapterApprovalStatus.pending;
      }

      final docRef = isEdit
          ? _firestore
              .collection('comics')
              .doc(widget.comic.id)
              .collection('chapters')
              .doc(widget.chapter!.id)
          : _firestore
              .collection('comics')
              .doc(widget.comic.id)
              .collection('chapters')
              .doc();

      final now = DateTime.now();
      final coin = _isFree ? 0 : (int.tryParse(_coinController.text) ?? 0);

      final chapter = Chapter(
        id: docRef.id,
        number: chapterNumber,
        title: _titleController.text.trim(),
        imageUrls: imageUrls,
        imageCount: imageUrls.length,
        coin: coin,
        isFree: _isFree,
        authorId: widget.isAdmin ? null : currentUserId,
        approvalStatus: approvalStatus,
        createdAt: widget.chapter?.createdAt ?? now,
        updatedAt: now,
      );

      await docRef.set(chapter.toMap());

      // Update total chapters count (only for approved new chapters)
      if (!isEdit && approvalStatus == ChapterApprovalStatus.approved) {
        await _firestore.collection('comics').doc(widget.comic.id).update({
          'totalChapters': FieldValue.increment(1),
        });
      }

      if (!mounted) return;

      final message = isEdit
          ? 'Đã cập nhật chương'
          : (widget.isAdmin
              ? 'Đã tạo chương mới'
              : 'Đã gửi chương để duyệt');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _uploadProgress = 0.0;
        });
      }
    }
  }
}
