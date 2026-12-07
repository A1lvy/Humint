import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/utils/human_time.dart';
import 'package:humint/core/widgets/filter_pills.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/core/widgets/skeleton_shimmer.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/focus/domain/focus_session.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/tasks/presentation/widgets/date_group_header.dart';
import 'package:humint/features/tasks/presentation/widgets/empty_state_widget.dart';
import 'package:humint/features/tasks/presentation/widgets/task_card.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Indonesian day names (1 = Monday, 7 = Sunday)
const List<String> _idDays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// Indonesian month names (1 = January, 12 = December)
const List<String> _idMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// "Hari ini" main task dashboard.
///
/// Features:
/// - Signature date header with 88px numeral and causal Indonesian day/month.
/// - Dynamic status sentence ("X tugas lagi sebelum [Hari]") in editorial Instrument Serif italic.
/// - Sliding [FilterPills] row with live counts per subject.
/// - Chronologically grouped task stream (TERLAMBAT, HARI INI, BESOK, MINGGU INI, NANTI, TANPA TENGGAT, SELESAI).
/// - Inside each group, sorted by priority descending (Urgent -> Important -> Normal), then earliest deadline.
/// - Collapsible completed tasks section.
/// - Interactive gestures: swipe right to toggle completion, swipe left to soft-delete with Undo SnackBar.
/// - Tap card to open Task Detail route `/task/:id`.
class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  bool _isCompletedCollapsed = true;

  void _toggleDone(Task task) async {
    final repo = ref.read(taskRepositoryProvider);
    if (task.isDone) {
      await repo.markUndone(task.id);
    } else {
      await repo.markDone(task.id);
    }
  }

  void _deleteTask(Task task) async {
    final repo = ref.read(taskRepositoryProvider);
    await repo.softDelete(task.id);

    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Tugas dihapus'),
          action: SnackBarAction(
            label: 'Batalkan',
            textColor: AppColors.ember,
            onPressed: () async {
              await repo.restore(task.id);
            },
          ),
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  String _formatHeaderDate(DateTime now) {
    final dayName = _idDays[(now.weekday - 1) % 7];
    final monthName = _idMonths[(now.month - 1) % 12];
    return '$dayName, ${now.day} $monthName';
  }

  String _generateStatusSentence(List<Task> activeTasks) {
    if (activeTasks.isEmpty) {
      return 'Semua beres untuk hari ini.';
    }

    // Find nearest deadline day among active tasks with a deadline
    DateTime? nearestDue;
    for (final task in activeTasks) {
      if (task.dueAt != null && !task.isOverdue) {
        if (nearestDue == null || task.dueAt!.isBefore(nearestDue)) {
          nearestDue = task.dueAt;
        }
      }
    }

    final targetDay = nearestDue != null
        ? _idDays[(nearestDue.weekday - 1) % 7]
        : 'akhir pekan';

    return '${activeTasks.length} tugas lagi sebelum $targetDay';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    final now = DateTime.now();
    final dayNumeral = now.day.toString().padLeft(2, '0');
    final headerDateStr = _formatHeaderDate(now);

    final subjectsAsync = ref.watch(subjectsProvider);
    final selectedSubjectId = ref.watch(selectedSubjectIdProvider);
    final tasksAsync = ref.watch(allFilteredTasksProvider);
    final activeFocusSession = ref.watch(activeFocusSessionProvider).valueOrNull;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: tasksAsync.when(
          data: (allTasks) {
            final activeTasks = allTasks.where((t) => !t.isDone).toList();
            final statusSentence = _generateStatusSentence(activeTasks);

            return subjectsAsync.when(
              data: (subjects) {
                final subjectMap = {for (final s in subjects) s.id: s};
                return _buildDashboardContent(
                  context: context,
                  now: now,
                  dayNumeral: dayNumeral,
                  headerDateStr: headerDateStr,
                  statusSentence: statusSentence,
                  allTasks: allTasks,
                  activeTasks: activeTasks,
                  subjects: subjects,
                  subjectMap: subjectMap,
                  selectedSubjectId: selectedSubjectId,
                  activeFocusSession: activeFocusSession,
                  ink: ink,
                  inkMuted: inkMuted,
                  isDark: isDark,
                );
              },
              loading: () => _buildLoadingState(ink, inkMuted),
              error: (err, _) => Center(
                child: Text('Gagal memuat mata pelajaran: $err'),
              ),
            );
          },
          loading: () => _buildLoadingState(ink, inkMuted),
          error: (err, _) => Center(
            child: Text('Gagal memuat tugas: $err'),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(Color ink, Color inkMuted) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 24),
          SizedBox(
            width: 140,
            child: SkeletonShimmer(height: 72, borderRadius: 16),
          ),
          SizedBox(height: 16),
          SizedBox(
            width: 220,
            child: SkeletonShimmer(height: 24, borderRadius: 8),
          ),
          SizedBox(height: 24),
          SkeletonShimmer(height: 44, borderRadius: 22),
          SizedBox(height: 24),
          Expanded(
            child: SkeletonShimmer(height: 200, borderRadius: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardContent({
    required BuildContext context,
    required DateTime now,
    required String dayNumeral,
    required String headerDateStr,
    required String statusSentence,
    required List<Task> allTasks,
    required List<Task> activeTasks,
    required List<Subject> subjects,
    required Map<String, Subject> subjectMap,
    required String? selectedSubjectId,
    required FocusSession? activeFocusSession,
    required Color ink,
    required Color inkMuted,
    required bool isDark,
  }) {
    // ── Build Filter Pills ──────────────────────────────────────────────────
    final List<FilterPillData> pills = [
      FilterPillData(
        id: 'all',
        label: 'Semua',
        count: allTasks.where((t) => !t.isDone).length,
      ),
      ...subjects.map(
        (s) => FilterPillData(
          id: s.id,
          label: s.name,
          color: s.color,
          count: allTasks.where((t) => !t.isDone && t.subjectId == s.id).length,
        ),
      ),
    ];

    // ── Group Tasks ─────────────────────────────────────────────────────────
    final Map<TaskGroup, List<Task>> grouped = {
      TaskGroup.overdue: [],
      TaskGroup.today: [],
      TaskGroup.tomorrow: [],
      TaskGroup.thisWeek: [],
      TaskGroup.later: [],
      TaskGroup.noDeadline: [],
      TaskGroup.done: [],
    };

    for (final task in allTasks) {
      final group = HumanTime.groupFor(task.dueAt, isDone: task.isDone);
      grouped[group]?.add(task);
    }

    // Sort within each group: Priority descending, then earliest deadline ascending
    for (final list in grouped.values) {
      list.sort((a, b) {
        final p = b.priority.index.compareTo(a.priority.index);
        if (p != 0) return p;
        if (a.dueAt == null && b.dueAt == null) return 0;
        if (a.dueAt == null) return 1;
        if (b.dueAt == null) return -1;
        return a.dueAt!.compareTo(b.dueAt!);
      });
    }

    final hasAnyTasks = allTasks.isNotEmpty;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── 1. Signature Header ─────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 0.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      dayNumeral,
                      style: AppTextTheme.displayXL(color: ink),
                    ),
                    const SizedBox(width: 14.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            headerDateStr,
                            style: AppTextTheme.title(color: ink),
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            'Tugas & Proyek SMK',
                            style: AppTextTheme.meta(color: inkMuted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        PhosphorIconsRegular.gearSix,
                        color: inkMuted,
                        size: 22,
                      ),
                      tooltip: 'Pengaturan',
                      onPressed: () => context.push(AppRoutes.settings),
                    ),
                  ],
                ),
                const SizedBox(height: 8.0),
                Text(
                  statusSentence,
                  style: AppTextTheme.accentLine(
                    color: activeTasks.isEmpty ? inkMuted : AppColors.ember,
                  ),
                ),
                if (activeFocusSession != null) ...[
                  const SizedBox(height: 12.0),
                  InkWell(
                    onTap: () => context.push(AppRoutes.focus),
                    borderRadius: BorderRadius.circular(18),
                    child: GlassSurface(
                      variant: GlassVariant.card,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            PhosphorIconsFill.shieldCheck,
                            size: 18,
                            color: AppColors.ember,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Mode Fokus aktif · ${activeFocusSession.label}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextTheme.label(color: ink),
                            ),
                          ),
                          Icon(
                            PhosphorIconsRegular.caretRight,
                            size: 16,
                            color: inkMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18.0),
              ],
            ),
          ),
        ),

        // ── 2. Filter Pills ─────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: FilterPills(
              pills: pills,
              selectedId: selectedSubjectId ?? 'all',
              onSelected: (id) {
                ref.read(selectedSubjectIdProvider.notifier).state =
                    (id == 'all' ? null : id);
              },
            ),
          ),
        ),

        // ── 3. Grouped Tasks or Empty State ─────────────────────────────────
        if (!hasAnyTasks)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: EmptyStateWidget(
                icon: PhosphorIconsRegular.calendarCheck,
                title: selectedSubjectId == null
                    ? 'Hari ini bersih — waktu istirahat sejenak.'
                    : 'Belum ada tugas untuk mata pelajaran ini.',
                description:
                    'Tambahkan tugas atau proyek baru menggunakan tombol + di bawah.',
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 116.0),
            sliver: SliverList(
              delegate: SliverChildListDelegate(
                [
                  ..._buildGroupSection(
                    group: TaskGroup.overdue,
                    label: 'TERLAMBAT',
                    tasks: grouped[TaskGroup.overdue]!,
                    subjectMap: subjectMap,
                    isOverdue: true,
                  ),
                  ..._buildGroupSection(
                    group: TaskGroup.today,
                    label: 'HARI INI',
                    tasks: grouped[TaskGroup.today]!,
                    subjectMap: subjectMap,
                  ),
                  ..._buildGroupSection(
                    group: TaskGroup.tomorrow,
                    label: 'BESOK',
                    tasks: grouped[TaskGroup.tomorrow]!,
                    subjectMap: subjectMap,
                  ),
                  ..._buildGroupSection(
                    group: TaskGroup.thisWeek,
                    label: 'MINGGU INI',
                    tasks: grouped[TaskGroup.thisWeek]!,
                    subjectMap: subjectMap,
                  ),
                  ..._buildGroupSection(
                    group: TaskGroup.later,
                    label: 'NANTI',
                    tasks: grouped[TaskGroup.later]!,
                    subjectMap: subjectMap,
                  ),
                  ..._buildGroupSection(
                    group: TaskGroup.noDeadline,
                    label: 'TANPA TENGGAT',
                    tasks: grouped[TaskGroup.noDeadline]!,
                    subjectMap: subjectMap,
                  ),
                  ..._buildCompletedSection(
                    tasks: grouped[TaskGroup.done]!,
                    subjectMap: subjectMap,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildGroupSection({
    required TaskGroup group,
    required String label,
    required List<Task> tasks,
    required Map<String, Subject> subjectMap,
    bool isOverdue = false,
  }) {
    if (tasks.isEmpty) return const [];

    return [
      DateGroupHeader(
        label: label,
        count: tasks.length,
        isOverdue: isOverdue,
      ),
      ...tasks.map(
        (task) => Padding(
          padding: const EdgeInsets.only(bottom: 10.0),
          child: TaskCard(
            task: task,
            subjectName: subjectMap[task.subjectId]?.name,
            subjectColor: subjectMap[task.subjectId]?.color,
            onTap: () => context.push('/task/${task.id}'),
            onToggleDone: () => _toggleDone(task),
            onDelete: () => _deleteTask(task),
          ),
        ),
      ),
    ];
  }

  List<Widget> _buildCompletedSection({
    required List<Task> tasks,
    required Map<String, Subject> subjectMap,
  }) {
    if (tasks.isEmpty) return const [];

    return [
      DateGroupHeader(
        label: 'SELESAI',
        count: tasks.length,
        isCollapsible: true,
        isCollapsed: _isCompletedCollapsed,
        onToggleCollapse: () {
          setState(() {
            _isCompletedCollapsed = !_isCompletedCollapsed;
          });
        },
      ),
      if (!_isCompletedCollapsed)
        ...tasks.map(
          (task) => Padding(
            padding: const EdgeInsets.only(bottom: 10.0),
            child: TaskCard(
              task: task,
              subjectName: subjectMap[task.subjectId]?.name,
              subjectColor: subjectMap[task.subjectId]?.color,
              onTap: () => context.push('/task/${task.id}'),
              onToggleDone: () => _toggleDone(task),
              onDelete: () => _deleteTask(task),
            ),
          ),
        ),
    ];
  }
}
