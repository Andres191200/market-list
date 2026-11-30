import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'items_provider.dart';

/// The input row at the top of the List: a name field and a smaller quantity
/// field, with the keyboard open and focus in the name.
///
/// Enter in either field adds the Item, clears both fields and puts focus
/// back in the name, so several Items can be typed in a row; a blank name
/// adds nothing. Tapping outside the row calls [onClose].
class AddItemRow extends ConsumerStatefulWidget {
  const AddItemRow({super.key, required this.onClose});

  /// Closes the row.
  final VoidCallback onClose;

  @override
  ConsumerState<AddItemRow> createState() => _AddItemRowState();
}

class _AddItemRowState extends ConsumerState<AddItemRow> {
  final _name = TextEditingController();
  final _quantity = TextEditingController();
  final _nameFocus = FocusNode();

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _add() {
    final added = ref
        .read(itemsRepositoryProvider)
        .add(name: _name.text, quantity: _quantity.text);
    if (added) {
      _name.clear();
      _quantity.clear();
    }
    _nameFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return TapRegion(
      onTapOutside: (_) => widget.onClose(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: TextField(
                controller: _name,
                focusNode: _nameFocus,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(hintText: 'Qué necesitás'),
                onSubmitted: (_) => _add(),
                // Keeps the keyboard open after Enter; [_add] moves focus.
                onEditingComplete: () {},
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _quantity,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(hintText: 'Cantidad'),
                onSubmitted: (_) => _add(),
                onEditingComplete: () {},
              ),
            ),
          ],
        ),
      ),
    );
  }
}
