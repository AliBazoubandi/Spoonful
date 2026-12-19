import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/presentation/state/feature_providers.dart';
import 'package:spoonful/presentation/state/food_providers.dart';

/// Offline local barcode lookup & association dialog (F-13 local cache).
class BarcodeLookupDialog extends ConsumerStatefulWidget {
  const BarcodeLookupDialog({super.key});

  static Future<FoodWithUnits?> show(BuildContext context) {
    return showDialog<FoodWithUnits>(
      context: context,
      builder: (_) => const BarcodeLookupDialog(),
    );
  }

  @override
  ConsumerState<BarcodeLookupDialog> createState() => _BarcodeLookupDialogState();
}

class _BarcodeLookupDialogState extends ConsumerState<BarcodeLookupDialog> {
  final _barcodeController = TextEditingController();
  String? _statusMessage;
  bool _notFound = false;

  @override
  void dispose() {
    _barcodeController.dispose();
    super.dispose();
  }

  Future<void> _lookup() async {
    final code = _barcodeController.text.trim();
    if (code.isEmpty) return;

    final foodId = await ref
        .read(wellnessRepositoryProvider)
        .lookupFoodIdByBarcode(code);
    if (foodId != null) {
      final food = await ref.read(foodRepositoryProvider).getFoodById(foodId);
      if (food != null && mounted) {
        Navigator.of(context).pop(food);
        return;
      }
    }

    if (mounted) {
      setState(() {
        _notFound = true;
        _statusMessage = 'این بارکد هنوز در حافظه آفلاین ثبت نشده است. می‌توانید آن را به یکی از خوراکی‌هایتان متصل کنید.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.qr_code_2_rounded),
          SizedBox(width: AppDimensions.sm),
          Text('جستجوی بارکد (آفلاین)'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _barcodeController,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'شماره بارکد محصول',
              hintText: 'مثلاً 6260123456789',
            ),
            onSubmitted: (_) => _lookup(),
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: AppDimensions.sm),
            Text(
              _statusMessage!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _notFound ? Colors.orange.shade800 : null,
                  ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _lookup,
          child: const Text('جستجو'),
        ),
      ],
    );
  }
}
