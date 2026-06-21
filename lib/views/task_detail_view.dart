import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/firebase_service.dart';
import '../providers/user_provider.dart';
import '../providers/task_provider.dart';
import '../services/notification_service.dart';
import '../models/task_model.dart';
import '../services/storage_service.dart';
import 'dart:async';

class TaskDetailView extends StatefulWidget {
  final Map<String, dynamic> taskData;
  const TaskDetailView({super.key, required this.taskData});
  @override
  State<TaskDetailView> createState() => _TaskDetailViewState();
}

class _TaskDetailViewState extends State<TaskDetailView> {
  final FirebaseService _fs = FirebaseService();
  final _chatController = TextEditingController();
  final _descEditController = TextEditingController();
  StreamSubscription<QuerySnapshot>? _chatSubscription;
  String? _lastMessageId;

  // Edit Description state (mục 4)
  bool _isEditingDesc = false;
  bool _isSavingDesc = false;

  @override
  void initState() {
    super.initState();
    _descEditController.text = widget.taskData['description'] ?? '';

    final String taskId = widget.taskData['id']?.toString() ?? '';

    // Mark task as viewed (mục 6)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (taskId.isNotEmpty && mounted) {
        final userEmail =
            Provider.of<UserProvider>(context, listen: false).currentUserEmail;
        _fs.markTaskViewed(taskId, userEmail);
      }
    });

    // Live chat subscription
    if (taskId.isNotEmpty) {
      _chatSubscription = FirebaseFirestore.instance
          .collection('tasks')
          .doc(taskId)
          .collection('comments')
          .orderBy('sentAt', descending: true)
          .limit(1)
          .snapshots()
          .listen((snapshot) {
        if (snapshot.docs.isNotEmpty) {
          final doc = snapshot.docs.first;
          final msgId = doc.id;
          if (_lastMessageId == null) {
            _lastMessageId = msgId;
          } else if (_lastMessageId != msgId) {
            _lastMessageId = msgId;
            final data = doc.data();
            final senderEmail = data['senderEmail'] ?? '';
            final senderName = data['senderName'] ?? 'Someone';
            final message = data['message'] ?? '';
            if (mounted) {
              final userEmail =
                  Provider.of<UserProvider>(context, listen: false)
                      .currentUserEmail;
              if (senderEmail != userEmail) {
                NotificationService.showInstantNotification(
                  '💬 $senderName',
                  message,
                  id: 100,
                );
              }
            }
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _chatSubscription?.cancel();
    _chatController.dispose();
    _descEditController.dispose();
    super.dispose();
  }

  Future<void> _saveDescription(String taskId) async {
    setState(() => _isSavingDesc = true);
    await _fs.updateTaskDescription(taskId, _descEditController.text.trim());
    if (mounted) {
      setState(() {
        _isSavingDesc = false;
        _isEditingDesc = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('✅ Description updated!'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  Widget _buildStatusChip(String status) {
    Color bg;
    Color fg;
    switch (status) {
      case TaskStatus.inProgress:
        bg = Colors.blue.withOpacity(0.12);
        fg = Colors.blue[700]!;
        break;
      case TaskStatus.review:
        bg = Colors.orange.withOpacity(0.12);
        fg = Colors.orange[700]!;
        break;
      case TaskStatus.done:
        bg = Colors.green.withOpacity(0.12);
        fg = Colors.green[700]!;
        break;
      default:
        bg = Colors.grey.withOpacity(0.12);
        fg = Colors.grey[700]!;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        '${TaskStatus.emoji(status)} ${TaskStatus.label(status)}',
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final String taskId = widget.taskData['id']?.toString() ?? '';
    final String leaderEmail = widget.taskData['createdBy'] ?? '';
    final String currentStatus =
        widget.taskData['status'] ?? TaskStatus.todo;

    // Legacy single fileUrl + new fileUrls array
    final String legacyFileUrl = widget.taskData['fileUrl'] ?? '';
    final List<String> fileUrls =
        List<String>.from(widget.taskData['fileUrls'] ?? []);
    if (legacyFileUrl.isNotEmpty && !fileUrls.contains(legacyFileUrl)) {
      fileUrls.insert(0, legacyFileUrl);
    }

    final bool isUserLeader = leaderEmail == userProvider.currentUserEmail;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Task Details',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A237E),
        elevation: 0,
        actions: [
          // Status Dropdown (mục 7 - quick change)
          if (taskId.isNotEmpty && isUserLeader)
            PopupMenuButton<String>(
              tooltip: 'Change Status',
              icon: const Icon(Icons.swap_horiz_rounded,
                  color: Color(0xFF1A237E)),
              onSelected: (newStatus) async {
                await taskProvider.updateTaskStatus(taskId, newStatus);
                setState(() {
                  widget.taskData['status'] = newStatus;
                });
              },
              itemBuilder: (_) => TaskStatus.all
                  .map((s) => PopupMenuItem(
                        value: s,
                        child: Text(
                            '${TaskStatus.emoji(s)} ${TaskStatus.label(s)}'),
                      ))
                  .toList(),
            ),
          // Delete button (leader only)
          if (taskId.isNotEmpty)
            IconButton(
              icon: Icon(Icons.delete_outline,
                  color: isUserLeader ? Colors.red : Colors.grey),
              onPressed: () async {
                if (!isUserLeader) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('🛡️ Only the Leader can delete tasks!'),
                    backgroundColor: Colors.redAccent,
                  ));
                  return;
                }
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Delete Task?'),
                    content: const Text('This action cannot be undone.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel')),
                      ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red),
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Delete',
                              style: TextStyle(color: Colors.white))),
                    ],
                  ),
                );
                if (confirm == true) {
                  bool deleted = await taskProvider.deleteTask(
                      taskId, userProvider.currentUserEmail);
                  if (deleted && mounted) Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title + Status
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          widget.taskData['title'] ?? 'No Title',
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A237E)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildStatusChip(currentStatus),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Leader: $leaderEmail',
                      style: const TextStyle(
                          fontSize: 11,
                          color: Colors.indigo,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),

                  // ── Description (Edit Mode - mục 4) ─────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('📋 Description',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Color(0xFF1A237E))),
                      if (isUserLeader)
                        TextButton.icon(
                          onPressed: () {
                            setState(() => _isEditingDesc = !_isEditingDesc);
                            if (_isEditingDesc) {
                              _descEditController.text =
                                  widget.taskData['description'] ?? '';
                            }
                          },
                          icon: Icon(
                            _isEditingDesc ? Icons.close : Icons.edit_outlined,
                            size: 14,
                          ),
                          label: Text(
                            _isEditingDesc ? 'Cancel' : 'Edit',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _isEditingDesc
                      ? Column(
                          children: [
                            TextField(
                              controller: _descEditController,
                              maxLines: 5,
                              decoration: InputDecoration(
                                hintText: 'Enter task description...',
                                filled: true,
                                fillColor: Colors.grey[50],
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide:
                                      BorderSide(color: Colors.grey[300]!),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(
                                      color: Color(0xFF1A237E)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1A237E),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                                onPressed: _isSavingDesc
                                    ? null
                                    : () => _saveDescription(taskId),
                                icon: _isSavingDesc
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white))
                                    : const Icon(Icons.save_outlined,
                                        size: 16, color: Colors.white),
                                label: Text(
                                  _isSavingDesc ? 'Saving...' : 'Save Changes',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey[200]!),
                          ),
                          child: Text(
                            widget.taskData['description'] ??
                                'No description provided.',
                            style: const TextStyle(
                                color: Colors.black87,
                                height: 1.5,
                                fontSize: 13),
                          ),
                        ),

                  // ── Attached Files (mục 3) ───────────────────────────
                  if (fileUrls.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text('📎 Attachments',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: Color(0xFF1A237E))),
                    const SizedBox(height: 8),
                    ...fileUrls.map((url) => _FileAttachmentTile(url: url)),
                  ],

                  // ── Report View Status (mục 6) ───────────────────────
                  const SizedBox(height: 20),
                  if (taskId.isNotEmpty)
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('tasks')
                          .doc(taskId)
                          .snapshots(),
                      builder: (context, snap) {
                        if (!snap.hasData || !snap.data!.exists) {
                          return const SizedBox.shrink();
                        }
                        final data =
                            snap.data!.data() as Map<String, dynamic>;
                        final viewedBy = Map<String, dynamic>.from(
                            data['viewedBy'] ?? {});
                        if (viewedBy.isEmpty) return const SizedBox.shrink();

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text('👁️ Viewed by ',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: Color(0xFF1A237E))),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1A237E),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${viewedBy.length}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ),
                                Text(
                                    ' / ${(widget.taskData['assignedTo'] as List? ?? []).length} members',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF1A237E),
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: viewedBy.keys.map((email) {
                                final shortName = email.split('@')[0];
                                return Chip(
                                  avatar: CircleAvatar(
                                    backgroundColor: const Color(0xFF1A237E)
                                        .withOpacity(0.15),
                                    child: Text(
                                      email[0].toUpperCase(),
                                      style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xFF1A237E),
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  label: Text(shortName,
                                      style:
                                          const TextStyle(fontSize: 11)),
                                  padding: EdgeInsets.zero,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                );
                              }).toList(),
                            ),
                          ],
                        );
                      },
                    ),

                  const SizedBox(height: 24),

                  // ── Live Chat Room ──────────────────────────────────
                  const Text('💬 Live Task Chat',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF1A237E))),
                  const SizedBox(height: 8),
                  Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: taskId.isEmpty
                        ? const SizedBox()
                        : StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('tasks')
                                .doc(taskId)
                                .collection('comments')
                                .orderBy('sentAt', descending: false)
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return const Center(
                                    child: CircularProgressIndicator());
                              }
                              final messages = snapshot.data!.docs;
                              if (messages.isEmpty) {
                                return const Center(
                                    child: Text('No messages yet.',
                                        style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 12)));
                              }
                              return ListView.builder(
                                padding: const EdgeInsets.all(8),
                                itemCount: messages.length,
                                itemBuilder: (context, index) {
                                  final msg = messages[index];
                                  final isMe = msg['senderEmail'] ==
                                      userProvider.currentUserEmail;
                                  return Align(
                                    alignment: isMe
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 4),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 8),
                                      constraints: BoxConstraints(
                                          maxWidth: MediaQuery.of(context)
                                                  .size
                                                  .width *
                                              0.65),
                                      decoration: BoxDecoration(
                                        color: isMe
                                            ? const Color(0xFF1A237E)
                                            : Colors.grey[300],
                                        borderRadius: BorderRadius.only(
                                          topLeft: const Radius.circular(12),
                                          topRight: const Radius.circular(12),
                                          bottomLeft: isMe
                                              ? const Radius.circular(12)
                                              : const Radius.circular(0),
                                          bottomRight: isMe
                                              ? const Radius.circular(0)
                                              : const Radius.circular(12),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: isMe
                                            ? CrossAxisAlignment.end
                                            : CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            msg['senderName'] ?? '',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: isMe
                                                  ? Colors.white70
                                                  : Colors.grey[600],
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            msg['message'] ?? '',
                                            style: TextStyle(
                                              color: isMe
                                                  ? Colors.white
                                                  : Colors.black87,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),

          // ── Chat Input ───────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05), blurRadius: 8)
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatController,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: () async {
                    if (_chatController.text.trim().isNotEmpty &&
                        taskId.isNotEmpty) {
                      await _fs.sendTaskMessage(
                        taskId,
                        userProvider.currentUserEmail,
                        userProvider.currentUserName,
                        _chatController.text.trim(),
                      );
                      _chatController.clear();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Color(0xFF1A237E),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── File Attachment Tile ──────────────────────────────────────────────────────
class _FileAttachmentTile extends StatelessWidget {
  final String url;
  const _FileAttachmentTile({required this.url});

  @override
  Widget build(BuildContext context) {
    final isImage = StorageService.isImageUrl(url);
    final fileName = url.split('/').last.split('?').first;
    final shortName = Uri.decodeComponent(fileName).split('_').last;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: isImage
          ? ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                url,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : const SizedBox(
                        height: 100,
                        child: Center(child: CircularProgressIndicator())),
                errorBuilder: (_, __, ___) => _fileTileRow(shortName, url),
              ),
            )
          : InkWell(
              onTap: () => launchUrl(Uri.parse(url)),
              child: _fileTileRow(shortName, url),
            ),
    );
  }

  Widget _fileTileRow(String name, String url) {
    final icon = StorageService.getFileIcon(name);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name.isNotEmpty ? name : 'Attachment',
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.blue),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Icon(Icons.open_in_new, size: 16, color: Colors.grey),
        ],
      ),
    );
  }
}