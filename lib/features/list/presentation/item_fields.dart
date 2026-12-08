import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/item.dart';

/// The name field of the input row and of a row in edit mode: sentence
/// capitalization, and typing stops at [Item.maxNameLength] characters, with
/// no counter shown.
///
/// Enter calls [onSubmitted] and keeps the keyboard open; the caller handles
/// focus.
class ItemNameField extends StatelessWidget {
  const ItemNameField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: true,
      maxLength: Item.maxNameLength,
      buildCounter: _noCounter,
      textCapitalization: TextCapitalization.sentences,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(hintText: hintText),
      onChanged: onChanged,
      onSubmitted: (_) => onSubmitted(),
      onEditingComplete: () {},
    );
  }
}

/// The quantity field of the input row and of a row in edit mode: the
/// numeric keyboard, and only a whole number from [Item.minQuantity] to
/// [Item.maxQuantity] can be typed (no 0, no leading 0), or nothing.
///
/// Read what it holds with [parseQuantity]. Enter calls [onSubmitted] and
/// keeps the keyboard open.
class ItemQuantityField extends StatelessWidget {
  const ItemQuantityField({
    super.key,
    required this.controller,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: const [_QuantityFormatter()],
      textInputAction: TextInputAction.done,
      decoration: const InputDecoration(hintText: 'Cantidad'),
      onSubmitted: (_) => onSubmitted(),
      onEditingComplete: () {},
    );
  }
}

/// The quantity typed in an [ItemQuantityField], or `null` when it is empty.
int? parseQuantity(String text) => int.tryParse(text);

/// What an [ItemQuantityField] shows for [quantity].
String quantityText(int? quantity) => quantity?.toString() ?? '';

Widget? _noCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) => null;

/// Keeps an edit only if the field still holds nothing or a valid quantity;
/// otherwise the field stays as it was.
class _QuantityFormatter extends TextInputFormatter {
  const _QuantityFormatter();

  static final _quantity = RegExp(r'^[1-9][0-9]?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    return text.isEmpty || _quantity.hasMatch(text) ? newValue : oldValue;
  }
}
