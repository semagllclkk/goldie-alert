import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_text_styles.dart';
import '../data/alarm_repository.dart';
import '../data/price_alarm.dart';

Future<bool?> showAlarmFormDialog(
  BuildContext context,
  AlarmRepository repository,
) {
  return showDialog<bool>(
    context: context,
    builder: (_) => _AlarmFormDialog(repository: repository),
  );
}

class _AlarmFormDialog extends StatefulWidget {
  const _AlarmFormDialog({required this.repository});

  final AlarmRepository repository;

  @override
  State<_AlarmFormDialog> createState() => _AlarmFormDialogState();
}

class _AlarmFormDialogState extends State<_AlarmFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _targetController = TextEditingController();
  AlarmPriceKind _priceKind = AlarmPriceKind.buy;
  AlarmDirection _direction = AlarmDirection.above;
  String? _saveError;
  bool _saving = false;

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  double? _parseTarget(String value) {
    final normalized = value.trim().contains(',')
        ? value.trim().replaceAll('.', '').replaceAll(',', '.')
        : value.trim();
    final parsed = double.tryParse(normalized);
    return parsed != null && parsed.isFinite && parsed > 0 ? parsed : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.repository.addAlarm(
        priceKind: _priceKind,
        direction: _direction,
        target: _parseTarget(_targetController.text)!,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AlarmStoreException catch (error) {
      if (mounted) {
        setState(() {
          _saveError = error.message;
          _saving = false;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _saveError = 'Alarm kaydedilemedi: $error';
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yeni fiyat alarmı'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 360,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<AlarmPriceKind>(
                  initialValue: _priceKind,
                  decoration: const InputDecoration(labelText: 'Fiyat türü'),
                  items: const [
                    DropdownMenuItem(
                      value: AlarmPriceKind.buy,
                      child: Text('Alış · sen satarken'),
                    ),
                    DropdownMenuItem(
                      value: AlarmPriceKind.sell,
                      child: Text('Satış · sen alırken'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _priceKind = value);
                  },
                ),
                const SizedBox(height: 16),
                Text('Alarm koşulu', style: AppTextStyles.caption),
                RadioGroup<AlarmDirection>(
                  groupValue: _direction,
                  onChanged: (value) {
                    if (value != null) setState(() => _direction = value);
                  },
                  child: const Column(
                    children: [
                      RadioListTile<AlarmDirection>(
                        value: AlarmDirection.above,
                        title: Text('Hedefin üzerine çıkınca'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                      RadioListTile<AlarmDirection>(
                        value: AlarmDirection.below,
                        title: Text('Hedefin altına düşünce'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                    ],
                  ),
                ),
                TextFormField(
                  controller: _targetController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Hedef fiyat',
                    prefixText: '₺ ',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  validator: (value) => _parseTarget(value ?? '') == null
                      ? 'Sıfırdan büyük geçerli bir fiyat gir.'
                      : null,
                ),
                if (_saveError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _saveError!,
                    style: AppTextStyles.caption.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('İptal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Alarm kur'),
        ),
      ],
    );
  }
}
