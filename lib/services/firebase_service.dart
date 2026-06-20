import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- AUTHENTICATION ---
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

  // --- MULTI-WORKSPACE (PROJECT GROUPS) ---
  Future<void> createWorkspace(String name, String creatorEmail) async {
    await _db.collection('workspaces').add({
      'name': name,
      'createdBy': creatorEmail,
      'createdAt': FieldValue.serverTimestamp(),
      'members': [creatorEmail],
    });
  }

  Stream<List<Map<String, dynamic>>> getMyWorkspacesStream(String myEmail) {
    return _db.collection('workspaces')
        .where('members', arrayContains: myEmail)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
      Map<String, dynamic> data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList());
  }

  Future<void> sendWorkspaceInvitation({
    required String fromEmail,
    required String toEmail,
    required String workspaceId,
    required String workspaceName,
  }) async {
    await _db.collection('invitations').add({
      'fromEmail': fromEmail,
      'toEmail': toEmail,
      'workspaceId': workspaceId,
      'workspaceName': workspaceName,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateInvitationStatus(String inviteId, String status, String workspaceId, String toEmail) async {
    await _db.collection('invitations').doc(inviteId).update({'status': status});
    if (status == 'accepted') {
      await _db.collection('workspaces').doc(workspaceId).update({
        'members': FieldValue.arrayUnion([toEmail])
      });
    }
  }

  // --- TASK MANAGEMENT (WORKSPACE-BASED) ---
  Future<void> insertTask({
    required String workspaceId,
    required String title,
    required String description,
    required String fileUrl,
    required int priority,
    required String createdBy,
    required DateTime dueDate,
    required List<String> assignedTo,
  }) async {
    await _db.collection('tasks').add({
      'workspaceId': workspaceId,
      'title': title,
      'description': description,
      'fileUrl': fileUrl,
      'priority': priority,
      'createdBy': createdBy,
      'createdAt': FieldValue.serverTimestamp(),
      'dueDate': Timestamp.fromDate(dueDate),
      'assignedTo': assignedTo,
      'completedBy': [],
    });
  }

  Stream<List<Map<String, dynamic>>> getWorkspaceTasksStream(String workspaceId) {
    return _db.collection('tasks')
        .where('workspaceId', isEqualTo: workspaceId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
      Map<String, dynamic> data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList());
  }

  Future<void> toggleMemberTaskStatus(String taskId, String memberEmail, bool isChecked) async {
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

  // Chức năng phân quyền: Kiểm tra email người yêu cầu xóa có phải Leader tạo Task không
  Future<bool> deleteTaskWithRoleCheck(String taskId, String requestUserEmail) async {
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

  // --- DISCUSSION CHAT ---
  Future<void> sendTaskMessage(String taskId, String senderEmail, String senderName, String message) async {
    await _db.collection('tasks').doc(taskId).collection('comments').add({
      'senderEmail': senderEmail,
      'senderName': senderName,
      'message': message,
      'sentAt': FieldValue.serverTimestamp(),
    });
  }
}