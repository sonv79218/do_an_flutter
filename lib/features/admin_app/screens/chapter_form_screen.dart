import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import '../../../data/models/comic.dart';
import '../../../data/models/chapter.dart';

/// Chapter Form Screen for Admin
/// Create or Edit chapter with ZIP upload
class ChapterFormScreen extends StatefulWidget {
  final Comic comic;
  final Chapter? chapter; // null = create, non-null = edit

  const ChapterFormScreen({
    super.key,
    required this.comic,
    this.chapter,
  });

  @override
  State<ChapterFormScreen> createState() => _ChapterFormScreenState();
}

class _ChapterFormScreenState extends State<ChapterFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  late TextEditingController _numberController;
  late TextEditingController _titleController;
  late TextEditingController _imageCountController;

  bool _isFree = false;
  File? _zipFile;
  String? _existingZipUrl;
  bool _isLoading = false;
  double _uploadProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _numberController = TextEditingController(
      text: widget.chapter?.number.toString() ?? '',
    );
    _titleController = TextEditingController(
      text: widget.chapter?.title ?? '',
    );
    _imageCountController = TextEditingController(
      text: widget.chapter?.imageCount.toString() ?? '',
    );

    if (widget.chapter != null) {
      _isFree = widget.chapter!.isFree;
      _existingZipUrl = widget.chapter!.zipUrl;
    }
  }

  @override
  void dispose() {
    _numberController.dispose();
    _titleController.dispose();
    _imageCountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.chapter != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Chỉnh sửa chương' : 'Thêm chương mới'),
        // subtitle: Text(widget.comic.title),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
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

            // Image Count
            TextFormField(
              controller: _imageCountController,
              decoration: const InputDecoration(
                labelText: 'Số lượng ảnh *',
                border: OutlineInputBorder(),
                helperText: 'Tổng số ảnh trong chương',
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Vui lòng nhập số lượng ảnh';
                }
                if (int.tryParse(value) == null) {
                  return 'Số lượng không hợp lệ';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Is Free Switch
            SwitchListTile(
              title: const Text('Miễn phí'),
              subtitle: const Text('Người dùng có thể đọc miễn phí'),
              value: _isFree,
              onChanged: (value) {
                setState(() {
                  _isFree = value;
                });
              },
            ),
            const SizedBox(height: 16),

            // ZIP File Upload
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'File ZIP chương',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'File ZIP chứa tất cả ảnh của chương',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_zipFile != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.folder_zip, color: Colors.green),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _zipFile!.path.split('/').last,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${(_zipFile!.lengthSync() / (1024 * 1024)).toStringAsFixed(2)} MB',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                setState(() {
                                  _zipFile = null;
                                });
                              },
                            ),
                          ],
                        ),
                      )
                    else if (_existingZipUrl != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.cloud_done, color: Colors.blue),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'File ZIP đã được tải lên',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _pickZipFile,
                      icon: const Icon(Icons.upload_file),
                      label: Text(_zipFile == null && _existingZipUrl == null
                          ? 'Chọn file ZIP *'
                          : 'Thay đổi file ZIP'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 48),
                      ),
                    ),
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
                'Đang tải lên: ${(_uploadProgress * 100).toStringAsFixed(0)}%',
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
                isEdit ? 'Cập nhật chương' : 'Tạo chương',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickZipFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _zipFile = File(result.files.first.path!);
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_zipFile == null && _existingZipUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn file ZIP'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _uploadProgress = 0.0;
    });

    try {
      final isEdit = widget.chapter != null;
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

      // Upload ZIP file if new file selected
      String zipUrl = _existingZipUrl ?? '';
      double fileSizeMB = 0.0;

      if (_zipFile != null) {
        final chapterNumber = int.parse(_numberController.text);
        final storageRef = _storage.ref().child(
              'comics/${widget.comic.id}/chapters/chap_$chapterNumber.zip',
            );

        final uploadTask = storageRef.putFile(_zipFile!);

        uploadTask.snapshotEvents.listen((snapshot) {
          setState(() {
            _uploadProgress = snapshot.bytesTransferred / snapshot.totalBytes;
          });
        });

        await uploadTask;
        zipUrl = await storageRef.getDownloadURL();
        fileSizeMB = _zipFile!.lengthSync() / (1024 * 1024);
      }

      // Create chapter object
      final now = DateTime.now();
      final chapter = Chapter(
        id: docRef.id,
        number: int.parse(_numberController.text),
        title: _titleController.text.trim(),
        zipUrl: zipUrl,
        imageCount: int.parse(_imageCountController.text),
        fileSizeMB: fileSizeMB,
        isFree: _isFree,
        createdAt: widget.chapter?.createdAt ?? now,
        updatedAt: now,
      );

      // Save to Firestore
      await docRef.set(chapter.toMap());

      // Update total chapters count (only for new chapter)
      if (!isEdit) {
        await _firestore.collection('comics').doc(widget.comic.id).update({
          'totalChapters': FieldValue.increment(1),
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEdit ? 'Đã cập nhật chương' : 'Đã tạo chương mới'),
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
      setState(() {
        _isLoading = false;
        _uploadProgress = 0.0;
      });
    }
  }
}




