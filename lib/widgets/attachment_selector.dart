import 'package:flutter/material.dart';
import 'custom_button.dart';
import 'custom_text_field.dart';

class AttachmentSelector extends StatefulWidget {
  final String currentUrl;
  final ValueChanged<String> onAttachmentSelected;

  const AttachmentSelector({
    super.key,
    required this.currentUrl,
    required this.onAttachmentSelected,
  });

  @override
  State<AttachmentSelector> createState() => _AttachmentSelectorState();
}

class _AttachmentSelectorState extends State<AttachmentSelector> {
  final _urlController = TextEditingController();
  bool _isUploadingSimulated = false;
  double _uploadProgress = 0.0;
  String _selectedUrl = '';

  final List<Map<String, String>> _presets = [
    {
      'label': 'UI/UX Mockup Design',
      'url': 'https://images.unsplash.com/photo-1541462608141-2ff030de4a40?q=80&w=600',
      'icon': '🎨'
    },
    {
      'label': 'Database Architecture Schema',
      'url': 'https://images.unsplash.com/photo-1544383835-bda2bc66a55d?q=80&w=600',
      'icon': '💾'
    },
    {
      'label': 'Analytics PDF Document Report',
      'url': 'https://images.unsplash.com/photo-1551288049-bebda4e38f71?q=80&w=600',
      'icon': '📊'
    },
    {
      'label': 'Marketing Banner Graphic',
      'url': 'https://images.unsplash.com/photo-1460925895917-afdab827c52f?q=80&w=600',
      'icon': '📢'
    },
    {
      'label': 'Source Code Repository',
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

  void _simulateUpload() async {
    setState(() {
      _isUploadingSimulated = true;
      _uploadProgress = 0.0;
    });

    for (int i = 1; i <= 10; i++) {
      await Future.delayed(const Duration(milliseconds: 150));
      if (!mounted) return;
      setState(() {
        _uploadProgress = i * 0.1;
      });
    }

    final mockUploadedUrl =
        'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?q=80&w=600'; // Modern abstract graphic
    if (!mounted) return;
    setState(() {
      _isUploadingSimulated = false;
      _selectedUrl = mockUploadedUrl;
      _urlController.text = mockUploadedUrl;
    });
    widget.onAttachmentSelected(mockUploadedUrl);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Simulated file uploaded successfully!'),
        backgroundColor: Colors.green,
      ),
    );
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
              "Attach Project Asset",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A237E),
              ),
            ),
            const SizedBox(height: 16),

            // Simulated Upload Button
            if (_isUploadingSimulated)
              Column(
                children: [
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: _uploadProgress,
                    backgroundColor: Colors.grey[200],
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1A237E)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Uploading simulated local asset: ${(_uploadProgress * 100).toInt()}%",
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              )
            else
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  side: const BorderSide(color: Color(0xFF1A237E)),
                ),
                onPressed: _simulateUpload,
                icon: const Icon(Icons.cloud_upload_outlined, color: Color(0xFF1A237E)),
                label: const Text(
                  "Upload Local File (Simulated)",
                  style: TextStyle(color: Color(0xFF1A237E), fontWeight: FontWeight.bold),
                ),
              ),

            const SizedBox(height: 20),
            const Text(
              "Select from Premium Presets",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),

            // Presets List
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
                      });
                      widget.onAttachmentSelected(preset['url']!);
                    },
                    child: Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF1A237E).withOpacity(0.06) : Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF1A237E) : Colors.grey[300]!,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(preset['icon']!, style: const TextStyle(fontSize: 22)),
                          const SizedBox(height: 4),
                          Text(
                            preset['label']!,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? const Color(0xFF1A237E) : Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),
            const Text(
              "Or Paste Resource Custom Link",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            CustomTextField(
              controller: _urlController,
              labelText: "Asset URL",
              hintText: "https://example.com/asset.png",
              prefixIcon: Icons.link_rounded,
              onChanged: (val) {
                setState(() {
                  _selectedUrl = val.trim();
                });
                widget.onAttachmentSelected(val.trim());
              },
            ),
            const SizedBox(height: 20),

            CustomButton(
              text: "CONFIRM SELECTION",
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
