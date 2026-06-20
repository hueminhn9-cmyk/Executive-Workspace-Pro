import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../providers/user_provider.dart';
import '../widgets/task_card.dart';
import 'task_detail_view.dart';

class CalendarView extends StatefulWidget {
  const CalendarView({super.key});

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);

    // Lọc danh sách công việc có ngày trùng với ngày đang chọn trên Lịch
    final activeTasks = taskProvider.tasks.where((task) {
      return task.dueDate.year == _selectedDate.year &&
          task.dueDate.month == _selectedDate.month &&
          task.dueDate.day == _selectedDate.day;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
              ),
              child: CalendarDatePicker(
                initialDate: _selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
                onDateChanged: (date) {
                  setState(() { _selectedDate = date; });
                },
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Schedule Tasks",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)),
                ),
              ),
            ),

            Expanded(
              child: activeTasks.isEmpty
                  ? const Center(child: Text("No tasks for this schedule.", style: TextStyle(color: Colors.grey)))
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: activeTasks.length,
                itemBuilder: (context, index) {
                  final task = activeTasks[index];

                  return TaskCard(
                    task: task,
                    currentUserEmail: userProvider.currentUserEmail,
                    onTap: () {
                      Map<String, dynamic> rawMap = task.toMap();
                      rawMap['id'] = task.id;
                      rawMap['workspaceId'] = taskProvider.selectedWorkspaceId;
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
    );
  }
}