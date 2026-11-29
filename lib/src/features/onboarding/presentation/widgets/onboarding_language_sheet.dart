import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/language_registry.dart';
import '../../../../core/localization/locale_notifier.dart';
import '../../../../core/theme/app_semantic_colors.dart';

/// Searchable bottom sheet letting onboarding users pick any of the
/// 22+ scheduled Indian languages or English without leaving onboarding.
class OnboardingLanguageSheet extends ConsumerStatefulWidget {
  const OnboardingLanguageSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const OnboardingLanguageSheet(),
    );
  }

  @override
  ConsumerState<OnboardingLanguageSheet> createState() =>
      _OnboardingLanguageSheetState();
}

class _OnboardingLanguageSheetState
    extends ConsumerState<OnboardingLanguageSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final currentLocale = ref.watch(localeProvider);
    final allLanguages = LanguageRegistry.instance.getAllLanguages();
    final q = _query.trim().toLowerCase();

    final filtered = q.isEmpty
        ? allLanguages
        : allLanguages.where((lang) {
            return lang.nameNative.toLowerCase().contains(q) ||
                lang.nameEnglish.toLowerCase().contains(q) ||
                lang.languageCode.toLowerCase().contains(q);
          }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: semantic.cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: semantic.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                child: Row(
                  children: [
                    Icon(Icons.translate_rounded,
                        size: 20, color: semantic.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.selectLanguageTitle,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: semantic.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: semantic.textSecondary),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  style: TextStyle(fontSize: 14, color: semantic.textPrimary),
                  decoration: InputDecoration(
                    hintText: l10n.searchLanguageHint,
                    hintStyle:
                        TextStyle(fontSize: 13, color: semantic.textSecondary),
                    prefixIcon: Icon(Icons.search,
                        size: 20, color: semantic.textSecondary),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear,
                                size: 18, color: semantic.textSecondary),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: semantic.cardSubtleBg,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: semantic.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: semantic.cardBorder),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: semantic.cardBorder,
                  ),
                  itemBuilder: (context, idx) {
                    final lang = filtered[idx];
                    final isSelected =
                        currentLocale.languageCode == lang.languageCode &&
                            (lang.scriptCode == null ||
                                currentLocale.scriptCode == lang.scriptCode);
                    return ListTile(
                      selected: isSelected,
                      selectedTileColor:
                          semantic.primary.withValues(alpha: 0.08),
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: isSelected
                            ? semantic.primary
                            : semantic.cardSubtleBg,
                        child: Text(
                          lang.nameNative.isNotEmpty
                              ? lang.nameNative.characters.first
                              : lang.nameEnglish[0],
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? semantic.onVibrant
                                : semantic.textPrimary,
                          ),
                        ),
                      ),
                      title: Text(
                        lang.nameNative,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected
                              ? semantic.primary
                              : semantic.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        lang.nameEnglish,
                        style: TextStyle(
                            fontSize: 12, color: semantic.textSecondary),
                      ),
                      trailing: isSelected
                          ? Icon(Icons.check_circle_rounded,
                              color: semantic.primary, size: 22)
                          : null,
                      onTap: () {
                        ref.read(localeProvider.notifier).setLanguage(lang);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
