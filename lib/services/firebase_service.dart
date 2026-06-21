import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/personal_event_model.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ═══════════════════════════════════════════════════════
  //  AUTHENTICATION
  // ═══════════════════════════════════════════════════════

  Future<void> registerUser(User user) async {
    await _db.collection('users').doc(user.email).set({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'fullname': user.fullName,
      'email': user.email,
      'password': user.password,
      'status': user.status,
      'avatar_url': user.avatarUrl,
      'job_title': user.jobTitle,
      'department': user.department,
      'bio': user.bio,
      'phone_number': user.phoneNumber,
      'fcm_token': '', // Dành cho FCM sau này
    });
  }

  Future<User?> checkLogin(String email, String password) async {
    DocumentSnapshot doc = await _db.collection('users').doc(email).get();
    if (doc.exists) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      if (data['password'] == password) {
        return User.fromMap(data);
      }
    }
    return null;
  }

  Future<bool> updateUserProfileWithVerification({
    required String email,
    required String currentPassword,
    required String newName,
    required String newPassword,
  }) async {
    DocumentReference userRef = _db.collection('users').doc(email);
    DocumentSnapshot doc = await userRef.get();
    if (doc.exists) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      if (data['password'] == currentPassword) {
        await userRef.update({
          'fullname': newName,
          'password': newPassword.isNotEmpty ? newPassword : currentPassword,
        });
        return true;
      }
    }
    return false;
  }

  Future<bool> updateUserProfileFull({
    required String email,
    required String currentPassword,
    required String newName,
    required String newPassword,
    required String avatarUrl,
    required String jobTitle,
    required String department,
    required String bio,
    required String phoneNumber,
  }) async {
    DocumentReference userRef = _db.collection('users').doc(email);
    DocumentSnapshot doc = await userRef.get();
    if (doc.exists) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      if (data['password'] == currentPassword) {
        await userRef.update({
          'fullname': newName,
          'password': newPassword.isNotEmpty ? newPassword : currentPassword,
          'avatar_url': avatarUrl,
          'job_title': jobTitle,
          'department': department,
          'bio': bio,
          'phone_number': phoneNumber,
        });
        return true;
      }
    }
    return false;
  }

  // ═══════════════════════════════════════════════════════
  //  WORKSPACE MANAGEMENT
  // ═══════════════════════════════════════════════════════

  Future<void> createWorkspace(String name, String creatorEmail) async {
    await _db.collection('workspaces').add({
      'name': name,
      'createdBy': creatorEmail,
      'createdAt': FieldValue.serverTimestamp(),
      'members': [creatorEmail],
    });
  }

  Stream<List<Map<String, dynamic>>> getMyWorkspacesStream(String myEmail) {
    return _db
        .collection('workspaces')
        .where('members', arrayContains: myEmail)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              Map<String, dynamic> data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList());
  }

  // ═══════════════════════════════════════════════════════
  //  INVITATION SYSTEM
  // ═══════════════════════════════════════════════════════

  Future<void> sendWorkspaceInvitation({
    required String fromEmail,
    required String toEmail,
    required String workspaceId,
    required String workspaceName,
  }) async {
    // Kiểm tra xem đã gửi lời mời pending chưa
    final existing = await _db
        .collection('invitations')
        .where('toEmail', isEqualTo: toEmail)
        .where('workspaceId', isEqualTo: workspaceId)
        .where('status', isEqualTo: 'pending')
        .get();

    if (existing.docs.isNotEmpty) return; // Đã có lời mời pending rồi

    await _db.collection('invitations').add({
      'fromEmail': fromEmail,
      'toEmail': toEmail,
      'workspaceId': workspaceId,
      'workspaceName': workspaceName,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateInvitationStatus(
      String inviteId, String status, String workspaceId, String toEmail) async {
    await _db.collection('invitations').doc(inviteId).update({'status': status});
    if (status == 'accepted') {
      await _db.collection('workspaces').doc(workspaceId).update({
        'members': FieldValue.arrayUnion([toEmail])
      });
    }
  }

  /// Stream lời mời ĐANG CHỜ của tôi (dùng trên WorkspaceSelectScreen)
  Stream<QuerySnapshot> getMyPendingInvitesStream(String myEmail) {
    return _db
        .collection('invitations')
        .where('toEmail', isEqualTo: myEmail)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  /// Stream lịch sử lời mời TÔI ĐÃ GỬI từ workspace cụ thể
  Stream<QuerySnapshot> getSentInvitationsStream(String workspaceId, String fromEmail) {
    return _db
        .collection('invitations')
        .where('workspaceId', isEqualTo: workspaceId)
        .where('fromEmail', isEqualTo: fromEmail)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // ═══════════════════════════════════════════════════════
  //  TASK MANAGEMENT
  // ═══════════════════════════════════════════════════════

  Future<void> insertTask({
    required String workspaceId,
    required String title,
    required String description,
    required String fileUrl,         // legacy: single URL
    required List<String> fileUrls,  // new: multiple URLs
    required int priority,
    required String createdBy,
    required DateTime dueDate,
    required List<String> assignedTo,
    List<String>? dependsOn,
  }) async {
    // Merge fileUrl cũ vào fileUrls nếu có
    final allUrls = [...fileUrls];
    if (fileUrl.isNotEmpty && !allUrls.contains(fileUrl)) {
      allUrls.insert(0, fileUrl);
    }

    await _db.collection('tasks').add({
      'workspaceId': workspaceId,
      'title': title,
      'description': description,
      'fileUrl': allUrls.isNotEmpty ? allUrls.first : '',
      'fileUrls': allUrls,
      'priority': priority,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'dueDate': Timestamp.fromDate(dueDate),
      'assignedTo': assignedTo,
      'completedBy': [],
      'status': 'todo',
      'dependsOn': dependsOn ?? [],
      'viewedBy': {},
    });
  }

  Stream<List<Map<String, dynamic>>> getWorkspaceTasksStream(String workspaceId) {
    return _db
        .collection('tasks')
        .where('workspaceId', isEqualTo: workspaceId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              Map<String, dynamic> data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList());
  }

  Future<void> toggleMemberTaskStatus(
      String taskId, String memberEmail, bool isChecked) async {
    DocumentReference taskRef = _db.collection('tasks').doc(taskId);
    if (isChecked) {
      await taskRef.update({
        'completedBy': FieldValue.arrayUnion([memberEmail])
      });
    } else {
      await taskRef.update({
        'completedBy': FieldValue.arrayRemove([memberEmail])
      });
    }
  }

  /// Cập nhật trạng thái Kanban của Task
  Future<void> updateTaskStatus(String taskId, String newStatus) async {
    await _db.collection('tasks').doc(taskId).update({'status': newStatus});
  }

  /// Cập nhật mô tả Task (Edit Description - mục 4)
  Future<void> updateTaskDescription(String taskId, String newDescription) async {
    await _db
        .collection('tasks')
        .doc(taskId)
        .update({'description': newDescription});
  }

  /// Thêm URL file vào danh sách fileUrls của Task
  Future<void> addTaskFileUrl(String taskId, String url) async {
    await _db.collection('tasks').doc(taskId).update({
      'fileUrls': FieldValue.arrayUnion([url]),
      'fileUrl': url, // cập nhật fileUrl legacy
    });
  }

  /// Xóa URL file khỏi danh sách fileUrls của Task
  Future<void> removeTaskFileUrl(String taskId, String url) async {
    await _db.collection('tasks').doc(taskId).update({
      'fileUrls': FieldValue.arrayRemove([url]),
    });
  }

  /// Ghi lại việc user đã xem Task (Report View Status - mục 6)
  Future<void> markTaskViewed(String taskId, String viewerEmail) async {
    await _db.collection('tasks').doc(taskId).update({
      'viewedBy.$viewerEmail': FieldValue.serverTimestamp(),
    });
  }

  /// Cập nhật task dependencies (mục 8)
  Future<void> updateTaskDependencies(
      String taskId, List<String> dependsOn) async {
    await _db
        .collection('tasks')
        .doc(taskId)
        .update({'dependsOn': dependsOn});
  }

  Future<bool> deleteTaskWithRoleCheck(
      String taskId, String requestUserEmail) async {
    DocumentReference taskRef = _db.collection('tasks').doc(taskId);
    DocumentSnapshot doc = await taskRef.get();
    if (doc.exists) {
      String creator = doc.get('createdBy') ?? '';
      if (creator == requestUserEmail) {
        await taskRef.delete();
        return true;
      }
    }
    return false;
  }

  // ═══════════════════════════════════════════════════════
  //  DISCUSSION CHAT
  // ═══════════════════════════════════════════════════════

  Future<void> sendTaskMessage(
      String taskId, String senderEmail, String senderName, String message) async {
    await _db
        .collection('tasks')
        .doc(taskId)
        .collection('comments')
        .add({
      'senderEmail': senderEmail,
      'senderName': senderName,
      'message': message,
      'sentAt': FieldValue.serverTimestamp(),
    });
  }

  // ═══════════════════════════════════════════════════════
  //  PERSONAL CALENDAR (mục 10)
  // ═══════════════════════════════════════════════════════

  /// Tạo sự kiện cá nhân mới
  Future<String> createPersonalEvent(PersonalEvent event) async {
    final docRef = await _db
        .collection('personal_events')
        .doc(event.ownerEmail)
        .collection('events')
        .add(event.toMap());
    return docRef.id;
  }

  /// Stream danh sách sự kiện cá nhân
  Stream<List<PersonalEvent>> getPersonalEventsStream(String ownerEmail) {
    return _db
        .collection('personal_events')
        .doc(ownerEmail)
        .collection('events')
        .orderBy('startTime')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => PersonalEvent.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Xóa sự kiện cá nhân
  Future<void> deletePersonalEvent(String ownerEmail, String eventId) async {
    await _db
        .collection('personal_events')
        .doc(ownerEmail)
        .collection('events')
        .doc(eventId)
        .delete();
  }

  /// Cập nhật sự kiện cá nhân
  Future<void> updatePersonalEvent(
      String ownerEmail, String eventId, Map<String, dynamic> data) async {
    await _db
        .collection('personal_events')
        .doc(ownerEmail)
        .collection('events')
        .doc(eventId)
        .update(data);
  }
}