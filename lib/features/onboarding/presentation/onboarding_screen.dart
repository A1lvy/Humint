import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:humint/core/routing/app_router.dart';
import 'package:humint/core/theme/app_colors.dart';
import 'package:humint/core/theme/app_text_theme.dart';
import 'package:humint/core/theme/glass_tokens.dart';
import 'package:humint/core/widgets/glass_surface.dart';
import 'package:humint/features/onboarding/data/onboarding_provider.dart';
import 'package:humint/features/subjects/data/subject_providers.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

/// Supported vocational majors for Indonesian SMK students.
class SmkMajor {
  const SmkMajor({
    required this.id,
    required this.name,
    required this.fullName,
    required this.icon,
  });

  final String id;
  final String name;
  final String fullName;
  final IconData icon;
}

const List<SmkMajor> kSmkMajors = [
  SmkMajor(
    id: 'TKJ',
    name: 'TKJ',
    fullName: 'Teknik Komputer & Jaringan',
    icon: PhosphorIconsRegular.hardDrives,
  ),
  SmkMajor(
    id: 'RPL',
    name: 'RPL',
    fullName: 'Rekayasa Perangkat Lunak',
    icon: PhosphorIconsRegular.code,
  ),
  SmkMajor(
    id: 'DKV',
    name: 'DKV',
    fullName: 'Desain Komunikasi Visual',
    icon: PhosphorIconsRegular.palette,
  ),
  SmkMajor(
    id: 'Akuntansi',
    name: 'Akuntansi',
    fullName: 'Akuntansi & Keuangan Lembaga',
    icon: PhosphorIconsRegular.calculator,
  ),
  SmkMajor(
    id: 'Perkantoran',
    name: 'Perkantoran',
    fullName: 'Manajemen Perkantoran',
    icon: PhosphorIconsRegular.briefcase,
  ),
  SmkMajor(
    id: 'Pemasaran',
    name: 'Pemasaran',
    fullName: 'Bisnis Daring & Pemasaran',
    icon: PhosphorIconsRegular.trendUp,
  ),
  SmkMajor(
    id: 'Otomotif',
    name: 'Otomotif',
    fullName: 'Teknik Kendaraan Ringan',
    icon: PhosphorIconsRegular.wrench,
  ),
  SmkMajor(
    id: 'Tata Boga',
    name: 'Tata Boga',
    fullName: 'Kuliner & Tata Boga',
    icon: PhosphorIconsRegular.cookingPot,
  ),
  SmkMajor(
    id: 'Perhotelan',
    name: 'Perhotelan',
    fullName: 'Perhotelan & Pariwisata',
    icon: PhosphorIconsRegular.buildings,
  ),
  SmkMajor(
    id: 'Umum',
    name: 'Umum',
    fullName: 'SMK Umum / Lainnya',
    icon: PhosphorIconsRegular.graduationCap,
  ),
];

/// Onboarding screen:
/// - Step 1: Welcome & Value Proposition.
/// - Step 2: Vocational Major Selection & Auto-Seeding.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  String _selectedMajor = 'RPL';
  bool _isLoading = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOutCubic,
    );
  }

  void _skipOnboarding() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final subjectRepo = ref.read(subjectRepositoryProvider);
      await subjectRepo.seedForMajor('Umum');
      await ref.read(onboardingProvider.notifier).complete(major: 'Umum');

      if (mounted) {
        GoRouter.maybeOf(context)?.go(AppRoutes.home);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _completeOnboarding() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      // 1. Seed initial subjects for chosen SMK major
      final subjectRepo = ref.read(subjectRepositoryProvider);
      await subjectRepo.seedForMajor(_selectedMajor);

      // 2. Mark onboarding as complete in SharedPreferences
      await ref
          .read(onboardingProvider.notifier)
          .complete(major: _selectedMajor);

      // 3. Navigate to Dashboard
      if (mounted) {
        GoRouter.maybeOf(context)?.go(AppRoutes.home);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final inkMuted = isDark ? AppColors.inkMutedDark : AppColors.inkMutedLight;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            // Top page indicators & Skip button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        for (int i = 0; i < 2; i++)
                          Expanded(
                            child: Container(
                              height: 4,
                              margin: EdgeInsets.only(right: i == 0 ? 8 : 0),
                              decoration: BoxDecoration(
                                color: _currentPage >= i
                                    ? AppColors.ember
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.15)
                                        : Colors.black.withValues(alpha: 0.1)),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: _isLoading ? null : _skipOnboarding,
                    child: Text(
                      'Lewati',
                      style: AppTextTheme.label(color: inkMuted),
                    ),
                  ),
                ],
              ),
            ),

            // Main PageView content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (page) => setState(() => _currentPage = page),
                children: [
                  _buildWelcomeStep(
                      ink: ink, inkMuted: inkMuted, isDark: isDark),
                  _buildMajorStep(ink: ink, inkMuted: inkMuted, isDark: isDark),
                ],
              ),
            ),

            // Bottom action button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : (_currentPage == 0 ? _nextPage : _completeOnboarding),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ember,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          _currentPage == 0 ? 'Lanjutkan' : 'Mulai Belajar',
                          style:
                              AppTextTheme.label(color: Colors.white).copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 1: Welcome & Philosophy ──────────────────────────────────────────
  Widget _buildWelcomeStep({
    required Color ink,
    required Color inkMuted,
    required bool isDark,
  }) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: [
        const SizedBox(height: 24),

        // Brand Title
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.ember.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.ember.withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(
                PhosphorIconsBold.checkSquareOffset,
                color: AppColors.ember,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Text(
              'Humint',
              style: AppTextTheme.wordmark(color: ink),
            ),
          ],
        ),

        const SizedBox(height: 16),

        Text(
          'Manajemen tugas & akademik cerdas untuk siswa SMK.',
          style: AppTextTheme.title(color: ink),
        ),
        const SizedBox(height: 8),
        Text(
          'Bukan sekadar to-do list. Humint dirancang khusus membantu siswa vokasi menyelesaikan tugas produktif, praktikum, dan ujian tepat waktu.',
          style: AppTextTheme.body(color: inkMuted),
        ),

        const SizedBox(height: 32),

        // Highlights cards
        _buildHighlightCard(
          icon: PhosphorIconsRegular.folders,
          title: 'Organisasi Mata Pelajaran',
          description:
              'Mata pelajaran umum dan kejuruan disiapkan otomatis sesuai kurikulum SMK.',
          ink: ink,
          inkMuted: inkMuted,
        ),
        const SizedBox(height: 14),
        _buildHighlightCard(
          icon: PhosphorIconsRegular.bellRinging,
          title: 'Pengingat & Anti-Telat',
          description:
              'Notifikasi cerdas sebelum tenggat waktu tiba agar tugas praktikum tidak menumpuk.',
          ink: ink,
          inkMuted: inkMuted,
        ),
        const SizedBox(height: 14),
        _buildHighlightCard(
          icon: PhosphorIconsRegular.chartLineUp,
          title: 'Statistik & Streak Produktif',
          description:
              'Pantau ketepatan waktu pengumpulan dan bangun ritme belajar harian yang konsisten.',
          ink: ink,
          inkMuted: inkMuted,
        ),
      ],
    );
  }

  Widget _buildHighlightCard({
    required IconData icon,
    required String title,
    required String description,
    required Color ink,
    required Color inkMuted,
  }) {
    return GlassSurface(
      variant: GlassVariant.card,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.ember.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.ember, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextTheme.label(color: ink)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: AppTextTheme.meta(color: inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Step 2: Major Selection ───────────────────────────────────────────────
  Widget _buildMajorStep({
    required Color ink,
    required Color inkMuted,
    required bool isDark,
  }) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      children: [
        const SizedBox(height: 16),
        Text(
          'Pilih Jurusan SMK',
          style: AppTextTheme.title(color: ink),
        ),
        const SizedBox(height: 6),
        Text(
          'Pilih jurusanmu untuk menyiapkan mata pelajaran kejuruan secara instan. Kamu tetap bisa mengubahnya nanti.',
          style: AppTextTheme.body(color: inkMuted),
        ),
        const SizedBox(height: 20),

        // Grid of Majors
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: kSmkMajors.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.35,
          ),
          itemBuilder: (context, index) {
            final major = kSmkMajors[index];
            final isSelected = _selectedMajor == major.id;

            return InkWell(
              onTap: () => setState(() => _selectedMajor = major.id),
              borderRadius: BorderRadius.circular(16),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.ember.withValues(alpha: 0.14)
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.03)),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.ember
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : Colors.black.withValues(alpha: 0.07)),
                    width: isSelected ? 2.0 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(
                          major.icon,
                          size: 24,
                          color: isSelected ? AppColors.ember : inkMuted,
                        ),
                        if (isSelected)
                          const Icon(
                            PhosphorIconsFill.checkCircle,
                            size: 18,
                            color: AppColors.ember,
                          ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          major.name,
                          style: AppTextTheme.label(
                            color: isSelected ? AppColors.ember : ink,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          major.fullName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextTheme.overline(color: inkMuted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 16),
      ],
    );
  }
}
