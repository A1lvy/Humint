import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/core/widgets/skeleton_shimmer.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:humint/features/subjects/domain/subject.dart';
import 'package:humint/features/tasks/presentation/widgets/empty_state_widget.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// 10 canonical muted subject colors from DECISIONS.md.
const List<({String name, int value})> kSubjectColorPalette = [
  (name: 'Sage', value: 0xFF8DB8A0),
  (name: 'Clay', value: 0xFFD99A82),
  (name: 'Sky', value: 0xFF8FB4D6),
  (name: 'Sand', value: 0xFFD8C38B),
  (name: 'Rose', value: 0xFFD79AAB),
  (name: 'Mint', value: 0xFF86C9C0),
  (name: 'Slate', value: 0xFF9AA7B8),
  (name: 'Moss', value: 0xFFA7B97F),
  (name: 'Apricot', value: 0xFFE3AE7D),
  (name: 'Lilac', value: 0xFFB3A5D6),
];

/// Screen for managing academic subjects (Mata Pelajaran):
/// - Add new subjects
/// - Edit subject names and colors
/// - Drag-and-drop reordering
/// - Archive (soft-delete) & restore
class SubjectsScreen extends ConsumerStatefulWidget {
  const SubjectsScreen({super.key});

  @override
  ConsumerState<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends ConsumerState<SubjectsScreen> {
  bool _showArchived = false;

  void _openAddEditDialog([Subject? existing]) async {
    final result = await showDialog<({String name, int colorValue})>(
      context: context,
      builder: (ctx) => _SubjectDialog(existing: existing),
    );

    if (result == null || !mounted) return;

    final repo = ref.read(subjectRepositoryProvider);
    if (existing == null) {
      await repo.create(
        name: result.name,
        colorValue: result.colorValue,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Mata pelajaran "${result.name}" ditambahkan'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } else {
      await repo.update(
        existing.copyWith(
          name: result.name,
          colorValue: result.colorValue,
        ),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Mata pelajaran "${result.name}" diperbarui'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  void _archiveSubject(Subject subject) async {
    final repo = ref.read(subjectRepositoryProvider);
    await repo.archive(subject.id);

    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Mata pelajaran "${subject.name}" diarsipkan'),
          action: SnackBarAction(
            label: 'Batalkan',
            textColor: AppColors.ember,
            onPressed: () async {
              await repo.restore(subject.id);
            },
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _restoreSubject(Subject subject) async {
    final repo = ref.read(subjectRepositoryProvider);
    await repo.restore(subject.id);

    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Mata pelajaran "${subject.name}" dipulihkan'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _onReorder(List<Subject> activeList, int oldIndex, int newIndex) async {
    final items = List<Subject>.from(activeList);
    final moved = items.removeAt(oldIndex);
    items.insert(newIndex, moved);

    final orderedIds = items.map((s) => s.id).toList();
    final repo = ref.read(subjectRepositoryProvider);
    await repo.reorder(orderedIds);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    final allSubjectsAsync = ref.watch(allSubjectsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            PhosphorIconsRegular.caretLeft,
            color: ink,
            size: 24,
          ),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Mata Pelajaran',
          style: AppTextTheme.title(color: ink),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              PhosphorIconsRegular.plus,
              color: AppColors.ember,
              size: 24,
            ),
            tooltip: 'Tambah Mata Pelajaran',
            onPressed: () => _openAddEditDialog(),
          ),
        ],
      ),
      body: allSubjectsAsync.when(
        data: (allSubjects) {
          final activeSubjects =
              allSubjects.where((s) => !s.isArchived).toList();
          final archivedSubjects =
              allSubjects.where((s) => s.isArchived).toList();

          if (allSubjects.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: EmptyStateWidget(
                  icon: PhosphorIconsRegular.books,
                  title: 'Belum Ada Mata Pelajaran',
                  description:
                      'Tambahkan mata pelajaran untuk mengelompokkan tugas sekolahmu.',
                  action: ElevatedButton.icon(
                    onPressed: () => _openAddEditDialog(),
                    icon: const Icon(PhosphorIconsRegular.plus, size: 18),
                    label: const Text('Tambah Mata Pelajaran'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.ember,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ),
            );
          }

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ── Active Subjects Header ──────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daftar Aktif (${activeSubjects.length})',
                        style: AppTextTheme.label(color: inkMuted),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tahan & geser untuk mengubah urutan',
                        style: AppTextTheme.overline(color: inkMuted),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Reorderable Active Subjects List ────────────────────────────
              if (activeSubjects.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 24),
                    child: Center(
                      child: Text(
                        'Semua mata pelajaran telah diarsipkan.',
                        style: AppTextTheme.body(color: inkMuted),
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverReorderableList(
                    itemCount: activeSubjects.length,
                    onReorderItem: (oldIdx, newIdx) =>
                        _onReorder(activeSubjects, oldIdx, newIdx),
                    itemBuilder: (context, index) {
                      final subject = activeSubjects[index];
                      return ReorderableDelayedDragStartListener(
                        key: ValueKey(subject.id),
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassSurface(
                            variant: GlassVariant.card,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                // Drag handle indicator
                                Icon(
                                  PhosphorIconsRegular.dotsSixVertical,
                                  size: 20,
                                  color: inkMuted.withValues(alpha: 0.5),
                                ),
                                const SizedBox(width: 12),

                                // Color Bead
                                Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: subject.color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.2)
                                          : Colors.black.withValues(alpha: 0.1),
                                      width: 1,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),

                                // Subject Name
                                Expanded(
                                  child: Text(
                                    subject.name,
                                    style: AppTextTheme.body(color: ink)
                                        .copyWith(fontWeight: FontWeight.w500),
                                  ),
                                ),

                                // Action: Edit
                                IconButton(
                                  icon: Icon(
                                    PhosphorIconsRegular.pencilSimple,
                                    size: 18,
                                    color: inkMuted,
                                  ),
                                  tooltip: 'Edit',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _openAddEditDialog(subject),
                                ),
                                const SizedBox(width: 14),

                                // Action: Archive
                                IconButton(
                                  icon: Icon(
                                    PhosphorIconsRegular.archive,
                                    size: 18,
                                    color: inkMuted,
                                  ),
                                  tooltip: 'Arsipkan',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _archiveSubject(subject),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

              // ── Archived Subjects Collapsible Section ───────────────────────
              if (archivedSubjects.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                    child: InkWell(
                      onTap: () =>
                          setState(() => _showArchived = !_showArchived),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Icon(
                              _showArchived
                                  ? PhosphorIconsRegular.caretDown
                                  : PhosphorIconsRegular.caretRight,
                              size: 18,
                              color: inkMuted,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Diarsipkan (${archivedSubjects.length})',
                              style: AppTextTheme.label(color: inkMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (_showArchived)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final subject = archivedSubjects[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GlassSurface(
                              variant: GlassVariant.card,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: subject.color
                                          .withValues(alpha: 0.4),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(
                                      subject.name,
                                      style: AppTextTheme.body(
                                        color: inkMuted,
                                      ).copyWith(
                                        decoration:
                                            TextDecoration.lineThrough,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      PhosphorIconsRegular
                                          .arrowCounterClockwise,
                                      size: 18,
                                      color: AppColors.ember,
                                    ),
                                    tooltip: 'Pulihkan',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () => _restoreSubject(subject),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        childCount: archivedSubjects.length,
                      ),
                    ),
                  ),
              ],

              const SliverToBoxAdapter(
                child: SizedBox(height: 80),
              ),
            ],
          );
        },
        loading: () => const Padding(
          padding: EdgeInsets.all(20.0),
          child: Column(
            children: [
              SkeletonShimmer(height: 52, borderRadius: 14),
              SizedBox(height: 12),
              SkeletonShimmer(height: 52, borderRadius: 14),
              SizedBox(height: 12),
              SkeletonShimmer(height: 52, borderRadius: 14),
            ],
          ),
        ),
        error: (err, _) => Center(
          child: Text('Gagal memuat data: $err'),
        ),
      ),
    );
  }
}

/// Dialog for creating or editing a subject.
class _SubjectDialog extends StatefulWidget {
  const _SubjectDialog({this.existing});

  final Subject? existing;

  @override
  State<_SubjectDialog> createState() => _SubjectDialogState();
}

class _SubjectDialogState extends State<_SubjectDialog> {
  late final TextEditingController _nameController;
  late int _selectedColor;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _selectedColor =
        widget.existing?.colorValue ?? kSubjectColorPalette.first.value;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _nameController.text.trim();
    if (text.isEmpty) return;
    Navigator.of(context).pop((name: text, colorValue: _selectedColor));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;
    final isEdit = widget.existing != null;

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF161A1E) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        isEdit ? 'Edit Mata Pelajaran' : 'Tambah Mata Pelajaran',
        style: AppTextTheme.title(color: ink),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Name Field
            TextField(
              controller: _nameController,
              autofocus: true,
              style: AppTextTheme.body(color: ink),
              decoration: InputDecoration(
                labelText: 'Nama Mapel',
                labelStyle: AppTextTheme.meta(color: inkMuted),
                hintText: 'Misal: Matematika Terapan',
                hintStyle: AppTextTheme.body(
                  color: inkMuted.withValues(alpha: 0.6),
                ),
                filled: true,
                fillColor: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.03),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.12)
                        : Colors.black.withValues(alpha: 0.08),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.ember,
                    width: 1.5,
                  ),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),

            const SizedBox(height: 20),

            // Color Palette Selector
            Text(
              'Pilih Warna Mapel',
              style: AppTextTheme.label(color: inkMuted),
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: kSubjectColorPalette.map((palette) {
                final isSelected = _selectedColor == palette.value;
                final color = Color(palette.value);

                return Tooltip(
                  message: palette.name,
                  child: InkWell(
                    onTap: () => setState(() => _selectedColor = palette.value),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? (isDark ? Colors.white : Colors.black87)
                              : Colors.transparent,
                          width: 2.5,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.4),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                      child: isSelected
                          ? Icon(
                              PhosphorIconsBold.check,
                              size: 18,
                              color: color.computeLuminance() > 0.5
                                  ? Colors.black87
                                  : Colors.white,
                            )
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Batal',
            style: AppTextTheme.label(color: inkMuted),
          ),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.ember,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            isEdit ? 'Simpan' : 'Tambah',
            style: AppTextTheme.label(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
