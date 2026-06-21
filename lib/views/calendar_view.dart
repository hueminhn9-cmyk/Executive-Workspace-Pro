import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/task_provider.dart';
import '../providers/user_provider.dart';
import '../providers/personal_event_provider.dart';
import '../models/personal_event_model.dart';
import '../models/task_model.dart';
import '../widgets/task_card.dart';
import 'task_detail_view.dart';
import 'package:intl/intl.dart';

class CalendarView extends StatefulWidget {
  const CalendarView({super.key});
  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    final eventProvider = Provider.of<PersonalEventProvider>(context);

    // Init events listener nếu chưa làm
    WidgetsBinding.instance.addPostFrameCallback((_) {
      eventProvider.initEventsListener(userProvider.currentUserEmail);
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              color: const Color(0xFFF4F7FE),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '📅 Schedule & Calendar',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A237E)),
                  ),
                  Text(
                    DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.grey,
                      labelStyle: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 12),
                      indicator: BoxDecoration(
                        color: const Color(0xFF1A237E),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      tabs: [
                        Tab(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('⏰ Upcoming Tasks'),
                              const SizedBox(width: 4),
                              _buildBadge(_getUpcomingTasksCount(taskProvider)),
                            ],
                          ),
                        ),
                        Tab(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('🗓️ Personal Calendar'),
                              const SizedBox(width: 4),
                              _buildBadge(eventProvider.events.length),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),

            // ── Tab Content ────────────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // ── Tab 1: Upcoming Tasks ──────────────────────────
                  _UpcomingTasksTab(
                    taskProvider: taskProvider,
                    userProvider: userProvider,
                  ),

                  // ── Tab 2: Personal Calendar ───────────────────────
                  _PersonalCalendarTab(
                    eventProvider: eventProvider,
                    userProvider: userProvider,
                    selectedDay: _selectedDay,
                    onDaySelected: (day) =>
                        setState(() => _selectedDay = day),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _getUpcomingTasksCount(TaskProvider tp) {
    final now = DateTime.now();
    return tp.allTasks
        .where((t) => t.dueDate.isAfter(now) && !t.isFullyCompleted)
        .length;
  }

  Widget _buildBadge(int count) {
    if (count == 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.orange,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
            color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
      ),
    );
  }
}

// ─── Upcoming Tasks Tab ───────────────────────────────────────────────────────
class _UpcomingTasksTab extends StatelessWidget {
  final TaskProvider taskProvider;
  final UserProvider userProvider;

  const _UpcomingTasksTab(
      {required this.taskProvider, required this.userProvider});

  List<TaskModel> get _upcoming {
    return taskProvider.allTasks
        .where((t) => !t.isFullyCompleted)
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  }

  String _getDueDateLabel(DateTime date) {
    final now = DateTime.now();
    final diff = date.difference(DateTime(now.year, now.month, now.day)).inDays;
    if (diff < 0) return '🔴 Overdue by ${diff.abs()} day(s)';
    if (diff == 0) return '🟠 Due TODAY';
    if (diff == 1) return '🟡 Due TOMORROW';
    if (diff <= 3) return '🟡 Due in $diff days';
    return '🟢 Due in $diff days';
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = _upcoming;

    if (upcoming.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, size: 60, color: Colors.green),
            SizedBox(height: 12),
            Text('All caught up! 🎉',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green)),
            SizedBox(height: 4),
            Text('No upcoming or overdue tasks.',
                style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: upcoming.length,
      itemBuilder: (context, index) {
        final task = upcoming[index];
        final label = _getDueDateLabel(task.dueDate);
        final isOverdue = task.dueDate.isBefore(DateTime.now());

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (index == 0 ||
                !_isSameDay(upcoming[index - 1].dueDate, task.dueDate))
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isOverdue ? Colors.red : const Color(0xFF1A237E),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('d MMM yyyy').format(task.dueDate),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isOverdue ? Colors.red : Colors.grey[600],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(label,
                        style: TextStyle(
                            fontSize: 10,
                            color: isOverdue ? Colors.red : Colors.grey)),
                  ],
                ),
              ),
            TaskCard(
              task: task,
              currentUserEmail: userProvider.currentUserEmail,
              onTap: () {
                final rawMap = task.toMap();
                rawMap['id'] = task.id;
                rawMap['workspaceId'] = taskProvider.selectedWorkspaceId;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => TaskDetailView(taskData: rawMap)),
                );
              },
              onStatusChanged: (val) {
                taskProvider.toggleMemberStatus(
                    task.id, userProvider.currentUserEmail, val == true);
              },
            ),
          ],
        );
      },
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

// ─── Personal Calendar Tab ────────────────────────────────────────────────────
class _PersonalCalendarTab extends StatelessWidget {
  final PersonalEventProvider eventProvider;
  final UserProvider userProvider;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onDaySelected;

  const _PersonalCalendarTab({
    required this.eventProvider,
    required this.userProvider,
    required this.selectedDay,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    final eventsToday = eventProvider.getEventsForDay(selectedDay);

    return Column(
      children: [
        // ── Mini Horizontal Day Picker ──────────────────────────────
        Container(
          height: 80,
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: _HorizontalDayPicker(
            selectedDay: selectedDay,
            events: eventProvider.events,
            onDaySelected: onDaySelected,
          ),
        ),
        const SizedBox(height: 8),

        // ── Events for Selected Day ─────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${eventsToday.length} event(s) on ${DateFormat('d MMM').format(selectedDay)}',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A237E),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                onPressed: () => _showCreateEventDialog(context,
                    eventProvider, userProvider.currentUserEmail, selectedDay),
                icon: const Icon(Icons.add, color: Colors.white, size: 14),
                label: const Text('Add Event',
                    style: TextStyle(color: Colors.white, fontSize: 11)),
              ),
            ],
          ),
        ),
        Expanded(
          child: eventsToday.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.event_available,
                          size: 48, color: Colors.grey[300]),
                      const SizedBox(height: 8),
                      Text(
                        'No personal events on ${DateFormat('d MMM').format(selectedDay)}',
                        style: TextStyle(color: Colors.grey[500], fontSize: 13),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  itemCount: eventsToday.length,
                  itemBuilder: (context, index) {
                    final event = eventsToday[index];
                    return _PersonalEventCard(
                      event: event,
                      onDelete: () => eventProvider.deleteEvent(event.id),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showCreateEventDialog(
    BuildContext context,
    PersonalEventProvider eventProvider,
    String ownerEmail,
    DateTime initialDate,
  ) {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime startTime = DateTime(
        initialDate.year, initialDate.month, initialDate.day, 9, 0);
    DateTime endTime = startTime.add(const Duration(hours: 1));
    int reminderMinutes = 30;
    String colorHex = '#3D5AFE';
    bool isAllDay = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('📅 New Personal Event',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'Event Title *',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Notes (optional)',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 10),

                // All Day Toggle
                Row(
                  children: [
                    const Text('All Day', style: TextStyle(fontSize: 13)),
                    const Spacer(),
                    Switch(
                      value: isAllDay,
                      activeColor: const Color(0xFF1A237E),
                      onChanged: (v) => setS(() => isAllDay = v),
                    ),
                  ],
                ),

                if (!isAllDay) ...[
                  // Start Time
                  _TimePickerRow(
                    label: 'Start Time',
                    time: startTime,
                    onTap: () async {
                      final t = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(startTime),
                      );
                      if (t != null) {
                        setS(() {
                          startTime = DateTime(startTime.year, startTime.month,
                              startTime.day, t.hour, t.minute);
                          if (endTime.isBefore(startTime)) {
                            endTime = startTime
                                .add(const Duration(hours: 1));
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 6),
                  // End Time
                  _TimePickerRow(
                    label: 'End Time',
                    time: endTime,
                    onTap: () async {
                      final t = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(endTime),
                      );
                      if (t != null) {
                        setS(() => endTime = DateTime(endTime.year,
                            endTime.month, endTime.day, t.hour, t.minute));
                      }
                    },
                  ),
                ],
                const SizedBox(height: 10),

                // Reminder
                DropdownButtonFormField<int>(
                  value: reminderMinutes,
                  decoration: InputDecoration(
                    labelText: '🔔 Reminder',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  items: kReminderOptions
                      .map((opt) => DropdownMenuItem<int>(
                            value: opt['minutes'] as int,
                            child: Text(opt['label'] as String,
                                style: const TextStyle(fontSize: 13)),
                          ))
                      .toList(),
                  onChanged: (v) => setS(() => reminderMinutes = v!),
                ),
                const SizedBox(height: 10),

                // Color Picker
                const Text('Event Color:',
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: kEventColorPresets.map((c) {
                    final hex = c['hex']!;
                    final colorVal =
                        int.parse('FF${hex.replaceAll('#', '')}', radix: 16);
                    final isSelected = colorHex == hex;
                    return GestureDetector(
                      onTap: () => setS(() => colorHex = hex),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(colorVal),
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(
                                  color: Colors.black, width: 2.5)
                              : null,
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: Color(colorVal).withOpacity(0.5),
                                    blurRadius: 6,
                                  )
                                ]
                              : null,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 14)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A237E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                if (titleCtrl.text.isEmpty) return;
                final event = PersonalEvent(
                  id: '',
                  ownerEmail: ownerEmail,
                  title: titleCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  startTime: startTime,
                  endTime: endTime,
                  isAllDay: isAllDay,
                  reminderMinutes: reminderMinutes,
                  colorHex: colorHex,
                  createdAt: DateTime.now(),
                );
                await eventProvider.createEvent(event);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Event',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Personal Event Card ──────────────────────────────────────────────────────
class _PersonalEventCard extends StatelessWidget {
  final PersonalEvent event;
  final VoidCallback onDelete;

  const _PersonalEventCard({required this.event, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final color = Color(event.colorValue);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: color, width: 4)),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 2))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF1A237E)),
                  ),
                  if (event.description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        event.description,
                        style:
                            TextStyle(fontSize: 11, color: Colors.grey[600]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.access_time,
                          size: 12, color: Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text(
                        event.isAllDay
                            ? 'All Day'
                            : '${DateFormat('HH:mm').format(event.startTime)} — ${DateFormat('HH:mm').format(event.endTime)}',
                        style:
                            TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                      if (event.reminderMinutes >= 0) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.notifications_outlined,
                            size: 12, color: color),
                        const SizedBox(width: 2),
                        Text(
                          event.reminderMinutes == 0
                              ? 'At time'
                              : '${event.reminderMinutes} min before',
                          style: TextStyle(
                              fontSize: 10,
                              color: color,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: Colors.red, size: 20),
              onPressed: () => showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Delete Event?'),
                  content: Text(
                      'Remove "${event.title}" from your calendar?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel')),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red),
                      onPressed: () {
                        Navigator.pop(context);
                        onDelete();
                      },
                      child: const Text('Delete',
                          style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Horizontal Day Picker ────────────────────────────────────────────────────
class _HorizontalDayPicker extends StatelessWidget {
  final DateTime selectedDay;
  final List<PersonalEvent> events;
  final ValueChanged<DateTime> onDaySelected;

  const _HorizontalDayPicker({
    required this.selectedDay,
    required this.events,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      itemCount: 14, // Hiển thị 14 ngày
      itemBuilder: (context, index) {
        final day = now.subtract(Duration(days: 3)).add(Duration(days: index));
        final isSelected = day.year == selectedDay.year &&
            day.month == selectedDay.month &&
            day.day == selectedDay.day;
        final isToday = day.year == now.year &&
            day.month == now.month &&
            day.day == now.day;
        final hasEvents = events.any((e) =>
            e.startTime.year == day.year &&
            e.startTime.month == day.month &&
            e.startTime.day == day.day);

        return GestureDetector(
          onTap: () => onDaySelected(day),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 52,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color:
                  isSelected ? const Color(0xFF1A237E) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: isToday && !isSelected
                  ? Border.all(color: const Color(0xFF1A237E), width: 1.5)
                  : null,
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                          color: const Color(0xFF1A237E).withOpacity(0.3),
                          blurRadius: 8)
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('EEE').format(day).toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: isSelected ? Colors.white70 : Colors.grey[500],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? Colors.white
                        : isToday
                            ? const Color(0xFF1A237E)
                            : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                // Event dot indicator
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: hasEvents
                        ? (isSelected ? Colors.white : Colors.orange)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─── Time Picker Row ──────────────────────────────────────────────────────────
class _TimePickerRow extends StatelessWidget {
  final String label;
  final DateTime time;
  final VoidCallback onTap;
  const _TimePickerRow(
      {required this.label, required this.time, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(Icons.schedule, size: 16, color: Colors.grey[500]),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            const Spacer(),
            Text(
              DateFormat('HH:mm').format(time),
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A237E)),
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}