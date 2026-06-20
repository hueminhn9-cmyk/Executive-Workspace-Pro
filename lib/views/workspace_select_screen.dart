import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../providers/user_provider.dart';
import '../services/firebase_service.dart';
import 'main_wrapper.dart';
import 'login_screen.dart';

class WorkspaceSelectScreen extends StatelessWidget {
  const WorkspaceSelectScreen({super.key});

  void _showCreateWorkspaceDialog(BuildContext context, String myEmail) {
    final nameCtrl = TextEditingController();
    final fs = FirebaseService();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Create New Workspace Group"),
        content: TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: "Enter workspace name")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isNotEmpty) {
                await fs.createWorkspace(nameCtrl.text.trim(), myEmail);
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text("Create"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (taskProvider.myWorkspaces.isEmpty && !taskProvider.isLoading && taskProvider.selectedWorkspaceId == null) {
        taskProvider.initWorkspacesListener(userProvider.currentUserEmail);
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      appBar: AppBar(
        title: const Text("Select Workspace Team", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              taskProvider.clearWorkspaceSession();
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
            },
          )
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Welcome back, ${userProvider.currentUserName}",
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
              ),
              Text("Account: ${userProvider.currentUserEmail}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Your Joined Groups (${taskProvider.myWorkspaces.length})",
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A237E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: () => _showCreateWorkspaceDialog(context, userProvider.currentUserEmail),
                    icon: const Icon(Icons.add, color: Colors.white, size: 16),
                    label: const Text("New Group", style: TextStyle(color: Colors.white, fontSize: 11)),
                  )
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: taskProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : taskProvider.myWorkspaces.isEmpty
                    ? const Center(child: Text("You have not joined any workspace groups yet.", style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                  itemCount: taskProvider.myWorkspaces.length,
                  itemBuilder: (context, index) {
                    var ws = taskProvider.myWorkspaces[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 2,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: const Color(0xFF1A237E).withOpacity(0.1), shape: BoxShape.circle),
                          child: const Icon(Icons.group, color: Color(0xFF1A237E)),
                        ),
                        title: Text(
                          ws['name'] ?? 'Unnamed Project',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E), fontSize: 16),
                        ),
                        subtitle: Text("Leader: ${ws['createdBy']}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF1A237E)),
                        onTap: () {
                          taskProvider.selectWorkspace(ws['id'], ws['name']);
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const MainWrapper()));
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}