import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localizations.dart';

/// Shared helper for family member relationship options, localization,
/// backward-compatible normalization (including Wife / Husband / Spouse),
/// smart gender suggestions, and badge colors.
class FamilyRelationHelper {
  FamilyRelationHelper._();

  static const List<String> relationKeys = [
    'self',
    'wife',
    'husband',
    'son',
    'daughter',
    'father',
    'mother',
    'brother',
    'sister',
    'daughter_in_law',
    'son_in_law',
    'grandfather',
    'grandmother',
    'grandson',
    'granddaughter',
    'other',
  ];

  /// Top quick-pick keys for fast member entry (e.g. Onboarding & Quick Add)
  static const List<String> quickRelationKeys = [
    'wife',
    'husband',
    'son',
    'daughter',
    'father',
    'mother',
  ];

  /// Maps any stored relationship label (English, Hindi, Urdu, or legacy)
  /// to a canonical key, or returns null for custom freeform values.
  static String? normalizeKey(String raw) {
    final cleaned = raw.trim().toLowerCase();
    if (cleaned.isEmpty) return null;

    if (cleaned == 'self' ||
        cleaned == 'self / mukhiya' ||
        cleaned.contains('mukhiya') ||
        cleaned.contains('स्वयं') ||
        cleaned.contains('मुखिया') ||
        cleaned.contains('خود') ||
        cleaned.contains('سربراہ')) {
      return 'self';
    }
    if (cleaned == 'wife' ||
        cleaned == 'पत्नी' ||
        cleaned.contains('wife') ||
        cleaned.contains('patni') ||
        cleaned == 'بیوی') {
      return 'wife';
    }
    if (cleaned == 'husband' ||
        cleaned == 'पति' ||
        cleaned.contains('husband') ||
        cleaned.contains('pati') ||
        cleaned == 'شوہر') {
      return 'husband';
    }
    if (cleaned == 'spouse' ||
        cleaned == 'जीवनसाथी' ||
        cleaned.contains('شریک')) {
      return 'spouse';
    }
    if (cleaned == 'daughter_in_law' ||
        cleaned == 'daughter-in-law' ||
        cleaned.contains('bahu') ||
        cleaned.contains('बहू') ||
        cleaned.contains('पुत्रवधू') ||
        cleaned == 'بہو') {
      return 'daughter_in_law';
    }
    if (cleaned == 'son_in_law' ||
        cleaned == 'son-in-law' ||
        cleaned.contains('damad') ||
        cleaned.contains('दामाद') ||
        cleaned == 'داماد') {
      return 'son_in_law';
    }
    if (cleaned == 'grandfather' || cleaned == 'दादा' || cleaned == 'دادا') {
      return 'grandfather';
    }
    if (cleaned == 'grandmother' || cleaned == 'दादी' || cleaned == 'دادی') {
      return 'grandmother';
    }
    if (cleaned == 'grandson' || cleaned == 'पोता' || cleaned == 'پوتا') {
      return 'grandson';
    }
    if (cleaned == 'granddaughter' || cleaned == 'पोती' || cleaned == 'پوتی') {
      return 'granddaughter';
    }
    if (cleaned == 'son' ||
        cleaned.startsWith('पुत्र') ||
        cleaned == 'बेटा' ||
        cleaned == 'بیٹا') {
      return 'son';
    }
    if (cleaned == 'daughter' ||
        cleaned.startsWith('पुत्री') ||
        cleaned == 'बेटी' ||
        cleaned == 'بیٹی') {
      return 'daughter';
    }
    if (cleaned == 'father' || cleaned == 'पिता' || cleaned == 'والد') {
      return 'father';
    }
    if (cleaned == 'mother' ||
        cleaned == 'माता' ||
        cleaned == 'माँ' ||
        cleaned == 'والدہ') {
      return 'mother';
    }
    if (cleaned == 'brother' || cleaned == 'भाई' || cleaned == 'بھائی') {
      return 'brother';
    }
    if (cleaned == 'sister' || cleaned == 'बहन' || cleaned == 'بہن') {
      return 'sister';
    }
    if (cleaned == 'other' || cleaned == 'अन्य' || cleaned == 'دیگر') {
      return 'other';
    }
    return null;
  }

  /// Localized label for a canonical relationship key.
  static String labelForKey(String key, AppLocalizations l10n) {
    switch (key) {
      case 'self':
        return l10n.famRelSelf;
      case 'wife':
        return l10n.famRelWife;
      case 'husband':
        return l10n.famRelHusband;
      case 'spouse':
        return l10n.famRelSpouse;
      case 'son':
        return l10n.famRelSon;
      case 'daughter':
        return l10n.famRelDaughter;
      case 'father':
        return l10n.famRelFather;
      case 'mother':
        return l10n.famRelMother;
      case 'brother':
        return l10n.famRelBrother;
      case 'sister':
        return l10n.famRelSister;
      case 'daughter_in_law':
        return l10n.famRelDaughterInLaw;
      case 'son_in_law':
        return l10n.famRelSonInLaw;
      case 'grandfather':
        return l10n.famRelGrandfather;
      case 'grandmother':
        return l10n.famRelGrandmother;
      case 'grandson':
        return l10n.famRelGrandson;
      case 'granddaughter':
        return l10n.famRelGranddaughter;
      case 'other':
        return l10n.famRelOther;
      default:
        return key;
    }
  }

  /// Returns a localized display string for any stored relationship value.
  static String displayLabel(String storedValue, AppLocalizations l10n) {
    final key = normalizeKey(storedValue);
    if (key != null) {
      return labelForKey(key, l10n);
    }
    return storedValue;
  }

  /// Suggests default gender for a canonical relationship key.
  static String? suggestedGender(String key) {
    switch (key) {
      case 'wife':
      case 'daughter':
      case 'mother':
      case 'sister':
      case 'daughter_in_law':
      case 'grandmother':
      case 'granddaughter':
        return 'Female';
      case 'husband':
      case 'son':
      case 'father':
      case 'brother':
      case 'son_in_law':
      case 'grandfather':
      case 'grandson':
        return 'Male';
      default:
        return null;
    }
  }

  /// Accent color for member avatars and relationship chips.
  static Color badgeColor(String storedValue) {
    final key = normalizeKey(storedValue);
    switch (key) {
      case 'self':
        return AppColors.terracotta;
      case 'wife':
      case 'husband':
      case 'spouse':
        return const Color(0xFF8B5CF6);
      case 'son':
      case 'daughter':
      case 'grandson':
      case 'granddaughter':
        return AppColors.milaGreen;
      case 'father':
      case 'mother':
      case 'grandfather':
      case 'grandmother':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF0284C7);
    }
  }

  /// Localized gender string for UI chips.
  static String displayGender(String rawGender, AppLocalizations l10n) {
    switch (rawGender.trim().toLowerCase()) {
      case 'male':
        return l10n.male;
      case 'female':
        return l10n.female;
      case 'other':
        return l10n.other;
      default:
        return rawGender;
    }
  }
}
