import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../domain/entities/family_profile.dart';
import '../../domain/family_relation_helper.dart';

/// Modal bottom sheet dialog to Add or Edit a Family Member
class AddEditMemberDialog extends StatefulWidget {
  final FamilyMember? existingMember;
  final String? initialRelationKey;
  final Function(FamilyMember member) onSave;

  const AddEditMemberDialog({
    super.key,
    this.existingMember,
    this.initialRelationKey,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    FamilyMember? existingMember,
    String? initialRelationKey,
    required Function(FamilyMember member) onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddEditMemberDialog(
        existingMember: existingMember,
        initialRelationKey: initialRelationKey,
        onSave: onSave,
      ),
    );
  }

  @override
  State<AddEditMemberDialog> createState() => _AddEditMemberDialogState();
}

class _AddEditMemberDialogState extends State<AddEditMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _ageController;
  late TextEditingController _occupationController;
  late TextEditingController _notesController;

  late String _relationKey;
  String? _gender;
  String? _bloodGroup;

  final List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  @override
  void initState() {
    super.initState();
    final m = widget.existingMember;
    _nameController = TextEditingController(text: m?.name ?? '');
    _phoneController = TextEditingController(text: m?.phone ?? '');
    _ageController = TextEditingController(text: m?.dateOfBirth ?? '');
    _occupationController = TextEditingController(text: m?.occupation ?? '');
    _notesController = TextEditingController(text: m?.notes ?? '');

    if (m != null) {
      _relationKey = FamilyRelationHelper.normalizeKey(m.relationship) ??
          m.relationship;
      _gender = m.gender ??
          FamilyRelationHelper.suggestedGender(_relationKey) ??
          'Male';
    } else {
      _relationKey = widget.initialRelationKey ?? 'wife';
      _gender = FamilyRelationHelper.suggestedGender(_relationKey) ?? 'Male';
    }
    _bloodGroup = m?.bloodGroup;
  }

  void _selectRelation(String key) {
    setState(() {
      _relationKey = key;
      final suggested = FamilyRelationHelper.suggestedGender(key);
      if (suggested != null) {
        _gender = suggested;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _ageController.dispose();
    _occupationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final l10n = context.l10n;
    final id = widget.existingMember?.id ??
        'mem_${DateTime.now().millisecondsSinceEpoch}';

    final relationLabel = FamilyRelationHelper.relationKeys.contains(_relationKey) ||
            _relationKey == 'spouse'
        ? FamilyRelationHelper.labelForKey(_relationKey, l10n)
        : _relationKey;

    final member = FamilyMember(
      id: id,
      name: _nameController.text.trim(),
      relationship: relationLabel,
      phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      dateOfBirth: _ageController.text.trim().isEmpty ? null : _ageController.text.trim(),
      gender: _gender,
      occupation: _occupationController.text.trim().isEmpty ? null : _occupationController.text.trim(),
      bloodGroup: _bloodGroup,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    widget.onSave(member);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = context.l10n;

    final bg = isDark ? theme.colorScheme.surface : Colors.white;
    final textPrimary = theme.colorScheme.onSurface;
    final textSecondary = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final borderColor = isDark ? const Color(0xFF262E3D) : const Color(0xFFE2E8F0);
    final inputBg = isDark ? const Color(0xFF131720) : const Color(0xFFF8FAFC);

    final isEdit = widget.existingMember != null;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: textSecondary.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Title row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEdit ? l10n.editFamilyMember : l10n.addFamilyMember,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      color: textSecondary,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Member Name
                Text(
                  '${l10n.memberName} *',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(color: textPrimary, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: l10n.memberNameHint,
                    hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.6)),
                    filled: true,
                    fillColor: inputBg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.terracotta, width: 1.5),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return l10n.memberNameHint;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // Relationship (quick chips + full localized dropdown)
                Text(
                  l10n.relationship,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: FamilyRelationHelper.quickRelationKeys.map((key) {
                    final selected = _relationKey == key;
                    return InkWell(
                      onTap: () => _selectRelation(key),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.terracotta.withValues(alpha: 0.14)
                              : inputBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: selected ? AppColors.terracotta : borderColor,
                            width: selected ? 1.4 : 1.0,
                          ),
                        ),
                        child: Text(
                          FamilyRelationHelper.labelForKey(key, l10n),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? AppColors.terracotta : textPrimary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final options = <String>[
                      ...FamilyRelationHelper.relationKeys,
                      if (_relationKey == 'spouse') 'spouse',
                      if (!FamilyRelationHelper.relationKeys.contains(_relationKey) &&
                          _relationKey != 'spouse' &&
                          _relationKey.trim().isNotEmpty)
                        _relationKey,
                    ];
                    final selectedVal = options.contains(_relationKey)
                        ? _relationKey
                        : options.first;
                    return DropdownButtonFormField<String>(
                      key: ValueKey('rel_$selectedVal'),
                      value: selectedVal,
                      dropdownColor: bg,
                      style: TextStyle(color: textPrimary, fontSize: 15),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: inputBg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: borderColor),
                        ),
                      ),
                      items: options.map((relKey) {
                        return DropdownMenuItem(
                          value: relKey,
                          child: Text(
                            FamilyRelationHelper.relationKeys.contains(relKey) ||
                                    relKey == 'spouse'
                                ? FamilyRelationHelper.labelForKey(relKey, l10n)
                                : relKey,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) _selectRelation(val);
                      },
                    );
                  },
                ),
                const SizedBox(height: 14),

                // Phone & Age/DOB in a row
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.primaryPhone,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            style: TextStyle(color: textPrimary, fontSize: 15),
                            decoration: InputDecoration(
                              hintText: '9876543210',
                              hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.6)),
                              filled: true,
                              fillColor: inputBg,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borderColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borderColor),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.memberAge,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _ageController,
                            style: TextStyle(color: textPrimary, fontSize: 15),
                            decoration: InputDecoration(
                              hintText: '28 / 1996',
                              hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.6)),
                              filled: true,
                              fillColor: inputBg,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borderColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borderColor),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Gender Selection & Blood Group
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.gender,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              _GenderChoiceChip(
                                label: l10n.male,
                                selected: _gender == 'Male',
                                onSelected: () => setState(() => _gender = 'Male'),
                              ),
                              const SizedBox(width: 6),
                              _GenderChoiceChip(
                                label: l10n.female,
                                selected: _gender == 'Female',
                                onSelected: () => setState(() => _gender = 'Female'),
                              ),
                              const SizedBox(width: 6),
                              _GenderChoiceChip(
                                label: l10n.other,
                                selected: _gender == 'Other',
                                onSelected: () => setState(() => _gender = 'Other'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.bloodGroup,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: _bloodGroup,
                            dropdownColor: bg,
                            style: TextStyle(color: textPrimary, fontSize: 14),
                            hint: Text('-', style: TextStyle(color: textSecondary)),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: inputBg,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borderColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borderColor),
                              ),
                            ),
                            items: _bloodGroups.map((bgGroup) {
                              return DropdownMenuItem(
                                value: bgGroup,
                                child: Text(bgGroup),
                              );
                            }).toList(),
                            onChanged: (val) => setState(() => _bloodGroup = val),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Occupation
                Text(
                  l10n.occupation,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _occupationController,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(color: textPrimary, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'e.g. Teacher, Engineer, Business',
                    hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.6)),
                    filled: true,
                    fillColor: inputBg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Notes
                Text(
                  l10n.memberNotes,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  style: TextStyle(color: textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Optional notes...',
                    hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.6)),
                    filled: true,
                    fillColor: inputBg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Save button
                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.terracotta,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    isEdit ? l10n.save : l10n.addFamilyMember,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GenderChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _GenderChoiceChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onSelected,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.terracotta.withValues(alpha: 0.14) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.terracotta : const Color(0xFFCBD5E1),
              width: selected ? 1.5 : 1.0,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.terracotta : Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
