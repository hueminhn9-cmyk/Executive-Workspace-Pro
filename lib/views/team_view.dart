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

class _TeamViewState extends State<TeamView>
    with SingleTickerProviderStateMixin {
  final FirebaseService _fs = FirebaseService();
  final _emailController = TextEditingController();
  late TabController _tabController;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _sendInvite(
      String targetEmail, String myEmail, TaskProvider taskProvider) async {
    if (targetEmail.isEmpty || targetEmail == myEmail) return;
    if (!targetEmail.contains('@')) {
      _showSnack('Please enter a valid email address.', isError: true);
      return;
    }
    setState(() => _isSending = true);
    try {
      await _fs.sendWorkspaceInvitation(
        fromEmail: myEmail,
        toEmail: targetEmail,
        workspaceId: taskProvider.selectedWorkspaceId!,
        workspaceName: taskProvider.selectedWorkspaceName!,
      );
      _emailController.clear();
      _showSnack('✅ Invitation sent to $targetEmail');
    } catch (e) {
      _showSnack('Failed to send invite. Try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : Colors.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final taskProvider = Provider.of<TaskProvider>(context);
    final myEmail = userProvider.currentUserEmail;
    final wsId = taskProvider.selectedWorkspaceId;

    if (wsId == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Please select a Workspace first.',
            style: TextStyle(color: Color(0xFF1A237E), fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FE),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              color: const Color(0xFFF4F7FE),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '👥 ${taskProvider.selectedWorkspaceName}',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A237E)),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Team Management',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),

                  // ── Contribution Chart ─────────────────────────────────
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('workspaces')
                        .doc(wsId)
                        .snapshots(),
                    builder: (context, wsSnap) {
                      if (!wsSnap.hasData || !wsSnap.data!.exists) {
                        return const SizedBox.shrink();
                      }
                      final members = List<String>.from(
                          wsSnap.data!.get('members') ?? []);
                      return _ContributionChart(
                          members: members, taskProvider: taskProvider);
                    },
                  ),
                  const SizedBox(height: 16),

                  // ── Invite Input ───────────────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            hintText: 'Enter email to invite...',
                            hintStyle:
                                const TextStyle(fontSize: 13, color: Colors.grey),
                            filled: true,
                            fillColor: Colors.white,
                            prefixIcon: const Icon(Icons.email_outlined,
                                size: 18, color: Colors.grey),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _isSending
                          ? const SizedBox(
                              width: 48,
                              height: 48,
                              child: Center(
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2)))
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1A237E),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.all(14),
                                minimumSize: Size.zero,
                              ),
                              onPressed: () => _sendInvite(
                                  _emailController.text.trim(),
                                  myEmail,
                                  taskProvider),
                              child:
                                  const Icon(Icons.send, color: Colors.white, size: 20),
                            ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // ── Tabs: Members / History ────────────────────────────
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
                      tabs: const [
                        Tab(text: '👤 Members'),
                        Tab(text: '📋 Invite History'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),

            // ── Tab Content ───────────────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // ── Tab 1: Members List ──────────────────────────────
                  _MembersTab(wsId: wsId),

                  // ── Tab 2: Sent Invite History ───────────────────────
                  _InviteHistoryTab(wsId: wsId, myEmail: myEmail, fs: _fs),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Members Tab ──────────────────────────────────────────────────────────────
class _MembersTab extends StatelessWidget {
  final String wsId;
  const _MembersTab({required this.wsId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('workspaces')
          .doc(wsId)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snap.data!.data() as Map<String, dynamic>? ?? {};
        final members = List<String>.from(data['members'] ?? []);
        final leader = data['createdBy'] ?? '';

        if (members.isEmpty) {
          return const Center(
            child: Text('No members found.', style: TextStyle(color: Colors.grey)),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          itemCount: members.length,
          itemBuilder: (context, i) {
            final email = members[i];
            final isLeader = email == leader;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.03), blurRadius: 6)
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isLeader
                          ? const Color(0xFF1A237E).withOpacity(0.12)
                          : Colors.grey.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        email[0].toUpperCase(),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isLeader
                              ? const Color(0xFF1A237E)
                              : Colors.grey[700],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      email,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isLeader)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A237E),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '👑 Leader',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ─── Invite History Tab ───────────────────────────────────────────────────────
class _InviteHistoryTab extends StatelessWidget {
  final String wsId;
  final String myEmail;
  final FirebaseService fs;
  const _InviteHistoryTab(
      {required this.wsId, required this.myEmail, required this.fs});

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted': return Colors.green;
      case 'rejected': return Colors.red;
      default: return Colors.orange;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'accepted': return '✅ Accepted';
      case 'rejected': return '❌ Declined';
      default: return '⏳ Pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: fs.getSentInvitationsStream(wsId, myEmail),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.mark_email_read_outlined,
                    size: 48, color: Colors.grey),
                SizedBox(height: 8),
                Text('No invitations sent yet.',
                    style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final data = docs[i].data() as Map<String, dynamic>;
            final status = data['status'] ?? 'pending';
            final toEmail = data['toEmail'] ?? '';
            final Timestamp? ts = data['createdAt'] as Timestamp?;
            final dateStr = ts != null
                ? '${ts.toDate().day}/${ts.toDate().month}/${ts.toDate().year}'
                : '—';

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.email_outlined, color: _statusColor(status), size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(toEmail,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis),
                        Text('Sent on $dateStr',
                            style: TextStyle(
                                fontSize: 10, color: Colors.grey[500])),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusColor(status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _statusLabel(status),
                      style: TextStyle(
                          fontSize: 10,
                          color: _statusColor(status),
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ─── Contribution Chart ───────────────────────────────────────────────────────
class _ContributionChart extends StatelessWidget {
  final List<String> members;
  final TaskProvider taskProvider;
  const _ContributionChart(
      {required this.members, required this.taskProvider});

  @override
  Widget build(BuildContext context) {
    final totalTasks = taskProvider.allTasks.length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📊 Team Contribution',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A237E)),
          ),
          const SizedBox(height: 10),
          ...members.map((email) {
            final completed = taskProvider.allTasks
                .where((t) => t.completedBy.contains(email))
                .length;
            final percent = totalTasks > 0 ? completed / totalTasks : 0.0;
            final shortTag = email.split('@')[0];
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 70,
                    child: Text(
                      shortTag,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: percent,
                        minHeight: 9,
                        backgroundColor: Colors.grey[100],
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF3949AB)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$completed done',
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3949AB)),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}