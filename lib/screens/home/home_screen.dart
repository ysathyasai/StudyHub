import 'package:studyhub/models/flashcard_model.dart';
import 'package:studyhub/models/note_model.dart';
import 'package:studyhub/models/task_model.dart';
import 'package:studyhub/services/flashcard_service.dart';
import 'package:studyhub/services/note_service.dart';
import 'package:studyhub/services/task_service.dart';
import 'package:studyhub/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:studyhub/widgets/quick_action_tile.dart';
import 'package:studyhub/widgets/stat_card.dart';
import 'package:studyhub/screens/notes/notes_screen.dart';
import 'package:studyhub/screens/flashcards/flashcards_screen.dart';
import 'package:studyhub/screens/tasks/tasks_screen.dart';
import 'package:studyhub/screens/timetable/timetable_screen.dart';
import 'package:studyhub/screens/study_timer/study_timer_screen.dart';
import 'package:studyhub/screens/more/more_screen.dart';

typedef HomeDashboardData =
    ({
      List<TaskModel> tasks,
      List<NoteModel> notes,
      List<FlashcardModel> flashcards,
    });

class HomeScreen extends StatefulWidget {
  final Future<HomeDashboardData?> Function()? loadDashboard;

  const HomeScreen({super.key, this.loadDashboard});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isLoading = true;
  int _taskCount = 0;
  int _dueTodayCount = 0;
  int _notesCount = 0;
  int _recentNotesCount = 0;
  int _flashcardsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  static Future<HomeDashboardData?> _fetchDashboard() async {
    final user = await AuthService().getCurrentUser();
    if (user == null) return null;
    return (
      tasks: await TaskService().getAllTasks(user.uid),
      notes: await NoteService().getAllNotes(user.uid),
      flashcards: await FlashcardService().getAllFlashcards(user.uid),
    );
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    try {
      final dashboard = await (widget.loadDashboard ?? _fetchDashboard)();
      if (!mounted) return;
      if (dashboard == null) {
        setState(() => _isLoading = false);
        return;
      }
      final (:tasks, :notes, :flashcards) = dashboard;

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      final dueToday =
          tasks
              .where(
                (task) =>
                    task.dueDate != null &&
                    !task.isCompleted &&
                    DateTime(
                      task.dueDate!.year,
                      task.dueDate!.month,
                      task.dueDate!.day,
                    ).isAtSameMomentAs(today),
              )
              .length;

      final recentNotes =
          notes
              .where(
                (note) => note.updatedAt.isAfter(
                  now.subtract(const Duration(days: 7)),
                ),
              )
              .length;

      if (mounted) {
        setState(() {
          _taskCount = tasks.length;
          _dueTodayCount = dueToday;
          _notesCount = notes.length;
          _recentNotesCount = recentNotes;
          _flashcardsCount = flashcards.length;
          _isLoading = false;
        });
        _animationController.forward();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        // Optionally show an error message
      }
    }
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Widget _overview(BuildContext context) {
    return _DashboardCards(
      maxColumns: 2,
      minColumnWidth: 150,
      children: [
        GestureDetector(
          onTap: () => _open(context, const TasksScreen()),
          child: StatCard(
            title: 'Tasks',
            value: '$_taskCount',
            subtitle: '$_dueTodayCount due today',
            icon: Icons.check_circle_outline,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        OutlinedButton.icon(
          onPressed: () => _open(context, const StudyTimerScreen()),
          icon: const Icon(Icons.timer_outlined),
          label: const Text('Open study timer', textAlign: TextAlign.center),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
          ),
        ),
        GestureDetector(
          onTap: () => _open(context, const NotesScreen()),
          child: StatCard(
            title: 'Notes',
            value: '$_notesCount',
            subtitle: '$_recentNotesCount recent',
            icon: Icons.note_outlined,
            color: Colors.orange,
          ),
        ),
        GestureDetector(
          onTap: () => _open(context, const FlashcardsScreen()),
          child: StatCard(
            title: 'Flashcards',
            value: '$_flashcardsCount',
            subtitle: 'Saved cards',
            icon: Icons.style_outlined,
            color: Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _quickActions(BuildContext context) {
    return _DashboardCards(
      maxColumns: 4,
      minColumnWidth: 100,
      children: [
        QuickActionTile(
          icon: Icons.note_add_outlined,
          label: 'New Note',
          color: Colors.blue,
          onTap: () => _open(context, const NotesScreen()),
        ),
        QuickActionTile(
          icon: Icons.check_box_outlined,
          label: 'Tasks',
          color: Colors.green,
          onTap: () => _open(context, const TasksScreen()),
        ),
        QuickActionTile(
          icon: Icons.schedule_outlined,
          label: 'Timetable',
          color: Colors.orange,
          onTap: () => _open(context, const TimetableScreen()),
        ),
        QuickActionTile(
          icon: Icons.style_outlined,
          label: 'Flashcards',
          color: Colors.purple,
          onTap: () => _open(context, const FlashcardsScreen()),
        ),
        QuickActionTile(
          icon: Icons.timer_outlined,
          label: 'Study Timer',
          color: Colors.red,
          onTap: () => _open(context, const StudyTimerScreen()),
        ),
        QuickActionTile(
          icon: Icons.more_horiz,
          label: 'More',
          color: Colors.teal,
          onTap: () => _open(context, const MoreScreen()),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadDashboardData,
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                floating: true,
                pinned: false,
                snap: true,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                elevation: 0,
                toolbarHeight: MediaQuery.textScalerOf(
                  context,
                ).scale(kToolbarHeight),
                title: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'StudyHub',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      'Your Academic Companion',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(icon: const Icon(Icons.search), onPressed: () {}),
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined),
                    onPressed: () {},
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: Text(
                            'Overview',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : FadeTransition(
                            opacity: _fadeAnimation,
                            child: SlideTransition(
                              position: _slideAnimation,
                              child: _overview(context),
                            ),
                          ),
                      const SizedBox(height: 32),
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: Text(
                            'Quick Actions',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: _quickActions(context),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardCards extends StatelessWidget {
  const _DashboardCards({
    required this.maxColumns,
    required this.minColumnWidth,
    required this.children,
  });

  final int maxColumns;
  final double minColumnWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final minWidth = minColumnWidth * scale;
        final columns = ((maxWidth + gap) / (minWidth + gap)).floor().clamp(
          1,
          maxColumns,
        );
        final width = (maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}
