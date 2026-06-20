import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/task_provider.dart';
import '../providers/user_provider.dart';
import 'task_detail_view.dart';
import '../widgets/task_card.dart';
import '../widgets/attachment_selector.dart';

class TaskView extends StatefulWidget {
  const TaskView({super.key});
  @override
  State<TaskView> createState() => _TaskViewState();
}

class _TaskViewState extends State<TaskView> {
  final _fileCtrl = TextEditingController();

  void _showAddTaskDialog() async {
    final taskProvider = Provider.of<TaskProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    if (taskProvider.selectedWorkspaceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select a Workspace Group on Home view first!")));
      return;
    }

    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    _fileCtrl.clear();
    int selectedPriority = 2;
    DateTime selectedDate = DateTime.now().add(const Duration(days: 3));
    List<String> assignedMembers = [];

    DocumentSnapshot wsDoc = await FirebaseFirestore.instance.collection('workspaces').doc(taskProvider.selectedWorkspaceId).get();
    List<String> workspaceMembers = List<String>.from(wsDoc.get('members') ?? []);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Create Team Task"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: "Task Title")),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: "Description")),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => AttachmentSelector(
                        currentUrl: _fileCtrl.text,
                        onAttachmentSelected: (url) {
                          setDialogState(() {
                            _fileCtrl.text = url;
                          });
                        },
                      ),
                    );
                  },
                  icon: const Icon(Icons.attach_file, size: 16),
                  label: Text(
                    _fileCtrl.text.isEmpty
                        ? "Select Asset Attachment"
                        : "Attached: ${_fileCtrl.text.substring(0, _fileCtrl.text.length > 25 ? 25 : _fileCtrl.text.length)}...",
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: selectedPriority,
                  decoration: const InputDecoration(labelText: "Priority Level"),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text("HIGH")),
                    DropdownMenuItem(value: 2, child: Text("MEDIUM")),
                    DropdownMenuItem(value: 3, child: Text("LOW")),
                  ],
                  onChanged: (val) => setDialogState(() => selectedPriority = val!),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Due: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    TextButton(
                      onPressed: () async {
                        DateTime? picked = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime.now(), lastDate: DateTime(2030));
                        if (picked != null) setDialogState(() => selectedDate = picked);
                      },
                      child: const Text("Pick Date"),
                    )
                  ],
                ),
                const SizedBox(height: 12),
                const Align(alignment: Alignment.centerLeft, child: Text("Assign to team members:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                ...workspaceMembers.map((email) => CheckboxListTile(
                  title: Text(email, style: const TextStyle(fontSize: 12)),
                  value: assignedMembers.contains(email),
                  dense: true,
                  onChanged: (bool? checked) {
                    setDialogState(() {
                      if (checked == true) {
                        assignedMembers.add(email);
                      } else {
                        assignedMembers.remove(email);
                      }
                    });
                  },
                )),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.isNotEmpty && assignedMembers.isNotEmpty) {
                  await taskProvider.addTask(
                    workspaceId: taskProvider.selectedWorkspaceId!,
                    title: titleCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    fileUrl: _fileCtrl.text.trim(),
                    priority: selectedPriority,
                    createdBy: userProvider.currentUserEmail,
                    dueDate: selectedDate,
                    assignedTo: assignedMembers,
                  );
                  if (mounted) Navigator.pop(context);
                }
              },
              child: const Text("Save"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    final String? wsId = taskProvider.selectedWorkspaceId;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTaskDialog,
        backgroundColor: const Color(0xFF1A237E),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      wsId != null ? "Tasks: ${taskProvider.selectedWorkspaceName}" : "Select Workspace",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A237E), overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  DropdownButton<String>(
                    value: taskProvider.currentFilter,
                    icon: const Icon(Icons.filter_list_rounded),
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: "Mới nhất", child: Text("Latest", style: TextStyle(fontSize: 12))),
                      DropdownMenuItem(value: "Gần hết hạn", child: Text("Near Due", style: TextStyle(fontSize: 12))),
                      DropdownMenuItem(value: "Ưu tiên", child: Text("Priority", style: TextStyle(fontSize: 12))),
                    ],
                    onChanged: (val) {
                      if (val != null) taskProvider.setFilter(val);
                    },
                  )
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: taskProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : taskProvider.tasks.isEmpty
                        ? const Center(child: Text("No tasks in this workspace group."))
                        : ListView.builder(
                            itemCount: taskProvider.tasks.length,
                            itemBuilder: (context, index) {
                              final task = taskProvider.tasks[index];
                              return TaskCard(
                                task: task,
                                currentUserEmail: userProvider.currentUserEmail,
                                onTap: () {
                                  Map<String, dynamic> rawMap = task.toMap();
                                  rawMap['id'] = task.id;
                                  rawMap['workspaceId'] = wsId;
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => TaskDetailView(taskData: rawMap)),
                                  );
                                },
                                onStatusChanged: (val) {
                                  taskProvider.toggleMemberStatus(task.id, userProvider.currentUserEmail, val == true);
                                },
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