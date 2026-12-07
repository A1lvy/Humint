import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/features/focus/data/focus_providers.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Modal bottom sheet to create or edit a recurring Focus Mode schedule.
class FocusScheduleSheet extends ConsumerStatefulWidget {
  const FocusScheduleSheet({
    super.key,
    this.scheduleToEdit,
  });

  final FocusSchedule? scheduleToEdit;

  static Future<FocusSchedule?> show(
    BuildContext context, {
    FocusSchedule? scheduleToEdit,
  }) {
    return showModalBottomSheet<FocusSchedule>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => FocusScheduleSheet(scheduleToEdit: scheduleToEdit),
    );
  }

  @override
  ConsumerState<FocusScheduleSheet> createState() => _FocusScheduleSheetState();
}

class _FocusScheduleSheetState extends ConsumerState<FocusScheduleSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  late Set<int> _selectedDays;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late int _notifyBeforeMinutes;
  late int _colorValue;
  bool _isSaving = false;

  static const _dayLabels = [
    (day: 1, label: 'Sen'),
    (day: 2, label: 'Sel'),
    (day: 3, label: 'Rab'),
    (day: 4, label: 'Kam'),
    (day: 5, label: 'Jum'),
    (day: 6, label: 'Sab'),
    (day: 7, label: 'Min'),
  ];

  static const _notifyOptions = [
    (minutes: 0, label: 'Tanpa notif'),
    (minutes: 5, label: '5 mnt sblm'),
    (minutes: 15, label: '15 mnt sblm'),
  ];

  bool get _isEditing => widget.scheduleToEdit != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.scheduleToEdit;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _selectedDays = existing != null
        ? Set<int>.from(existing.daysOfWeek)
        : {1, 2, 3, 4, 5};
    _startTime =
        existing?.startTime ?? const TimeOfDay(hour: 19, minute: 0);
    _endTime = existing?.endTime ?? const TimeOfDay(hour: 21, minute: 0);
    _notifyBeforeMinutes = existing?.notifyBeforeMinutes ?? 5;
    _colorValue = existing?.colorValue ?? AppColors.subjectSage.toARGB32();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = isStart ? _startTime : _endTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.ember,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _save() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal satu hari aktif.')),
      );
      return;
    }

    final startMin = _toMinutes(_startTime);
    final endMin = _toMinutes(_endTime);
    if (startMin == endMin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jam mulai dan selesai tidak boleh sama.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final controller = ref.read(focusControllerProvider.notifier);
      final FocusSchedule result;
      if (_isEditing) {
        result = await controller.updateSchedule(
          widget.scheduleToEdit!.copyWith(
            name: _nameController.text.trim(),
            daysOfWeek: _selectedDays,
            startMinutes: startMin,
            endMinutes: endMin,
            notifyBeforeMinutes: _notifyBeforeMinutes,
            colorValue: _colorValue,
          ),
        );
      } else {
        result = await controller.createSchedule(
          name: _nameController.text.trim(),
          daysOfWeek: _selectedDays,
          startMinutes: startMin,
          endMinutes: endMin,
          notifyBeforeMinutes: _notifyBeforeMinutes,
          colorValue: _colorValue,
        );
      }
      if (mounted) {
        Navigator.of(context).pop(result);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;
    final reduceGlass = ref.watch(settingsProvider).reduceGlass;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final startMin = _toMinutes(_startTime);
    final endMin = _toMinutes(_endTime);
    final isOvernight = endMin < startMin;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: GlassSurface(
        variant: GlassVariant.sheet,
        reduceGlass: reduceGlass,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: inkMuted.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _isEditing ? 'Edit Jadwal Fokus' : 'Jadwal Fokus Baru',
                  style: AppTextTheme.title(color: ink),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _nameController,
                  autofocus: !_isEditing,
                  textCapitalization: TextCapitalization.sentences,
                  style: AppTextTheme.body(color: ink),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Nama jadwal tidak boleh kosong';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText: 'Nama Jadwal',
                    hintText: 'Contoh: Belajar Malam, Persiapan Ujian',
                    labelStyle: AppTextTheme.label(color: inkMuted),
                    filled: true,
                    fillColor: isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.black.withValues(alpha: 0.03),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.ember),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                Text(
                  'HARI AKTIF',
                  style: AppTextTheme.overline(color: inkMuted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _dayLabels.map((d) {
                    final selected = _selectedDays.contains(d.day);
                    return InkWell(
                      onTap: () {
                        setState(() {
                          if (selected) {
                            _selectedDays.remove(d.day);
                          } else {
                            _selectedDays.add(d.day);
                          }
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.ember.withValues(alpha: 0.16)
                              : (isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.black.withValues(alpha: 0.04)),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.ember
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          d.label,
                          style: AppTextTheme.label(
                            color: selected ? AppColors.ember : ink,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                Text(
                  'WAKTU SESI',
                  style: AppTextTheme.overline(color: inkMuted),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _TimePickerBox(
                        label: 'Mulai',
                        value: FocusSchedule.formatMinutes(startMin),
                        isDark: isDark,
                        ink: ink,
                        inkMuted: inkMuted,
                        onTap: () => _pickTime(isStart: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TimePickerBox(
                        label: 'Selesai',
                        value: FocusSchedule.formatMinutes(endMin),
                        isDark: isDark,
                        ink: ink,
                        inkMuted: inkMuted,
                        onTap: () => _pickTime(isStart: false),
                      ),
                    ),
                  ],
                ),
                if (isOvernight) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Melewati tengah malam (berakhir keesokan paginya).',
                    style: AppTextTheme.meta(color: inkMuted),
                  ),
                ],
                const SizedBox(height: 18),

                Text(
                  'NOTIFIKASI PENGINGAT',
                  style: AppTextTheme.overline(color: inkMuted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _notifyOptions.map((opt) {
                    final selected = _notifyBeforeMinutes == opt.minutes;
                    return InkWell(
                      onTap: () =>
                          setState(() => _notifyBeforeMinutes = opt.minutes),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.ember.withValues(alpha: 0.16)
                              : (isDark
                                  ? Colors.white.withValues(alpha: 0.05)
                                  : Colors.black.withValues(alpha: 0.04)),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.ember
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          opt.label,
                          style: AppTextTheme.label(
                            color: selected ? AppColors.ember : ink,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                Text(
                  'WARNA LABEL',
                  style: AppTextTheme.overline(color: inkMuted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: AppColors.subjectPalette.take(6).map((c) {
                    final val = c.toARGB32();
                    final selected = _colorValue == val;
                    return GestureDetector(
                      onTap: () => setState(() => _colorValue = val),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? ink : Colors.transparent,
                            width: 2.5,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ember,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isEditing ? 'Perbarui Jadwal' : 'Simpan Jadwal',
                          style: AppTextTheme.label(color: Colors.white)
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TimePickerBox extends StatelessWidget {
  const _TimePickerBox({
    required this.label,
    required this.value,
    required this.isDark,
    required this.ink,
    required this.inkMuted,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool isDark;
  final Color ink;
  final Color inkMuted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.black.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.black.withValues(alpha: 0.07),
          ),
        ),
        child: Row(
          children: [
            const Icon(PhosphorIconsRegular.clock, size: 18, color: AppColors.ember),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextTheme.overline(color: inkMuted)),
                const SizedBox(height: 2),
                Text(value, style: AppTextTheme.taskTitle(color: ink)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
