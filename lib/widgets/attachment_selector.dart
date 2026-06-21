import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import 'custom_button.dart';
import 'custom_text_field.dart';

class AttachmentSelector extends StatefulWidget {
  final String currentUrl;
  final ValueChanged<String> onAttachmentSelected;

  /// Nếu có taskId và workspaceId, sẽ upload file thực lên Firebase Storage
  final String? taskId;
  final String? workspaceId;

  const AttachmentSelector({
    super.key,
    required this.currentUrl,
    required this.onAttachmentSelected,
    this.taskId,
    this.workspaceId,
  });

  @override
  State<AttachmentSelector> createState() => _AttachmentSelectorState();
}

class _AttachmentSelectorState extends State<AttachmentSelector> {
  final _urlController = TextEditingController();
  final StorageService _storageService = StorageService();

  bool _isUploading = false;
  double _uploadProgress = 0.0;
  String _selectedUrl = '';
  String _uploadedFileName = '';

  final List<Map<String, String>> _presets = [
    {
      'label': 'UI/UX Mockup Design',
      'url': 'https://images.unsplash.com/photo-1541462608141-2ff030de4a40?q=80&w=600',
      'icon': '🎨'
    },
    {
      'label': 'Database Schema',
      'url': 'https://images.unsplash.com/photo-1544383835-bda2bc66a55d?q=80&w=600',
      'icon': '💾'
    },
    {
      'label': 'Analytics Report',
      'url': 'https://images.unsplash.com/photo-1551288049-bebda4e38f71?q=80&w=600',
      'icon': '📊'
    },
    {
      'label': 'Marketing Banner',
      'url': 'https://images.unsplash.com/photo-1460925895917-afdab827c52f?q=80&w=600',
      'icon': '📢'
    },
    {
      'label': 'Source Code',
      'url': 'https://images.unsplash.com/photo-1605379399642-870262d3d051?q=80&w=600',
      'icon': '💻'
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedUrl = widget.currentUrl;
    _urlController.text = widget.currentUrl;
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadFile() async {
    // Nếu không có workspaceId/taskId, dùng placeholder
    final wsId = widget.workspaceId ?? 'general';
    final taskId = widget.taskId ?? 'temp_${DateTime.now().millisecondsSinceEpoch}';

    setState(() {
      _isUploading = true;
      _uploadProgress = 0.0;
    });

    final result = await _storageService.pickAndUploadFile(
      workspaceId: wsId,
      taskId: taskId,
      onProgress: (progress) {
        if (mounted) {
          setState(() => _uploadProgress = progress);
        }
      },
    );

    if (!mounted) return;

    if (result.success && result.downloadUrl != null) {
      setState(() {
        _isUploading = false;
        _selectedUrl = result.downloadUrl!;
        _uploadedFileName = result.fileName ?? 'Uploaded File';
        _urlController.text = result.downloadUrl!;
        _uploadProgress = 1.0;
      });
      widget.onAttachmentSelected(result.downloadUrl!);
      _showSnack('✅ "${result.fileName}" uploaded successfully!',
          color: Colors.green);
    } else {
      setState(() {
        _isUploading = false;
        _uploadProgress = 0.0;
      });
      _showSnack('❌ Upload failed: ${result.errorMessage}', color: Colors.red);
    }
  }

  void _showSnack(String msg, {Color color = Colors.black}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle Bar
            Center(
              child: Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '📎 Attach File or Image',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A237E)),
            ),
            const SizedBox(height: 4),
            Text(
              'Upload from device or pick a preset',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
            const SizedBox(height: 20),

            // ── Upload Section ─────────────────────────────────────────
            if (_isUploading) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A237E).withOpacity(0.04),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: const Color(0xFF1A237E).withOpacity(0.2)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.cloud_upload,
                            color: Color(0xFF1A237E), size: 20),
                        const SizedBox(width: 8),
                        const Text('Uploading to Firebase Storage...',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                        const Spacer(),
                        Text('${(_uploadProgress * 100).toInt()}%',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1A237E))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _uploadProgress,
                        minHeight: 8,
                        backgroundColor: Colors.grey[200],
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF1A237E)),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (_uploadedFileName.isNotEmpty) ...[
              // Hiển thị file đã upload
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Text(
                      StorageService.getFileIcon(_uploadedFileName),
                      style: const TextStyle(fontSize: 24),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _uploadedFileName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.check_circle, color: Colors.green),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Upload Button
            if (!_isUploading)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: Color(0xFF1A237E), width: 1.5),
                ),
                onPressed: _pickAndUploadFile,
                icon: const Icon(Icons.cloud_upload_outlined,
                    color: Color(0xFF1A237E)),
                label: Text(
                  _uploadedFileName.isEmpty
                      ? '📁 Upload File from Device'
                      : '🔄 Upload Different File',
                  style: const TextStyle(
                      color: Color(0xFF1A237E), fontWeight: FontWeight.bold),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'Supported: JPG, PNG, PDF, DOCX, XLSX, PPTX, ZIP',
              style: TextStyle(fontSize: 10, color: Colors.grey[400]),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),

            // ── Preset Section ─────────────────────────────────────────
            const Text(
              'Or Select from Presets',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 90,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _presets.length,
                itemBuilder: (context, index) {
                  final preset = _presets[index];
                  final isSelected = _selectedUrl == preset['url'];
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedUrl = preset['url']!;
                        _urlController.text = preset['url']!;
                        _uploadedFileName = '';
                      });
                      widget.onAttachmentSelected(preset['url']!);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 130,
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF1A237E).withOpacity(0.07)
                            : Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF1A237E)
                              : Colors.grey[300]!,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(preset['icon']!,
                              style: const TextStyle(fontSize: 22)),
                          const SizedBox(height: 4),
                          Text(
                            preset['label']!,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected
                                  ? const Color(0xFF1A237E)
                                  : Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // ── URL Input ──────────────────────────────────────────────
            const Text(
              'Or Paste a URL',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            CustomTextField(
              controller: _urlController,
              labelText: 'Asset URL',
              hintText: 'https://example.com/file.pdf',
              prefixIcon: Icons.link_rounded,
              onChanged: (val) {
                setState(() {
                  _selectedUrl = val.trim();
                  _uploadedFileName = '';
                });
                widget.onAttachmentSelected(val.trim());
              },
            ),
            const SizedBox(height: 20),

            CustomButton(
              text: 'CONFIRM SELECTION',
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
