import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/task_provider.dart';
import '../providers/user_provider.dart';
import '../models/task_model.dart';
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please select a Workspace first!')));
      return;
    }

    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    _fileCtrl.clear();
    int selectedPriority = 2;
    DateTime selectedDate = DateTime.now().add(const Duration(days: 3));
    List<String> assignedMembers = [];

    // Lấy danh sách thành viên workspace
    DocumentSnapshot wsDoc = await FirebaseFirestore.instance
        .collection('workspaces')
        .doc(taskProvider.selectedWorkspaceId)
        .get();
    List<String> workspaceMembers =
        List<String>.from((wsDoc.data() as Map?)?['members'] ?? []);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          // Tính trạng thái "Select All"
          bool allSelected =
              workspaceMembers.isNotEmpty &&
                  workspaceMembers
                      .every((e) => assignedMembers.contains(e));

          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Row(
              children: [
                Icon(Icons.add_task, color: Color(0xFF1A237E)),
                SizedBox(width: 8),
                Text('Create Task',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 17)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: 'Task Title *',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Description
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Attachment Button
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (ctx) => Padding(
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(ctx).viewInsets.bottom,
                          ),
                          child: AttachmentSelector(
                            currentUrl: _fileCtrl.text,
                            workspaceId: taskProvider.selectedWorkspaceId,
                            onAttachmentSelected: (url) {
                              setDialogState(() => _fileCtrl.text = url);
                            },
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.attach_file, size: 16),
                    label: Text(
                      _fileCtrl.text.isEmpty
                          ? '📎 Attach File'
                          : '✅ File Attached',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Priority
                  DropdownButtonFormField<int>(
                    value: selectedPriority,
                    decoration: InputDecoration(
                      labelText: 'Priority Level',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 1, child: Text('🔴 HIGH Priority')),
                      DropdownMenuItem(
                          value: 2, child: Text('🟡 MEDIUM Priority')),
                      DropdownMenuItem(
                          value: 3, child: Text('🟢 LOW Priority')),
                    ],
                    onChanged: (val) =>
                        setDialogState(() => selectedPriority = val!),
                  ),
                  const SizedBox(height: 10),

                  // Due Date
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setDialogState(() => selectedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[400]!),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            'Due: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          const Spacer(),
                          const Text('Change',
                              style: TextStyle(
                                  color: Color(0xFF1A237E), fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Assign Members + SELECT ALL (mục 5) ─────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Assign to Members:',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      // SELECT ALL Button
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          backgroundColor: allSelected
                              ? const Color(0xFF1A237E).withOpacity(0.08)
                              : Colors.transparent,
                        ),
                        icon: Icon(
                          allSelected
                              ? Icons.check_box
                              : Icons.check_box_outline_blank,
                          size: 16,
                          color: const Color(0xFF1A237E),
                        ),
                        label: Text(
                          allSelected ? 'Deselect All' : 'Select All',
                          style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF1A237E),
                              fontWeight: FontWeight.bold),
                        ),
                        onPressed: () {
                          setDialogState(() {
                            if (allSelected) {
                              assignedMembers.clear();
                            } else {
                              assignedMembers =
                                  List.from(workspaceMembers);
                            }
                          });
                        },
                      ),
                    ],
                  ),

                  // Member checkboxes
                  ...workspaceMembers.map((email) => CheckboxListTile(
                        dense: true,
                        activeColor: const Color(0xFF1A237E),
                        title: Text(email,
                            style: const TextStyle(fontSize: 12)),
                        value: assignedMembers.contains(email),
                        onChanged: (checked) {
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
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A237E),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  if (titleCtrl.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Title is required!')));
                    return;
                  }
                  if (assignedMembers.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Please assign at least 1 member!')));
                    return;
                  }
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
                  // Lên lịch reminder deadline
                  taskProvider.scheduleDeadlineRemindersForToday();
                  if (mounted) Navigator.pop(context);
                },
                child: const Text('Create Task',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTaskDialog,
        backgroundColor: const Color(0xFF1A237E),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Task',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      wsId != null
                          ? '📋 ${taskProvider.selectedWorkspaceName}'
                          : 'Select Workspace',
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A237E),
                          overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  DropdownButton<String>(
                    value: taskProvider.currentFilter,
                    icon: const Icon(Icons.sort_rounded, size: 20),
                    underline: const SizedBox(),
                    style: const TextStyle(
                        fontSize: 12, color: Colors.black87),
                    items: const [
                      DropdownMenuItem(
                          value: 'Mới nhất',
                          child: Text('🕐 Latest')),
                      DropdownMenuItem(
                          value: 'Gần hết hạn',
                          child: Text('⏰ Near Due')),
                      DropdownMenuItem(
                          value: 'Ưu tiên',
                          child: Text('🔥 Priority')),
                    ],
                    onChanged: (val) {
                      if (val != null) taskProvider.setFilter(val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // ── Status Filter Tabs (mục 7) ─────────────────────────
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    // Tab "All"
                    _StatusChip(
                      label: 'All',
                      count: taskProvider.allTasks.length,
                      isSelected: taskProvider.statusFilter == null,
                      color: Colors.grey[700]!,
                      onTap: () => taskProvider.setStatusFilter(null),
                    ),
                    const SizedBox(width: 6),
                    // Tabs cho từng status
                    ...TaskStatus.all.map((status) {
                      final count = taskProvider.countByStatus(status);
                      Color color;
                      switch (status) {
                        case TaskStatus.todo:
                          color = Colors.grey[600]!;
                          break;
                        case TaskStatus.inProgress:
                          color = Colors.blue[600]!;
                          break;
                        case TaskStatus.review:
                          color = Colors.orange[600]!;
                          break;
                        case TaskStatus.done:
                          color = Colors.green[600]!;
                          break;
                        default:
                          color = Colors.grey;
                      }
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _StatusChip(
                          label:
                              '${TaskStatus.emoji(status)} ${TaskStatus.label(status)}',
                          count: count,
                          isSelected:
                              taskProvider.statusFilter == status,
                          color: color,
                          onTap: () =>
                              taskProvider.setStatusFilter(status),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── Task List ─────────────────────────────────────────────
              Expanded(
                child: taskProvider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : taskProvider.tasks.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.task_alt,
                                    size: 56, color: Colors.grey[300]),
                                const SizedBox(height: 8),
                                Text(
                                  taskProvider.statusFilter != null
                                      ? 'No "${TaskStatus.label(taskProvider.statusFilter!)}" tasks yet.'
                                      : 'No tasks in this workspace.',
                                  style: TextStyle(
                                      color: Colors.grey[500], fontSize: 14),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: taskProvider.tasks.length,
                            itemBuilder: (context, index) {
                              final task = taskProvider.tasks[index];
                              final isBlocked = task.isBlocked(
                                  taskProvider.allTasks);
                              return Stack(
                                children: [
                                  TaskCard(
                                    task: task,
                                    currentUserEmail:
                                        userProvider.currentUserEmail,
                                    onTap: isBlocked
                                        ? () => _showBlockedDialog(task)
                                        : () {
                                            final rawMap = task.toMap();
                                            rawMap['id'] = task.id;
                                            rawMap['workspaceId'] = wsId;
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    TaskDetailView(
                                                        taskData: rawMap),
                                              ),
                                            );
                                          },
                                    onStatusChanged: isBlocked
                                        ? (_) => _showBlockedDialog(task)
                                        : (val) {
                                            taskProvider.toggleMemberStatus(
                                              task.id,
                                              userProvider.currentUserEmail,
                                              val == true,
                                            );
                                          },
                                  ),
                                  // Blocked overlay badge
                                  if (isBlocked)
                                    Positioned(
                                      top: 10,
                                      right: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.orange[700],
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: const Text(
                                          '🔒 Blocked',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                ],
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

  void _showBlockedDialog(TaskModel task) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('🔒 Task Blocked'),
        content: Text(
          '"${task.title}" is blocked by ${task.dependsOn.length} unfinished dependency task(s).\n\nComplete those tasks first to unlock this one.',
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A237E)),
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ─── Status Chip Widget ───────────────────────────────────────────────────────
class _StatusChip extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _StatusChip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isSelected ? color : Colors.grey[300]!, width: 1.5),
          boxShadow: isSelected
              ? [BoxShadow(color: color.withOpacity(0.25), blurRadius: 6)]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : color,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.3)
                    : color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}