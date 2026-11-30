import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/duplicate_items.dart';
import 'items_provider.dart';

/// The input row at the top of the List: a name field and a smaller quantity
/// field, with the keyboard open and focus in the name.
///
/// Enter in either field adds the Item, clears both fields and puts focus
/// back in the name, so several Items can be typed in a row; a blank name
/// adds nothing. A name already on the List, checked or not, adds nothing
/// either: a warning shows below the fields and the typed text stays, so it
/// can be tweaked (e.g. into "Leche descremada"). Tapping outside the row
/// calls [onClose].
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

  /// The name of the Item already on the List that the typed name matched,
  /// while its warning shows.
  String? _duplicateName;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _add() {
    _nameFocus.requestFocus();
    final items = ref.read(itemsProvider).value ?? const [];
    final duplicate = findDuplicateItem(_name.text, items);
    if (duplicate != null) {
      setState(() => _duplicateName = duplicate.name);
      return;
    }
    final added = ref
        .read(itemsRepositoryProvider)
        .add(name: _name.text, quantity: _quantity.text);
    if (added) {
      _name.clear();
      _quantity.clear();
    }
  }

  /// Hides the duplicate warning once the name it was about changes.
  void _onNameChanged(String _) {
    if (_duplicateName != null) setState(() => _duplicateName = null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duplicateName = _duplicateName;
    return TapRegion(
      onTapOutside: (_) => widget.onClose(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _name,
                    focusNode: _nameFocus,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      hintText: 'Qué necesitás',
                    ),
                    onChanged: _onNameChanged,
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
            if (duplicateName != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '$duplicateName ya está en la lista',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
