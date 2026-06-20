import 'package:flutter/material.dart';
import '../models/task_model.dart';

class TaskCard extends StatelessWidget {
  final TaskModel task;
  final String currentUserEmail;
  final VoidCallback onTap;
  final ValueChanged<bool?> onStatusChanged;

  const TaskCard({
    super.key,
    required this.task,
    required this.currentUserEmail,
    required this.onTap,
    required this.onStatusChanged,
  });

  Color _getPriorityColor(int priority) {
    if (priority == 1) return const Color(0xFFEF5350); // Red
    if (priority == 2) return const Color(0xFFFFB74D); // Orange
    return const Color(0xFF66BB6A); // Green
  }

  String _getPriorityLabel(int priority) {
    if (priority == 1) return 'HIGH';
    if (priority == 2) return 'MEDIUM';
    return 'LOW';
  }

  @override
  Widget build(BuildContext context) {
    final remainingDays = task.dueDate.difference(DateTime.now()).inDays;
    final isUrgent = remainingDays <= 2 && !task.completedBy.contains(currentUserEmail);
    final isTaskFullyCompleted =
        task.completedBy.length == task.assignedTo.length && task.assignedTo.isNotEmpty;
    final mySubStatus = task.completedBy.contains(currentUserEmail);
    final isAmILeader = task.createdBy == currentUserEmail;

    return Opacity(
      opacity: isTaskFullyCompleted ? 0.55 : 1.0,
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: isUrgent ? 3 : 1,
        shadowColor: isUrgent ? Colors.redAccent.withOpacity(0.2) : Colors.black12,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Priority Indicator
                Container(
                  width: 6,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _getPriorityColor(task.priority),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 14),
                // Main Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1A237E),
                                decoration: isTaskFullyCompleted ? TextDecoration.lineThrough : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Priority Tag
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getPriorityColor(task.priority).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _getPriorityLabel(task.priority),
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: _getPriorityColor(task.priority),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          // Role Badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isAmILeader ? const Color(0xFFE8EAF6) : const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isAmILeader ? "Leader" : "Member",
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                                color: isAmILeader ? const Color(0xFF1A237E) : Colors.grey[600],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Due Date
                      Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 12,
                            color: isUrgent ? const Color(0xFFEF5350) : Colors.grey[500],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Due Date: ${task.dueDate.day}/${task.dueDate.month}/${task.dueDate.year}",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isUrgent ? FontWeight.bold : FontWeight.normal,
                              color: isUrgent ? const Color(0xFFEF5350) : Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Progress Bar
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: task.assignedTo.isEmpty
                                    ? 0
                                    : (task.completedBy.length / task.assignedTo.length),
                                minHeight: 4,
                                backgroundColor: const Color(0xFFECEFF1),
                                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1A237E)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "${task.completedBy.length}/${task.assignedTo.length}",
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A237E),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Trailing Checkbox
                Checkbox(
                  activeColor: const Color(0xFF1A237E),
                  value: mySubStatus,
                  onChanged: onStatusChanged,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
