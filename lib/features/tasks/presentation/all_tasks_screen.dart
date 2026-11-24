import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/widgets/filter_pills.dart';
import 'package:humint/core/widgets/skeleton_shimmer.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/data/task_providers.dart';
import 'package:humint/features/tasks/domain/task.dart';
import 'package:humint/features/tasks/presentation/widgets/empty_state_widget.dart';
import 'package:humint/features/tasks/presentation/widgets/task_card.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Task status filter options for "Semua Tugas" screen.
enum TaskStatusFilter {
  active('Aktif'),
  completed('Selesai'),
  all('Semua');

  const TaskStatusFilter(this.label);
  final String label;
}

/// Screen for browsing, searching, and filtering all tasks across subjects and status.
class AllTasksScreen extends ConsumerStatefulWidget {
  const AllTasksScreen({super.key});

  @override
  ConsumerState<AllTasksScreen> createState() => _AllTasksScreenState();
}

class _AllTasksScreenState extends ConsumerState<AllTasksScreen> {
  late final TextEditingController _searchController;
  TaskStatusFilter _statusFilter = TaskStatusFilter.active;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
  }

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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    final subjectsAsync = ref.watch(subjectsProvider);
    final selectedSubjectId = ref.watch(selectedSubjectIdProvider);
    final allTasksAsync = ref.watch(allFilteredTasksProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: allTasksAsync.when(
          data: (allTasks) {
            return subjectsAsync.when(
              data: (subjects) {
                final subjectMap = {for (final s in subjects) s.id: s};
                return _buildContent(
                  allTasks: allTasks,
                  subjects: subjects,
                  subjectMap: subjectMap,
                  selectedSubjectId: selectedSubjectId,
                  ink: ink,
                  inkMuted: inkMuted,
                  isDark: isDark,
                );
              },
              loading: () => _buildLoadingState(ink),
              error: (err, _) => Center(
                child: Text('Gagal memuat mata pelajaran: $err'),
              ),
            );
          },
          loading: () => _buildLoadingState(ink),
          error: (err, _) => Center(
            child: Text('Gagal memuat tugas: $err'),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(Color ink) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(
            'Semua Tugas',
            style: AppTextTheme.title(color: ink),
          ),
          const SizedBox(height: 16),
          const SkeletonShimmer(height: 48, borderRadius: 16),
          const SizedBox(height: 16),
          const SkeletonShimmer(height: 44, borderRadius: 22),
          const SizedBox(height: 24),
          const Expanded(child: SkeletonShimmer(height: 200, borderRadius: 22)),
        ],
      ),
    );
  }

  Widget _buildContent({
    required List<Task> allTasks,
    required List<Subject> subjects,
    required Map<String, Subject> subjectMap,
    required String? selectedSubjectId,
    required Color ink,
    required Color inkMuted,
    required bool isDark,
  }) {
    // 1. Combined Search & Status Filtering
    final query = _searchQuery.trim().toLowerCase();

    final filtered = allTasks.where((task) {
      // Status filter
      final matchesStatus = switch (_statusFilter) {
        TaskStatusFilter.active => !task.isDone,
        TaskStatusFilter.completed => task.isDone,
        TaskStatusFilter.all => true,
      };
      if (!matchesStatus) return false;

      // Subject filter
      if (selectedSubjectId != null && task.subjectId != selectedSubjectId) {
        return false;
      }

      // Search query filter
      if (query.isNotEmpty) {
        final titleMatch = task.title.toLowerCase().contains(query);
        final noteMatch = task.note?.toLowerCase().contains(query) ?? false;
        if (!titleMatch && !noteMatch) return false;
      }

      return true;
    }).toList();

    // Sort: Priority descending, then earliest deadline, then update time
    filtered.sort((a, b) {
      if (a.isDone != b.isDone) {
        return a.isDone ? 1 : -1;
      }
      final p = b.priority.index.compareTo(a.priority.index);
      if (p != 0) return p;
      if (a.dueAt == null && b.dueAt == null) {
        return b.updatedAt.compareTo(a.updatedAt);
      }
      if (a.dueAt == null) return 1;
      if (b.dueAt == null) return -1;
      return a.dueAt!.compareTo(b.dueAt!);
    });

    // 2. Build Subject Filter Pills
    final List<FilterPillData> subjectPills = [
      FilterPillData(
        id: 'all',
        label: 'Semua',
        count: allTasks.where((t) {
          return switch (_statusFilter) {
            TaskStatusFilter.active => !t.isDone,
            TaskStatusFilter.completed => t.isDone,
            TaskStatusFilter.all => true,
          };
        }).length,
      ),
      ...subjects.map(
        (s) => FilterPillData(
          id: s.id,
          label: s.name,
          color: s.color,
          count: allTasks.where((t) {
            final matchesStatus = switch (_statusFilter) {
              TaskStatusFilter.active => !t.isDone,
              TaskStatusFilter.completed => t.isDone,
              TaskStatusFilter.all => true,
            };
            return matchesStatus && t.subjectId == s.id;
          }).length,
        ),
      ),
    ];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // ── Header & Search Input ───────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 0.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Semua Tugas',
                      style: AppTextTheme.title(color: ink),
                    ),
                    Text(
                      '${filtered.length} tugas',
                      style: AppTextTheme.meta(color: inkMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 16.0),

                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: AppTextTheme.body(color: ink),
                  decoration: InputDecoration(
                    hintText: 'Cari tugas atau catatan...',
                    hintStyle: AppTextTheme.body(
                      color: inkMuted.withValues(alpha: 0.6),
                    ),
                    prefixIcon: Icon(
                      PhosphorIconsRegular.magnifyingGlass,
                      size: 20,
                      color: inkMuted,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              PhosphorIconsRegular.xCircle,
                              size: 18,
                              color: inkMuted,
                            ),
                            onPressed: _clearSearch,
                          )
                        : null,
                    filled: true,
                    fillColor: isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.black.withValues(alpha: 0.03),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.12)
                            : Colors.black.withValues(alpha: 0.08),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppColors.ember,
                        width: 1.5,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 14.0),

                // Status Filter Segmented Controls
                Row(
                  children: TaskStatusFilter.values.map((filter) {
                    final isSelected = _statusFilter == filter;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: InkWell(
                          onTap: () => setState(() => _statusFilter = filter),
                          borderRadius: BorderRadius.circular(12),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.ember.withValues(alpha: 0.18)
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.04)
                                      : Colors.black.withValues(alpha: 0.03)),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.ember
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.1)
                                        : Colors.black.withValues(alpha: 0.06)),
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Text(
                              filter.label,
                              style: AppTextTheme.label(
                                color: isSelected ? AppColors.ember : inkMuted,
                              ).copyWith(
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16.0),
              ],
            ),
          ),
        ),

        // ── Subject Filter Pills ────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: FilterPills(
              pills: subjectPills,
              selectedId: selectedSubjectId ?? 'all',
              onSelected: (id) {
                ref.read(selectedSubjectIdProvider.notifier).state =
                    (id == 'all' ? null : id);
              },
            ),
          ),
        ),

        // ── Task List or Empty State ────────────────────────────────────────
        if (filtered.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: _buildEmptyState(),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 116.0),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final task = filtered[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10.0),
                    child: TaskCard(
                      task: task,
                      subjectName: subjectMap[task.subjectId]?.name,
                      subjectColor: subjectMap[task.subjectId]?.color,
                      onTap: () => context.push('/task/${task.id}'),
                      onToggleDone: () => _toggleDone(task),
                      onDelete: () => _deleteTask(task),
                    ),
                  );
                },
                childCount: filtered.length,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState() {
    if (_searchQuery.isNotEmpty) {
      return const EmptyStateWidget(
        icon: PhosphorIconsRegular.magnifyingGlass,
        title: 'Tidak ada tugas yang cocok',
        description: 'Coba gunakan kata kunci pencarian yang lain.',
      );
    }

    return switch (_statusFilter) {
      TaskStatusFilter.completed => const EmptyStateWidget(
          icon: PhosphorIconsRegular.checkCircle,
          title: 'Belum ada tugas yang selesai.',
          description:
              'Selesaikan tugas dari daftar aktif untuk melihatnya di sini.',
        ),
      TaskStatusFilter.active => const EmptyStateWidget(
          icon: PhosphorIconsRegular.listChecks,
          title: 'Belum ada tugas yang perlu dikerjakan.',
          description:
              'Tambahkan tugas atau proyek baru dengan tombol + di bawah.',
        ),
      TaskStatusFilter.all => const EmptyStateWidget(
          icon: PhosphorIconsRegular.folderDashed,
          title: 'Belum ada data tugas.',
          description: 'Mulai dengan menambahkan tugas pertamamu.',
        ),
    };
  }
}
