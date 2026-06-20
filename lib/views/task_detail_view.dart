import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../services/firebase_service.dart';
import '../providers/user_provider.dart';
import '../providers/task_provider.dart';
import '../services/notification_service.dart';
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
  StreamSubscription<QuerySnapshot>? _chatSubscription;
  String? _lastMessageId;

  @override
  void initState() {
    super.initState();
    final String taskId = widget.taskData['id']?.toString() ?? '';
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

            final userProvider = Provider.of<UserProvider>(context, listen: false);
            if (senderEmail != userProvider.currentUserEmail) {
              NotificationService.showInstantNotification(
                "New comment from $senderName",
                message,
                id: 100,
              );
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final String taskId = widget.taskData['id']?.toString() ?? '';
    final String workspaceId = widget.taskData['workspaceId']?.toString() ?? '';
    final String leaderEmail = widget.taskData['createdBy'] ?? '';
    final String fileAttachmentUrl = widget.taskData['fileUrl'] ?? '';

    // --- LOGIC PHÂN QUYỀN VIP: KIỂM TRA TÀI KHOẢN CÓ PHẢI LEADER HAY KHÔNG ---
    bool isUserLeader = leaderEmail == userProvider.currentUserEmail;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Project Details"),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A237E),
        elevation: 0,
        actions: [
          if (taskId.isNotEmpty)
            IconButton(
              icon: Icon(Icons.delete_outline, color: isUserLeader ? Colors.red : Colors.grey),
              onPressed: () async {
                // Thực thi chặn xử lý và gửi thông điệp cảnh báo bảo mật
                if (!isUserLeader) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("🛡️ Security Error: Only group Leader possesses deletion rights!"),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                  return; // Ngăn chặn xóa
                }

                bool isDeleted = await taskProvider.deleteTask(taskId, userProvider.currentUserEmail);
                if (isDeleted && mounted) {
                  Navigator.pop(context);
                }
              },
            )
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
                  Text(widget.taskData['title'] ?? "No Title", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
                  const SizedBox(height: 6),
                  Text("Assigned by Leader: $leaderEmail", style: const TextStyle(fontSize: 11, color: Colors.indigo, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 14),
                  const Text("📋 Task Objective Description:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1A237E))),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[200]!)),
                    child: Text(widget.taskData['description'] ?? "No descriptions provided.", style: const TextStyle(color: Colors.black87, height: 1.4, fontSize: 13)),
                  ),

                  if (fileAttachmentUrl.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text("📎 Attached Asset Attachment:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1A237E))),
                    const SizedBox(height: 8),
                    fileAttachmentUrl.startsWith('http')
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        fileAttachmentUrl,
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => Container(padding: const EdgeInsets.all(12), color: Colors.grey[100], child: Text(fileAttachmentUrl, style: const TextStyle(color: Colors.blue, fontSize: 11))),
                      ),
                    )
                        : Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.indigo[50], borderRadius: BorderRadius.circular(10)),
                      child: Row(children: [const Icon(Icons.insert_drive_file, color: Colors.indigo), const SizedBox(width: 8), Expanded(child: Text(fileAttachmentUrl, style: const TextStyle(fontSize: 12)))]),
                    ),
                  ],
                  const SizedBox(height: 24),

                  // 💬 PHÒNG CHAT THẢO LUẬN KHÉP KÍN TRONG TỪNG CÔNG VIỆC REAL-TIME (Ý tưởng 1)
                  const Text("💬 Live Task Chat Room", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF1A237E))),
                  const SizedBox(height: 8),
                  Container(
                    height: 180,
                    decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.grey[200]!)),
                    child: taskId.isEmpty
                        ? const SizedBox()
                        : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('tasks').doc(taskId).collection('comments').orderBy('sentAt', descending: false).snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                        var messages = snapshot.data!.docs;
                        if (messages.isEmpty) return const Center(child: Text("No live discussions yet. Type a text message below!", style: TextStyle(fontSize: 11, color: Colors.grey)));
                        return ListView.builder(
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            var msg = messages[index];
                            bool isMe = msg['senderEmail'] == userProvider.currentUserEmail;
                            return Align(
                              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: isMe ? const Color(0xFF1A237E) : Colors.grey[300],
                                    borderRadius: BorderRadius.only(
                                      topLeft: const Radius.circular(12),
                                      topRight: const Radius.circular(12),
                                      bottomLeft: isMe ? const Radius.circular(12) : const Radius.circular(0),
                                      bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(12),
                                    )
                                ),
                                child: Text("${msg['senderName']}: ${msg['message']}", style: TextStyle(color: isMe ? Colors.white : Colors.black, fontSize: 12)),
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _chatController, decoration: const InputDecoration(hintText: "Type a workspace team message...", border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)))))),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFF1A237E)),
                  onPressed: () async {
                    if (_chatController.text.trim().isNotEmpty && taskId.isNotEmpty && workspaceId.isNotEmpty) {
                      await _fs.sendTaskMessage(taskId, userProvider.currentUserEmail, userProvider.currentUserName, _chatController.text.trim());
                      _chatController.clear();
                    }
                  },
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}