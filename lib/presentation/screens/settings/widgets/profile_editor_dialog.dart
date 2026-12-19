import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';

/// Modal dialog for editing personal profile information.
class ProfileEditorDialog extends ConsumerStatefulWidget {
  final UserSettingsEntity settings;

  const ProfileEditorDialog({
    super.key,
    required this.settings,
  });

  static Future<bool?> show(BuildContext context, UserSettingsEntity settings) {
    return showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: ProfileEditorDialog(settings: settings),
      ),
    );
  }

  @override
  ConsumerState<ProfileEditorDialog> createState() => _ProfileEditorDialogState();
}

class _ProfileEditorDialogState extends ConsumerState<ProfileEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _heightController;
  late final TextEditingController _goalWeightController;
  String? _selectedSex;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.settings.userName ?? '');
    _ageController = TextEditingController(
      text: widget.settings.userAge != null
          ? PersianDigits.toPersian(widget.settings.userAge)
          : '',
    );
    _heightController = TextEditingController(
      text: widget.settings.userHeightCm != null
          ? PersianDigits.formatQuantity(widget.settings.userHeightCm!)
          : '',
    );
    _goalWeightController = TextEditingController(
      text: widget.settings.goalWeightKg != null
          ? PersianDigits.formatQuantity(widget.settings.goalWeightKg!)
          : '',
    );
    _selectedSex = widget.settings.userSex;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _goalWeightController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final age = PersianDigits.parseInt(_ageController.text);
    final height = PersianDigits.parsePersianDouble(_heightController.text);
    final goalWeight = PersianDigits.parsePersianDouble(_goalWeightController.text);

    setState(() => _isLoading = true);
    try {
      await ref.read(settingsRepositoryProvider).updateProfile(
            userName: _nameController.text.trim().isEmpty ? null : _nameController.text.trim(),
            userAge: age,
            userSex: _selectedSex,
            userHeightCm: height,
            goalWeightKg: goalWeight,
          );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.person_outline_rounded, color: AppColors.secondary),
          SizedBox(width: AppDimensions.sm),
          Text(AppStrings.userProfile, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: AppStrings.name,
                hintText: 'نام شما',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _ageController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: AppStrings.age,
                hintText: 'مثال: ۲۸',
                prefixIcon: Icon(Icons.cake_outlined),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedSex,
              decoration: const InputDecoration(
                labelText: AppStrings.sex,
                prefixIcon: Icon(Icons.wc_rounded),
              ),
              items: const [
                DropdownMenuItem(value: 'male', child: Text(AppStrings.male)),
                DropdownMenuItem(value: 'female', child: Text(AppStrings.female)),
                DropdownMenuItem(value: 'other', child: Text('سایر')),
              ],
              onChanged: (val) => setState(() => _selectedSex = val),
            ),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _heightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: AppStrings.height,
                hintText: 'مثال: ۱۷۵',
                prefixIcon: Icon(Icons.height_rounded),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _goalWeightController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: '${AppStrings.goalWeight} (${AppStrings.weightKgUnit})',
                hintText: 'مثال: ۷۰',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text(AppStrings.save),
        ),
      ],
    );
  }
}
