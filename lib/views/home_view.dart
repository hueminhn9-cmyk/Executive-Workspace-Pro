import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../providers/user_provider.dart';
import 'main_wrapper.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);

    int totalTasks = taskProvider.tasks.length;
    int completedTasks = 0;
    int overdueTasks = 0;
    int inProgressTasks = 0;
    final now = DateTime.now();

    for (var t in taskProvider.tasks) {
      bool isFullyCompleted = t.completedBy.length == t.assignedTo.length && t.assignedTo.isNotEmpty;
      if (isFullyCompleted) {
        completedTasks++;
      } else if (t.dueDate.isBefore(now)) {
        overdueTasks++;
      } else {
        inProgressTasks++;
      }
    }

    double completedPercent = totalTasks > 0 ? (completedTasks / totalTasks) : 0.0;
    double progressPercent = totalTasks > 0 ? (inProgressTasks / totalTasks) : 0.0;
    double overduePercent = totalTasks > 0 ? (overdueTasks / totalTasks) : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios, color: const Color(0xFF1A237E)),
                        onPressed: () {
                          taskProvider.clearWorkspaceSession();
                          Navigator.pop(context);
                        },
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Group: ${taskProvider.selectedWorkspaceName ?? 'N/A'}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
                          Text("User: ${userProvider.currentUserName}", style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              const Text("📊 Workspace Analytics Chart", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 90,
                          height: 90,
                          child: CircularProgressIndicator(
                            value: completedPercent,
                            strokeWidth: 10,
                            backgroundColor: Colors.grey[100],
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.greenAccent),
                          ),
                        ),
                        SizedBox(
                          width: 68,
                          height: 68,
                          child: CircularProgressIndicator(
                            value: progressPercent,
                            strokeWidth: 8,
                            backgroundColor: Colors.transparent,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.orangeAccent),
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: CircularProgressIndicator(
                            value: overduePercent,
                            strokeWidth: 6,
                            backgroundColor: Colors.transparent,
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.redAccent),
                          ),
                        ),
                        Text("$totalTasks\nTasks", textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)))
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildChartLegend(Colors.greenAccent, "Completed", "${(completedPercent * 100).toInt()}%"),
                        const SizedBox(height: 6),
                        _buildChartLegend(Colors.orangeAccent, "In Progress", "${(progressPercent * 100).toInt()}%"),
                        const SizedBox(height: 6),
                        _buildChartLegend(Colors.redAccent, "Overdue ⚠️", "${(overduePercent * 100).toInt()}%"),
                      ],
                    )
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  _buildStatCard("Total Tasks", totalTasks.toString(), Icons.assignment_outlined, Colors.blue),
                  const SizedBox(width: 16),
                  _buildStatCard("Pending", (overdueTasks + inProgressTasks).toString(), Icons.pending_actions_rounded, Colors.orange),
                ],
              ),
              const SizedBox(height: 24),

              const Text("Quick Navigation Within Group", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildGridButton(context, Icons.task_alt_rounded, "Tasks List", Colors.indigo, 1),
                  const SizedBox(width: 16),
                  _buildGridButton(context, Icons.people_outline, "Manage Team", Colors.purple, 3),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartLegend(Color color, String title, String value) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.black54)),
        const SizedBox(width: 6),
        Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1A237E)))
      ],
    );
  }

  Widget _buildStatCard(String title, String count, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(count.padLeft(2, '0'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
                Text(title, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildGridButton(BuildContext context, IconData icon, String label, Color color, int targetIndex) {
    return Expanded(
      child: InkWell(
        onTap: () => MainWrapper.changeTab(context, targetIndex),
        child: Container(
          height: 50,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.2))),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}