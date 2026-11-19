import 'package:flutter/material.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/add_button.dart';
import 'package:humint/core/widgets/ambient_field.dart';
import 'package:humint/core/widgets/filter_pills.dart';
import 'package:humint/core/widgets/floating_nav.dart';
import 'package:humint/core/widgets/glass_bead.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/core/widgets/skeleton_shimmer.dart';

/// Internal debug-only catalog screen to inspect every component
/// in light, dark, and reduced-glass modes at text scale 1.0 and 1.3.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  bool _isDark = false;
  bool _reduceGlass = false;
  double _textScale = 1.0;
  int _navIndex = 0;
  String _selectedPill = 'all';
  bool _sampleTask1Done = false;
  bool _sampleTask2Done = true;

  final List<FilterPillData> _samplePills = const [
    FilterPillData(id: 'all', label: 'Semua', count: 12),
    FilterPillData(
      id: 'math',
      label: 'Matematika',
      count: 4,
      color: AppColors.subjectSage,
    ),
    FilterPillData(
      id: 'indo',
      label: 'B. Indonesia',
      count: 3,
      color: AppColors.subjectClay,
    ),
    FilterPillData(
      id: 'it',
      label: 'Informatika',
      count: 5,
      color: AppColors.subjectApricot,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = _isDark ? ThemeData.dark() : ThemeData.light();
    final ink = _isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = _isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: _isDark ? AppColors.bgDark : AppColors.bgLight,
        brightness: _isDark ? Brightness.dark : Brightness.light,
      ),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(_textScale),
          disableAnimations: _reduceGlass,
        ),
        child: Scaffold(
          body: Stack(
            children: [
              // 1. Ambient blurred field
              AmbientField(
                primaryColor: AppColors.subjectSage,
                reduceGlass: _reduceGlass,
              ),

              // 2. Main content scroll
              SafeArea(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                  children: [
                    // Control bar for inspecting variants
                    _buildCatalogToolbar(ink, inkMuted),
                    const SizedBox(height: 24),

                    // Section 1: Signature Header
                    _buildSectionHeader('1. SIGNATURE HEADER', inkMuted),
                    const SizedBox(height: 12),
                    _buildSignatureHeader(ink, inkMuted),
                    const SizedBox(height: 32),

                    // Section 2: Wordmark
                    _buildSectionHeader('2. WORDMARK & BRANDING', inkMuted),
                    const SizedBox(height: 12),
                    Text('Humint', style: AppTextTheme.wordmark(color: ink)),
                    const SizedBox(height: 32),

                    // Section 3: Glass Bead Checkbox
                    _buildSectionHeader('3. GLASS BEAD CHECKBOX', inkMuted),
                    const SizedBox(height: 12),
                    _buildBeadDemo(ink, inkMuted),
                    const SizedBox(height: 32),

                    // Section 4: Filter Pills
                    _buildSectionHeader(
                        '4. FILTER PILLS WITH SLIDER', inkMuted),
                    const SizedBox(height: 12),
                    FilterPills(
                      pills: _samplePills,
                      selectedId: _selectedPill,
                      reduceGlass: _reduceGlass,
                      onSelected: (id) => setState(() => _selectedPill = id),
                    ),
                    const SizedBox(height: 32),

                    // Section 5: Task Row Glass Surface (variant.card)
                    _buildSectionHeader('5. TASK ROW (GLASS CARD)', inkMuted),
                    const SizedBox(height: 12),
                    _buildTaskCard(
                      title: 'Latihan Soal Matriks dan Vektor Bab 4',
                      subject: 'Matematika',
                      subjectColor: AppColors.subjectSage,
                      deadline: 'Hari ini 23.59',
                      isDone: _sampleTask1Done,
                      onToggle: () =>
                          setState(() => _sampleTask1Done = !_sampleTask1Done),
                      ink: ink,
                      inkMuted: inkMuted,
                    ),
                    const SizedBox(height: 12),
                    _buildTaskCard(
                      title: 'Praktikum Routing RIPv2 & OSPF',
                      subject: 'Komputer Jaringan',
                      subjectColor: AppColors.subjectSky,
                      deadline: 'Terlambat 2 hari',
                      isOverdue: true,
                      isDone: _sampleTask2Done,
                      onToggle: () =>
                          setState(() => _sampleTask2Done = !_sampleTask2Done),
                      ink: ink,
                      inkMuted: inkMuted,
                    ),
                    const SizedBox(height: 32),

                    // Section 6: Add Button (Floating Ember Circle)
                    _buildSectionHeader(
                        '6. ADD BUTTON (EMBER ACCENT)', inkMuted),
                    const SizedBox(height: 12),
                    Center(
                      child: AddButton(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Add button ditekan'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Section 7: Skeleton Shimmer Loading State
                    _buildSectionHeader(
                        '7. SKELETON SHIMMER LOADING', inkMuted),
                    const SizedBox(height: 12),
                    const SkeletonShimmer(height: 76),
                    const SizedBox(height: 10),
                    const SkeletonShimmer(height: 76),
                    const SizedBox(height: 32),

                    // Section 8: Typography Scale
                    _buildSectionHeader('8. TYPOGRAPHY SYSTEM', inkMuted),
                    const SizedBox(height: 12),
                    _buildTypographyPreview(ink, inkMuted),
                    const SizedBox(height: 32),

                    // Section 9: Subject Color Palette
                    _buildSectionHeader('9. SUBJECT PALETTE', inkMuted),
                    const SizedBox(height: 12),
                    _buildSubjectColorsGrid(ink),
                  ],
                ),
              ),

              // 3. Floating Nav Bar at bottom
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: FloatingNav(
                  selectedIndex: _navIndex,
                  reduceGlass: _reduceGlass,
                  onDestinationSelected: (i) => setState(() => _navIndex = i),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Text(
      title,
      style: AppTextTheme.overline(color: color),
    );
  }

  Widget _buildCatalogToolbar(Color ink, Color inkMuted) {
    return GlassSurface(
      variant: GlassVariant.card,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      reduceGlass: _reduceGlass,
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Dark: ', style: AppTextTheme.meta(color: inkMuted)),
              Switch(
                value: _isDark,
                activeThumbColor: AppColors.ember,
                onChanged: (v) => setState(() => _isDark = v),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Kurangi Kaca: ', style: AppTextTheme.meta(color: inkMuted)),
              Switch(
                value: _reduceGlass,
                activeThumbColor: AppColors.ember,
                onChanged: (v) => setState(() => _reduceGlass = v),
              ),
            ],
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              Text(
                'Scale ${_textScale.toStringAsFixed(1)}x: ',
                style: AppTextTheme.meta(color: inkMuted),
              ),
              ChoiceChip(
                label: const Text('1.0'),
                selected: _textScale == 1.0,
                onSelected: (_) => setState(() => _textScale = 1.0),
              ),
              const SizedBox(width: 4),
              ChoiceChip(
                label: const Text('1.3'),
                selected: _textScale == 1.3,
                onSelected: (_) => setState(() => _textScale = 1.3),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSignatureHeader(Color ink, Color inkMuted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '06',
              style: AppTextTheme.displayXL(color: ink),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nov', style: AppTextTheme.title(color: ink)),
                Text('Rabu', style: AppTextTheme.meta(color: inkMuted)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '3 tugas lagi sebelum Jumat',
          style: AppTextTheme.accentLine(color: ink),
        ),
      ],
    );
  }

  Widget _buildBeadDemo(Color ink, Color inkMuted) {
    return Row(
      children: [
        GlassBead(
          isDone: _sampleTask1Done,
          onToggle: () => setState(() => _sampleTask1Done = !_sampleTask1Done),
          accentColor: AppColors.subjectSage,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Ketuk untuk coba animasi liquid fill',
            style: AppTextTheme.body(color: inkMuted),
          ),
        ),
      ],
    );
  }

  Widget _buildTaskCard({
    required String title,
    required String subject,
    required Color subjectColor,
    required String deadline,
    required bool isDone,
    required VoidCallback onToggle,
    required Color ink,
    required Color inkMuted,
    bool isOverdue = false,
  }) {
    return GlassSurface(
      variant: GlassVariant.card,
      reduceGlass: _reduceGlass,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GlassBead(
            isDone: isDone,
            onToggle: onToggle,
            accentColor: subjectColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextTheme.taskTitle(
                    color: isDone ? inkMuted : ink,
                  ).copyWith(
                    decoration: isDone ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: subjectColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextTheme.label(color: inkMuted),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      deadline,
                      style: AppTextTheme.meta(
                        color: isOverdue ? AppColors.overdue : inkMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypographyPreview(Color ink, Color inkMuted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('displayL 40px: 89%', style: AppTextTheme.displayL(color: ink)),
        const SizedBox(height: 8),
        Text('title 22px Semibold', style: AppTextTheme.title(color: ink)),
        const SizedBox(height: 8),
        Text('taskTitle 17px Medium',
            style: AppTextTheme.taskTitle(color: ink)),
        const SizedBox(height: 8),
        Text('body 15px Regular: Catatan tugas sekolah.',
            style: AppTextTheme.body(color: ink)),
        const SizedBox(height: 8),
        Text('label 13px: Chip & Tombol',
            style: AppTextTheme.label(color: ink)),
        const SizedBox(height: 8),
        Text('meta 12px Mono: 14.00 WIB (Tabular)',
            style: AppTextTheme.meta(color: inkMuted)),
        const SizedBox(height: 8),
        Text('OVERLINE 11PX SEMIBOLD',
            style: AppTextTheme.overline(color: inkMuted)),
        const SizedBox(height: 8),
        Text('accentLine 20px Serif: "Waktu istirahat sejenak."',
            style: AppTextTheme.accentLine(color: ink)),
      ],
    );
  }

  Widget _buildSubjectColorsGrid(Color ink) {
    const names = [
      'Sage',
      'Clay',
      'Sky',
      'Sand',
      'Rose',
      'Mint',
      'Slate',
      'Moss',
      'Apricot',
      'Lilac',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(AppColors.subjectPalette.length, (i) {
        final color = AppColors.subjectPalette[i];
        final name = names[i];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(name, style: AppTextTheme.label(color: ink)),
            ],
          ),
        );
      }),
    );
  }
}
