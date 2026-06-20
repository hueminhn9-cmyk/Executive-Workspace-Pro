import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../providers/task_provider.dart';
import '../services/firebase_service.dart';

class TeamView extends StatefulWidget {
  const TeamView({super.key});
  @override
  State<TeamView> createState() => _TeamViewState();
}

class _TeamViewState extends State<TeamView> {
  final FirebaseService _fs = FirebaseService();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final taskProvider = Provider.of<TaskProvider>(context);
    final myEmail = userProvider.currentUserEmail;

    if (taskProvider.selectedWorkspaceId == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            "Please select a Project Workspace on Home view first.",
            style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Team: ${taskProvider.selectedWorkspaceName}",
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        hintText: "Enter email to invite to group...",
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide.none),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A237E),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      String targetEmail = _emailController.text.trim();
                      if (targetEmail.isNotEmpty && targetEmail != myEmail) {
                        await _fs.sendWorkspaceInvitation(
                          fromEmail: myEmail,
                          toEmail: targetEmail,
                          workspaceId: taskProvider.selectedWorkspaceId!,
                          workspaceName: taskProvider.selectedWorkspaceName!,
                        );
                        _emailController.clear();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Workspace group invitation dispatched!")),
                          );
                        }
                      }
                    },
                    child: const Icon(Icons.group_add, color: Colors.white),
                  )
                ],
              ),
              const SizedBox(height: 20),

              const Text(
                "📊 Workspace Contribution Graph",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
              ),
              const SizedBox(height: 8),
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('workspaces').doc(taskProvider.selectedWorkspaceId).snapshots(),
                builder: (context, wsSnap) {
                  if (!wsSnap.hasData || !wsSnap.data!.exists) return const SizedBox();
                  List<String> wsMembers = List<String>.from(wsSnap.data!.get('members') ?? []);
                  Map<String, int> contributionMap = {};

                  for (var email in wsMembers) {
                    int completedCount = taskProvider.tasks.where((t) => t.completedBy.contains(email)).length;
                    contributionMap[email] = completedCount;
                  }

                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      children: contributionMap.entries.map((entry) {
                        String shortTag = entry.key.split('@')[0];
                        double percent = taskProvider.tasks.isEmpty ? 0.0 : (entry.value / taskProvider.tasks.length);
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 65,
                                child: Text(
                                  shortTag,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, overflow: TextOverflow.ellipsis),
                                ),
                              ),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: percent,
                                    minHeight: 10,
                                    backgroundColor: Colors.grey[100],
                                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.deepPurple),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "${entry.value} Done",
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.deepPurple),
                              )
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              const Text(
                "📥 Pending Workspace Group Invites",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.indigo),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('invitations')
                      .where('toEmail', isEqualTo: myEmail)
                      .where('status', isEqualTo: 'pending')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Text("No incoming workspace invites.", style: TextStyle(fontSize: 11, color: Colors.grey)),
                      );
                    }
                    return ListView.builder(
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        var doc = snapshot.data!.docs[index];
                        return Card(
                          color: Colors.amber[50],
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: ListTile(
                            dense: true,
                            title: Text(
                              "Invite to Group: [${doc['workspaceName']}]",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                            subtitle: Text("From: ${doc['fromEmail']}", style: const TextStyle(fontSize: 10)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.check, color: Colors.green, size: 18),
                                  onPressed: () => _fs.updateInvitationStatus(doc.id, 'accepted', doc['workspaceId'], myEmail),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, color: Colors.red, size: 18),
                                  onPressed: () => _fs.updateInvitationStatus(doc.id, 'rejected', doc['workspaceId'], myEmail),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}