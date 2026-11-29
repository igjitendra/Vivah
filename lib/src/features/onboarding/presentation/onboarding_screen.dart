import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/localization/language_registry.dart';
import '../../../core/localization/locale_notifier.dart';
import '../../../core/localization/models/language_spec.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../domain/entities/family_profile.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/express_squish.dart';
import '../../family_profile/domain/family_relation_helper.dart';
import '../../family_profile/presentation/widgets/add_edit_member_dialog.dart';
import 'widgets/onboarding_language_sheet.dart';

/// Multi-step interactive Onboarding flow:
/// 1. Attractive Welcome Hero + instant in-place Language switcher
/// 2. Family Profile setup (Family Name, Head, Village, Mobile, Gotra)
/// 3. Family Members quick setup (including Wife/Husband & full dialog)
/// 4. Offline Privacy & Setup Summary -> Enter App
class OnboardingScreen extends ConsumerStatefulWidget {
  /// Whether this screen was opened from Settings as an app tour
  final bool isFromSettings;

  const OnboardingScreen({
    super.key,
    this.isFromSettings = false,
  });

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _totalPages = 4;

  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Slide 2: Family Profile Form Controllers
  final TextEditingController _familyNameCtrl = TextEditingController();
  final TextEditingController _headCtrl = TextEditingController();
  final TextEditingController _nativePlaceCtrl = TextEditingController();
  final TextEditingController _currentCityCtrl = TextEditingController();
  final TextEditingController _gotraCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  bool _showOptionalFamilyFields = false;

  // Slide 3: Inline Member Quick-Add
  final TextEditingController _memberNameCtrl = TextEditingController();
  final TextEditingController _memberPhoneCtrl = TextEditingController();
  String _selectedRelKey = 'wife';
  List<FamilyMember> _members = [];

  FamilyProfile _baseProfile = const FamilyProfile();
  bool _hydratedExisting = false;
  bool _membersModified = false;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    _loadExistingProfileIfAny();
  }

  Future<void> _loadExistingProfileIfAny() async {
    try {
      final repo = ref.read(familyProfileRepositoryProvider);
      final existing = await repo.getFamilyProfile();
      if (!mounted || _hydratedExisting) return;
      _hydrateFromProfile(existing);
    } catch (_) {}
  }

  void _hydrateFromProfile(FamilyProfile existing) {
    _hydratedExisting = true;
    _baseProfile = existing;
    if (existing.isEmpty) return;

    if (_familyNameCtrl.text.isEmpty) _familyNameCtrl.text = existing.familyName;
    if (_headCtrl.text.isEmpty) _headCtrl.text = existing.headOfFamily;
    if (_nativePlaceCtrl.text.isEmpty) _nativePlaceCtrl.text = existing.nativePlace;
    if (_currentCityCtrl.text.isEmpty) _currentCityCtrl.text = existing.currentCity;
    if (_gotraCtrl.text.isEmpty) _gotraCtrl.text = existing.gotra;
    if (_phoneCtrl.text.isEmpty) _phoneCtrl.text = existing.primaryPhone;
    if (_currentCityCtrl.text.isNotEmpty || _gotraCtrl.text.isNotEmpty) {
      _showOptionalFamilyFields = true;
    }
    if (!_membersModified && _members.isEmpty && existing.members.isNotEmpty) {
      _members = List<FamilyMember>.from(existing.members);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _pageController.dispose();
    _familyNameCtrl.dispose();
    _headCtrl.dispose();
    _nativePlaceCtrl.dispose();
    _currentCityCtrl.dispose();
    _gotraCtrl.dispose();
    _phoneCtrl.dispose();
    _memberNameCtrl.dispose();
    _memberPhoneCtrl.dispose();
    super.dispose();
  }

  String _pickField(TextEditingController ctrl, String fallback) {
    final trimmed = ctrl.text.trim();
    if (trimmed.isNotEmpty) return trimmed;
    return widget.isFromSettings ? fallback : '';
  }

  Future<void> _persistFamilyIfEntered() async {
    final famName = _familyNameCtrl.text.trim();
    final headName = _headCtrl.text.trim();
    final native = _nativePlaceCtrl.text.trim();
    final city = _currentCityCtrl.text.trim();
    final gotra = _gotraCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();

    final hasAnyTyped = famName.isNotEmpty ||
        headName.isNotEmpty ||
        native.isNotEmpty ||
        city.isNotEmpty ||
        gotra.isNotEmpty ||
        phone.isNotEmpty ||
        _membersModified;

    if (!hasAnyTyped) return;

    final updated = _baseProfile.copyWith(
      familyName: _pickField(_familyNameCtrl, _baseProfile.familyName),
      headOfFamily: _pickField(_headCtrl, _baseProfile.headOfFamily),
      nativePlace: _pickField(_nativePlaceCtrl, _baseProfile.nativePlace),
      currentCity: _pickField(_currentCityCtrl, _baseProfile.currentCity),
      gotra: _pickField(_gotraCtrl, _baseProfile.gotra),
      primaryPhone: _pickField(_phoneCtrl, _baseProfile.primaryPhone),
      members: _membersModified ? _members : _baseProfile.members,
    );

    final repo = ref.read(familyProfileRepositoryProvider);
    await repo.saveFamilyProfile(updated);
  }

  Future<void> _completeOnboarding() async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    FocusScope.of(context).unfocus();

    try {
      await _persistFamilyIfEntered();
      final settingsRepo = ref.read(settingsRepositoryProvider);
      await settingsRepo.setSetting('onboarding_completed', 'true');
    } catch (_) {}

    if (!mounted) return;
    if (widget.isFromSettings) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _goToPage(int page) {
    FocusScope.of(context).unfocus();
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _goToPage(_currentPage + 1);
    } else {
      _completeOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _goToPage(_currentPage - 1);
    }
  }

  void _quickAddMember(AppLocalizations l10n) {
    final name = _memberNameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.memberNameHint),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final relLabel = FamilyRelationHelper.labelForKey(_selectedRelKey, l10n);
    final phone = _memberPhoneCtrl.text.trim();
    final newMember = FamilyMember(
      id: 'mem_${DateTime.now().millisecondsSinceEpoch}_${_members.length}',
      name: name,
      relationship: relLabel,
      phone: phone.isEmpty ? null : phone,
      gender: FamilyRelationHelper.suggestedGender(_selectedRelKey),
    );

    setState(() {
      _members = [..._members, newMember];
      _membersModified = true;
      _memberNameCtrl.clear();
      _memberPhoneCtrl.clear();
    });
    FocusScope.of(context).unfocus();
  }

  void _addHeadAsMember(AppLocalizations l10n) {
    final headName = _headCtrl.text.trim();
    if (headName.isEmpty) return;
    final newMember = FamilyMember(
      id: 'mem_head_${DateTime.now().millisecondsSinceEpoch}',
      name: headName,
      relationship: l10n.famRelSelf,
      phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      gender: 'Male',
    );
    setState(() {
      _members = [newMember, ..._members];
      _membersModified = true;
    });
  }

  void _openFullMemberDialog(AppLocalizations l10n, {FamilyMember? existing, int? index}) {
    AddEditMemberDialog.show(
      context,
      existingMember: existing,
      initialRelationKey: existing == null ? _selectedRelKey : null,
      onSave: (member) {
        setState(() {
          if (index != null && index >= 0 && index < _members.length) {
            final copy = List<FamilyMember>.from(_members);
            copy[index] = member;
            _members = copy;
          } else {
            _members = [..._members, member];
          }
          _membersModified = true;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final currentLocale = ref.watch(localeProvider);
    final activeLanguage = ref.watch(currentLanguageSpecProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleFor(
        topBackground: theme.scaffoldBackgroundColor,
        bottomBackground: theme.scaffoldBackgroundColor,
      ),
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              // Compact Top Navigation Bar (on Slides 2-4; Slide 1 has its own integrated Hero skip)
              if (_currentPage > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            AppSymbol(
                              size: 26,
                              pageColor: semantic.heroHighlight,
                              checkmarkColor: semantic.primary,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                l10n.appName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: semantic.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: semantic.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_currentPage + 1}/$_totalPages',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: semantic.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_currentPage < _totalPages - 1) ...[
                        const SizedBox(width: 8),
                        ExpressSquish(
                          onTap: _completeOnboarding,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: semantic.cardSubtleBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: semantic.cardBorder),
                            ),
                            child: Text(
                              l10n.onboardingSkip,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: semantic.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

              // Main 4-Slide Interactive Carousel
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (page) {
                    FocusScope.of(context).unfocus();
                    setState(() => _currentPage = page);
                  },
                  children: [
                    // Slide 1: Attractive Welcome + Instant Language Switcher
                    _WelcomeLanguageSlide(
                      semantic: semantic,
                      l10n: l10n,
                      currentLocale: currentLocale,
                      activeLanguage: activeLanguage,
                      onSkip: _completeOnboarding,
                      onSelectLanguage: (spec) {
                        ref.read(localeProvider.notifier).setLanguage(spec);
                      },
                      onOpenAllLanguages: () =>
                          OnboardingLanguageSheet.show(context),
                    ),

                    // Slide 2: Family Profile Setup
                    _FamilySetupSlide(
                      semantic: semantic,
                      l10n: l10n,
                      familyNameCtrl: _familyNameCtrl,
                      headCtrl: _headCtrl,
                      nativePlaceCtrl: _nativePlaceCtrl,
                      currentCityCtrl: _currentCityCtrl,
                      gotraCtrl: _gotraCtrl,
                      phoneCtrl: _phoneCtrl,
                      showOptionalFields: _showOptionalFamilyFields,
                      onToggleOptional: () => setState(
                        () => _showOptionalFamilyFields =
                            !_showOptionalFamilyFields,
                      ),
                    ),

                    // Slide 3: Quick Add Family Members
                    _FamilyMembersSlide(
                      semantic: semantic,
                      l10n: l10n,
                      headName: _headCtrl.text.trim(),
                      memberNameCtrl: _memberNameCtrl,
                      memberPhoneCtrl: _memberPhoneCtrl,
                      selectedRelKey: _selectedRelKey,
                      members: _members,
                      onSelectRelKey: (key) =>
                          setState(() => _selectedRelKey = key),
                      onQuickAdd: () => _quickAddMember(l10n),
                      onOpenFullAdd: () => _openFullMemberDialog(l10n),
                      onAddHeadAsMember: () => _addHeadAsMember(l10n),
                      onEditMember: (idx) => _openFullMemberDialog(
                        l10n,
                        existing: _members[idx],
                        index: idx,
                      ),
                      onRemoveMember: (idx) {
                        setState(() {
                          final copy = List<FamilyMember>.from(_members);
                          copy.removeAt(idx);
                          _members = copy;
                          _membersModified = true;
                        });
                      },
                    ),

                    // Slide 4: Ready & Setup Summary
                    _ReadySummarySlide(
                      semantic: semantic,
                      l10n: l10n,
                      activeLanguage: activeLanguage,
                      familyName: _familyNameCtrl.text.trim(),
                      headName: _headCtrl.text.trim(),
                      nativePlace: _nativePlaceCtrl.text.trim(),
                      members: _members,
                    ),
                  ],
                ),
              ),

              // Bottom Indicator Dots + Navigation CTA
              Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(
                    top: BorderSide(
                      color: semantic.cardBorder.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    if (_currentPage > 0) ...[
                      Tooltip(
                        message: l10n.onboardingBack,
                        child: ExpressSquish(
                          onTap: _previousPage,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: semantic.cardBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: semantic.cardBorder),
                            ),
                            alignment: Alignment.center,
                            child: Icon(Icons.arrow_back_rounded,
                                size: 20, color: semantic.textPrimary),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],

                    // Animated Progress Dots
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(_totalPages, (index) {
                        final bool isActive = index == _currentPage;
                        return GestureDetector(
                          onTap: () => _goToPage(index),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            margin: const EdgeInsets.only(right: 5),
                            width: isActive ? 18 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? semantic.primary
                                  : semantic.cardBorder,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(width: 8),

                    // Primary Next / Finish CTA
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: ExpressSquish(
                          onTap: _isCompleting ? () {} : _nextPage,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: _currentPage == _totalPages - 1
                                  ? semantic.primary
                                  : semantic.secondary,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: (_currentPage == _totalPages - 1
                                          ? semantic.primary
                                          : semantic.secondary)
                                      .withValues(alpha: 0.30),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isCompleting)
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: semantic.onVibrant,
                                    ),
                                  )
                                else ...[
                                  Flexible(
                                    child: Text(
                                      _currentPage == _totalPages - 1
                                          ? l10n.onboardingFinishCta
                                          : l10n.onboardingNext,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: semantic.onVibrant,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    _currentPage == _totalPages - 1
                                        ? Icons.check_circle_outline_rounded
                                        : Icons.arrow_forward_rounded,
                                    size: 18,
                                    color: semantic.onVibrant,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Slide 1: Festive Hero Welcome Card + Instant In-Place Language Switcher
class _WelcomeLanguageSlide extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final Locale currentLocale;
  final LanguageSpec activeLanguage;
  final VoidCallback onSkip;
  final ValueChanged<LanguageSpec> onSelectLanguage;
  final VoidCallback onOpenAllLanguages;

  const _WelcomeLanguageSlide({
    required this.semantic,
    required this.l10n,
    required this.currentLocale,
    required this.activeLanguage,
    required this.onSkip,
    required this.onSelectLanguage,
    required this.onOpenAllLanguages,
  });

  static const List<String> _featuredLangCodes = [
    'hi',
    'en',
    'ur',
    'mr',
    'gu',
    'pa',
    'bn',
    'ta',
  ];

  @override
  Widget build(BuildContext context) {
    final registry = LanguageRegistry.instance;
    final allLanguages = registry.getAllLanguages();
    final featuredSpecs = _featuredLangCodes
        .map(registry.getLanguage)
        .whereType<LanguageSpec>()
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Attractive Gradient Hero Welcome Banner
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [semantic.heroStart, semantic.heroEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: semantic.heroStart.withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // Subtle decorative ambient circles
                  Positioned(
                    right: -28,
                    top: -28,
                    child: Container(
                      width: 132,
                      height: 132,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: semantic.heroHighlight.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -34,
                    bottom: -36,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: semantic.primary.withValues(alpha: 0.14),
                      ),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                    child: Column(
                      children: [
                        // Top bar inside Hero: Welcome badge + Skip
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color:
                                      semantic.onHero.withValues(alpha: 0.13),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color:
                                        semantic.onHero.withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Text(
                                  l10n.onboardingWelcomeBadge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: semantic.heroHighlight,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ExpressSquish(
                              onTap: onSkip,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color:
                                      semantic.onHero.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  l10n.onboardingSkip,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: semantic.onHero,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Center Glowing Brand Symbol
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: semantic.onHero.withValues(alpha: 0.12),
                            border: Border.all(
                              color:
                                  semantic.heroHighlight.withValues(alpha: 0.45),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: semantic.primary.withValues(alpha: 0.25),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: AppSymbol(
                            size: 50,
                            pageColor: semantic.heroHighlight,
                            checkmarkColor: semantic.primary,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // App Wordmark
                        Text(
                          (currentLocale.languageCode == 'en' ||
                                  currentLocale.languageCode == 'ur')
                              ? l10n.appName
                              : 'व्यवहार',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            color: semantic.onHero,
                            letterSpacing: 0.4,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          l10n.appTagline,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: semantic.heroHighlight,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 3 Compact Value Badges (Wrap prevents overflow on narrow screens)
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _HeroValuePill(
                              icon: Icons.compare_arrows_rounded,
                              label: l10n.onboardingPillLedger,
                              semantic: semantic,
                            ),
                            _HeroValuePill(
                              icon: Icons.receipt_long_rounded,
                              label: l10n.onboardingPillSlip,
                              semantic: semantic,
                            ),
                            _HeroValuePill(
                              icon: Icons.verified_user_outlined,
                              label: l10n.onboardingPillOffline,
                              semantic: semantic,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // 2. Instant In-Place Language Switcher Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: semantic.cardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: semantic.cardBorder),
              boxShadow: [
                BoxShadow(
                  color: semantic.shadow.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: semantic.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.translate_rounded,
                        size: 18,
                        color: semantic.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.onboardingChooseLang,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: semantic.textPrimary,
                            ),
                          ),
                          Text(
                            l10n.onboardingLangInstantHint,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: semantic.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Featured Language Pills
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ...featuredSpecs.map((spec) {
                      final isSelected =
                          currentLocale.languageCode == spec.languageCode &&
                              (spec.scriptCode == null ||
                                  currentLocale.scriptCode == spec.scriptCode);
                      return _LanguagePill(
                        spec: spec,
                        isSelected: isSelected,
                        semantic: semantic,
                        onTap: () => onSelectLanguage(spec),
                      );
                    }),
                    // If active language is outside featured list, display it clearly
                    if (!featuredSpecs.any((s) =>
                        currentLocale.languageCode == s.languageCode &&
                        (s.scriptCode == null ||
                            currentLocale.scriptCode == s.scriptCode)))
                      _LanguagePill(
                        spec: activeLanguage,
                        isSelected: true,
                        semantic: semantic,
                        onTap: () {},
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // All 25+ Languages Modal Trigger
                InkWell(
                  onTap: onOpenAllLanguages,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: semantic.cardSubtleBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: semantic.cardBorder),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.language_rounded,
                            size: 16, color: semantic.primary),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            '${l10n.onboardingAllLanguagesBtn} (${allLanguages.length})',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: semantic.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded,
                            size: 16, color: semantic.textSecondary),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroValuePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final AppSemanticColors semantic;

  const _HeroValuePill({
    required this.icon,
    required this.label,
    required this.semantic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: semantic.onHero.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: semantic.onHero.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: semantic.heroHighlight),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: semantic.onHero,
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguagePill extends StatelessWidget {
  final LanguageSpec spec;
  final bool isSelected;
  final AppSemanticColors semantic;
  final VoidCallback onTap;

  const _LanguagePill({
    required this.spec,
    required this.isSelected,
    required this.semantic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? semantic.primary : semantic.cardSubtleBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? semantic.primary : semantic.cardBorder,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              Icon(Icons.check_circle_rounded,
                  size: 15, color: semantic.onVibrant),
              const SizedBox(width: 5),
            ],
            Text(
              spec.nameNative,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? semantic.onVibrant : semantic.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slide 2: Family Profile Setup Form
class _FamilySetupSlide extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final TextEditingController familyNameCtrl;
  final TextEditingController headCtrl;
  final TextEditingController nativePlaceCtrl;
  final TextEditingController currentCityCtrl;
  final TextEditingController gotraCtrl;
  final TextEditingController phoneCtrl;
  final bool showOptionalFields;
  final VoidCallback onToggleOptional;

  const _FamilySetupSlide({
    required this.semantic,
    required this.l10n,
    required this.familyNameCtrl,
    required this.headCtrl,
    required this.nativePlaceCtrl,
    required this.currentCityCtrl,
    required this.gotraCtrl,
    required this.phoneCtrl,
    required this.showOptionalFields,
    required this.onToggleOptional,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SlideHeader(
            icon: Icons.family_restroom_rounded,
            badgeText: l10n.onboardingStepFamilyBadge,
            title: l10n.onboardingStepFamilyTitle,
            subtitle: l10n.onboardingStepFamilySubtitle,
            accent: semantic.primary,
            semantic: semantic,
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: semantic.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: semantic.cardBorder),
              boxShadow: [
                BoxShadow(
                  color: semantic.shadow.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OnboardingField(
                  label: l10n.familyName,
                  hint: l10n.familyNameHint,
                  icon: Icons.home_work_outlined,
                  controller: familyNameCtrl,
                  semantic: semantic,
                ),
                const SizedBox(height: 12),
                _OnboardingField(
                  label: l10n.headOfFamily,
                  hint: l10n.headOfFamilyHint,
                  icon: Icons.person_outline_rounded,
                  controller: headCtrl,
                  semantic: semantic,
                ),
                const SizedBox(height: 12),
                _OnboardingField(
                  label: l10n.nativePlace,
                  hint: l10n.nativePlaceHint,
                  icon: Icons.location_on_outlined,
                  controller: nativePlaceCtrl,
                  semantic: semantic,
                ),
                const SizedBox(height: 12),
                _OnboardingField(
                  label: '${l10n.primaryPhone} (${l10n.optionalField})',
                  hint: '9876543210',
                  icon: Icons.phone_outlined,
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  semantic: semantic,
                ),

                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 220),
                  crossFadeState: showOptionalFields
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox.shrink(),
                  secondChild: Column(
                    children: [
                      const SizedBox(height: 12),
                      _OnboardingField(
                        label: '${l10n.currentCity} (${l10n.optionalField})',
                        hint: l10n.currentCityHint,
                        icon: Icons.location_city_outlined,
                        controller: currentCityCtrl,
                        semantic: semantic,
                      ),
                      const SizedBox(height: 12),
                      _OnboardingField(
                        label: '${l10n.gotra} (${l10n.optionalField})',
                        hint: l10n.gotraHint,
                        icon: Icons.auto_awesome_outlined,
                        controller: gotraCtrl,
                        semantic: semantic,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onToggleOptional,
                    style: TextButton.styleFrom(
                      foregroundColor: semantic.primary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 4),
                    ),
                    icon: Icon(
                      showOptionalFields
                          ? Icons.expand_less_rounded
                          : Icons.add_circle_outline_rounded,
                      size: 18,
                    ),
                    label: Text(
                      showOptionalFields
                          ? l10n.onboardingHideMoreDetails
                          : l10n.onboardingMoreFamilyDetails,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Slide 3: Quick Add Family Members (includes Wife/Husband + full dialog)
class _FamilyMembersSlide extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final String headName;
  final TextEditingController memberNameCtrl;
  final TextEditingController memberPhoneCtrl;
  final String selectedRelKey;
  final List<FamilyMember> members;
  final ValueChanged<String> onSelectRelKey;
  final VoidCallback onQuickAdd;
  final VoidCallback onOpenFullAdd;
  final VoidCallback onAddHeadAsMember;
  final ValueChanged<int> onEditMember;
  final ValueChanged<int> onRemoveMember;

  const _FamilyMembersSlide({
    required this.semantic,
    required this.l10n,
    required this.headName,
    required this.memberNameCtrl,
    required this.memberPhoneCtrl,
    required this.selectedRelKey,
    required this.members,
    required this.onSelectRelKey,
    required this.onQuickAdd,
    required this.onOpenFullAdd,
    required this.onAddHeadAsMember,
    required this.onEditMember,
    required this.onRemoveMember,
  });

  @override
  Widget build(BuildContext context) {
    final hasSelfMember = members.any(
      (m) => FamilyRelationHelper.normalizeKey(m.relationship) == 'self',
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SlideHeader(
            icon: Icons.group_add_rounded,
            badgeText: l10n.onboardingStepMembersBadge,
            title: l10n.onboardingStepMembersTitle,
            subtitle: l10n.onboardingStepMembersSubtitle,
            accent: semantic.mila,
            semantic: semantic,
          ),
          const SizedBox(height: 14),

          // Convenience 1-tap button if Head of Family was typed in Slide 2
          if (headName.isNotEmpty && !hasSelfMember) ...[
            InkWell(
              onTap: onAddHeadAsMember,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: semantic.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: semantic.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.person_add_alt_1_rounded,
                        size: 18, color: semantic.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${l10n.onboardingAddHeadAsMember}: $headName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: semantic.primary,
                        ),
                      ),
                    ),
                    Icon(Icons.add_circle_rounded,
                        size: 20, color: semantic.primary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Inline Quick-Add Card
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: semantic.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: semantic.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.relationship,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: semantic.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),

                // Quick relation chips (Wife, Husband, Son, Daughter, Father, Mother)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: FamilyRelationHelper.quickRelationKeys.map((key) {
                    final selected = selectedRelKey == key;
                    return InkWell(
                      onTap: () => onSelectRelKey(key),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: selected
                              ? semantic.primary.withValues(alpha: 0.14)
                              : semantic.cardSubtleBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: selected
                                ? semantic.primary
                                : semantic.cardBorder,
                            width: selected ? 1.4 : 1.0,
                          ),
                        ),
                        child: Text(
                          FamilyRelationHelper.labelForKey(key, l10n),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? semantic.primary
                                : semantic.textPrimary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),

                // Full Relationship Dropdown (all 16 relations)
                DropdownButtonFormField<String>(
                  key: ValueKey('onb_rel_$selectedRelKey'),
                  value: FamilyRelationHelper.relationKeys
                          .contains(selectedRelKey)
                      ? selectedRelKey
                      : 'wife',
                  dropdownColor: semantic.cardBg,
                  style: TextStyle(color: semantic.textPrimary, fontSize: 14.5),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: semantic.cardSubtleBg,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 11),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: semantic.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: semantic.cardBorder),
                    ),
                  ),
                  items: FamilyRelationHelper.relationKeys.map((key) {
                    return DropdownMenuItem(
                      value: key,
                      child: Text(FamilyRelationHelper.labelForKey(key, l10n)),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) onSelectRelKey(val);
                  },
                ),
                const SizedBox(height: 10),

                _OnboardingField(
                  label: l10n.memberName,
                  hint: l10n.memberNameHint,
                  icon: Icons.person_outline,
                  controller: memberNameCtrl,
                  semantic: semantic,
                ),
                const SizedBox(height: 10),

                _OnboardingField(
                  label: '${l10n.primaryPhone} (${l10n.optionalField})',
                  hint: '9876543210',
                  icon: Icons.phone_outlined,
                  controller: memberPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  semantic: semantic,
                ),
                const SizedBox(height: 12),

                ElevatedButton.icon(
                  onPressed: onQuickAdd,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: semantic.primary,
                    foregroundColor: semantic.onVibrant,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(
                    l10n.onboardingQuickAddBtn,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),

                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: onOpenFullAdd,
                  style: TextButton.styleFrom(
                    foregroundColor: semantic.textSecondary,
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: Text(
                    l10n.onboardingFullDetailsAdd,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          // Live Added Members List
          if (members.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              l10n.onboardingAddedCount(members.length),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: semantic.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            ...members.asMap().entries.map((entry) {
              final idx = entry.key;
              final m = entry.value;
              final relColor = FamilyRelationHelper.badgeColor(m.relationship);
              final relDisplay =
                  FamilyRelationHelper.displayLabel(m.relationship, l10n);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: semantic.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: semantic.cardBorder),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: relColor.withValues(alpha: 0.14),
                      child: Text(
                        m.name.isNotEmpty
                            ? m.name.characters.first.toUpperCase()
                            : '?',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: relColor,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: semantic.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              relDisplay,
                              if (m.phone != null && m.phone!.isNotEmpty)
                                m.phone!,
                            ].join(' • '),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: relColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.edit_outlined,
                          size: 18, color: semantic.textSecondary),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onEditMember(idx),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded,
                          size: 18, color: semantic.diya),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onRemoveMember(idx),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

/// Slide 4: Privacy, Features & Setup Summary Finale
class _ReadySummarySlide extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final LanguageSpec activeLanguage;
  final String familyName;
  final String headName;
  final String nativePlace;
  final List<FamilyMember> members;

  const _ReadySummarySlide({
    required this.semantic,
    required this.l10n,
    required this.activeLanguage,
    required this.familyName,
    required this.headName,
    required this.nativePlace,
    required this.members,
  });

  @override
  Widget build(BuildContext context) {
    final hasFamily =
        familyName.isNotEmpty || headName.isNotEmpty || nativePlace.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SlideHeader(
            icon: Icons.verified_user_rounded,
            badgeText: l10n.onboardingStepReadyBadge,
            title: l10n.onboardingStepReadyTitle,
            subtitle: l10n.onboardingStepReadySubtitle,
            accent: semantic.mila,
            semantic: semantic,
          ),
          const SizedBox(height: 16),

          // Live Setup Summary Card
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: semantic.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: semantic.primary.withValues(alpha: 0.35),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: semantic.shadow.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.checklist_rounded,
                        size: 18, color: semantic.primary),
                    const SizedBox(width: 8),
                    Text(
                      l10n.onboardingSummaryTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: semantic.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SummaryRow(
                  icon: Icons.translate_rounded,
                  label: l10n.selectLanguage,
                  value: activeLanguage.nameNative,
                  semantic: semantic,
                ),
                const SizedBox(height: 8),
                _SummaryRow(
                  icon: Icons.family_restroom_rounded,
                  label: l10n.familyProfile,
                  value: hasFamily
                      ? [
                          if (familyName.isNotEmpty) familyName,
                          if (headName.isNotEmpty) headName,
                          if (nativePlace.isNotEmpty) nativePlace,
                        ].join(' • ')
                      : l10n.onboardingNotEnteredYet,
                  isMuted: !hasFamily,
                  semantic: semantic,
                ),
                const SizedBox(height: 8),
                _SummaryRow(
                  icon: Icons.groups_rounded,
                  label: l10n.familyMembers,
                  value: members.isNotEmpty
                      ? '${members.length} (${members.take(3).map((m) => m.name).join(', ')}${members.length > 3 ? '...' : ''})'
                      : l10n.onboardingNotEnteredYet,
                  isMuted: members.isEmpty,
                  semantic: semantic,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3 Core Guarantees Card
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: semantic.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: semantic.cardBorder),
            ),
            child: Column(
              children: [
                _SlideFeatureRow(
                  icon: Icons.receipt_long_rounded,
                  title: l10n.onboardingSlide1Badge,
                  detail: l10n.onboardingSlide1Detail1,
                  semantic: semantic,
                ),
                const SizedBox(height: 10),
                _SlideFeatureRow(
                  icon: Icons.print_rounded,
                  title: l10n.onboardingFeatureSlipTitle,
                  detail: l10n.onboardingFeatureSlipDesc,
                  semantic: semantic,
                ),
                const SizedBox(height: 10),
                _SlideFeatureRow(
                  icon: Icons.lock_outline_rounded,
                  title: l10n.onboardingSlide3TitlePoint1,
                  detail: l10n.onboardingSlide3Detail1,
                  semantic: semantic,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideHeader extends StatelessWidget {
  final IconData icon;
  final String badgeText;
  final String title;
  final String subtitle;
  final Color accent;
  final AppSemanticColors semantic;

  const _SlideHeader({
    required this.icon,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.semantic,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            shape: BoxShape.circle,
            border: Border.all(color: accent.withValues(alpha: 0.28), width: 1.5),
          ),
          child: Icon(icon, size: 36, color: accent),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            badgeText,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: semantic.textPrimary,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: semantic.textSecondary,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _OnboardingField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final AppSemanticColors semantic;
  final TextInputType? keyboardType;

  const _OnboardingField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    required this.semantic,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: semantic.textSecondary,
          ),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: keyboardType == TextInputType.phone
              ? TextCapitalization.none
              : TextCapitalization.words,
          style: TextStyle(fontSize: 14.5, color: semantic.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontSize: 13.5,
              color: semantic.textSecondary.withValues(alpha: 0.6),
            ),
            prefixIcon: Icon(icon, size: 19, color: semantic.textSecondary),
            filled: true,
            fillColor: semantic.cardSubtleBg,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: semantic.cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: semantic.cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: semantic.primary, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isMuted;
  final AppSemanticColors semantic;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isMuted = false,
    required this.semantic,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: isMuted ? semantic.textSecondary : semantic.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: semantic.textSecondary,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isMuted ? FontWeight.w500 : FontWeight.w700,
                  color: isMuted ? semantic.textSecondary : semantic.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SlideFeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;
  final AppSemanticColors semantic;

  const _SlideFeatureRow({
    required this.icon,
    required this.title,
    required this.detail,
    required this.semantic,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: semantic.primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: semantic.primary),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: semantic.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: TextStyle(
                  fontSize: 12,
                  color: semantic.textSecondary,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
