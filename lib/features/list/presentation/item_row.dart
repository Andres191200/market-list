import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/keyboard_closed_listener.dart';
import '../domain/duplicate_items.dart';
import '../domain/item.dart';
import 'duplicate_item_warning.dart';
import 'edited_item_provider.dart';
import 'item_fields.dart';
import 'items_provider.dart';

/// One Item on the List: checkbox · name with the quantity beside it in a
/// secondary style ("Leche · 2 litros") · pencil · red trash.
///
/// Tapping the checkbox or the text checks or unchecks the Item. A Checked
/// Item's text is struck through in the theme's error color. Tapping the
/// pencil puts the row in edit mode (see [_ItemEditor]). Tapping the trash
/// deletes the Item, with a snackbar to undo it.
class ItemRow extends ConsumerWidget {
  const ItemRow({super.key, required this.item});

  final Item item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final editing = ref.watch(
      editedItemProvider.select((itemId) => itemId == item.id),
    );
    final trash = IconButton(
      icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
      tooltip: 'Eliminar',
      onPressed: () => _delete(context, ref),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          if (editing)
            Expanded(child: _ItemEditor(item: item))
          else ...[
            Expanded(child: _ItemView(item: item)),
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Editar',
              onPressed: () =>
                  ref.read(editedItemProvider.notifier).start(item.id),
            ),
          ],
          trash,
        ],
      ),
    );
  }

  /// Deletes the Item at once and shows a snackbar "Leche eliminado" whose
  /// "Deshacer" puts it back exactly as it was. Deleting another Item
  /// replaces the snackbar. The snackbar belongs to the List screen (see
  /// `ListScreen`), so it can't outlive it.
  void _delete(BuildContext context, WidgetRef ref) {
    // Kept for "Deshacer", which can come after this row is gone.
    final repository = ref.read(itemsRepositoryProvider)..delete(item.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${item.name} eliminado'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () => repository.restore(item),
          ),
          // A snackbar with an action stays until dismissed otherwise. It
          // still does under TalkBack, so its action can be reached.
          persist: MediaQuery.accessibleNavigationOf(context),
        ),
      );
  }
}

/// The checkbox of [item]'s row, which checks or unchecks it.
class _ItemCheckbox extends ConsumerWidget {
  const _ItemCheckbox({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Checkbox(value: item.checked, onChanged: (_) => _toggle(ref, item));
  }
}

void _toggle(WidgetRef ref, Item item) => ref
    .read(itemsRepositoryProvider)
    .setChecked(item.id, checked: !item.checked);

/// [item]'s checkbox and its name with the quantity, both of which check or
/// uncheck it.
class _ItemView extends ConsumerWidget {
  const _ItemView({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final quantity = item.quantity;
    final strikethrough = TextStyle(
      decoration: item.checked
          ? TextDecoration.lineThrough
          : TextDecoration.none,
      decorationColor: theme.colorScheme.error,
      decorationThickness: 2,
    );
    // One semantics node for the checkbox and its text, since both toggle
    // the Item.
    return MergeSemantics(
      child: Row(
        children: [
          _ItemCheckbox(item: item),
          Expanded(
            child: InkWell(
              onTap: () => _toggle(ref, item),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text.rich(
                  TextSpan(
                    text: item.name,
                    style: theme.textTheme.bodyLarge?.merge(strikethrough),
                    children: [
                      // bodyMedium sets its own (empty) decoration, so the
                      // quantity needs the strikethrough too.
                      if (quantity != null)
                        TextSpan(
                          text: ' · $quantity',
                          style: theme.textTheme.bodyMedium?.merge(
                            strikethrough.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [item]'s row in edit mode: its checkbox, then its name and quantity in
/// fields, focus in the name, and a ✓ where the pencil was. See
/// [ItemNameField] and [ItemQuantityField] for what the fields accept.
///
/// Enter in either field or the ✓ saves the trimmed name and the quantity
/// and leaves edit mode; a cleared quantity removes it. So does leaving the
/// row: tapping outside it, or closing the keyboard (e.g. with Back).
/// Ticking the checkbox saves the same way first and then checks (or
/// unchecks) the Item, but only if the edit was saved.
///
/// A blank name saves nothing and leaves edit mode, so the row shows its
/// previous name and quantity again. A name another Item on the List already
/// has saves nothing either: the warning shows below the fields and the row
/// stays in edit mode, with the keyboard closed if the user was leaving the
/// row. The Item's own name doesn't count, so it can be saved unchanged; an
/// unchanged edit writes nothing.
class _ItemEditor extends ConsumerStatefulWidget {
  const _ItemEditor({required this.item});

  final Item item;

  @override
  ConsumerState<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends ConsumerState<_ItemEditor> {
  late final _name = TextEditingController(text: widget.item.name);
  late final _quantity = TextEditingController(
    text: quantityText(widget.item.quantity),
  );
  final _nameFocus = FocusNode();

  /// The name of the other Item on the List that the typed name matched,
  /// while its warning shows.
  String? _duplicateName;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  /// Saves the edit and leaves edit mode, returning whether it was saved
  /// (or had nothing to save).
  ///
  /// A duplicate name saves nothing and stays in edit mode with its warning:
  /// with focus back in the name, or, when the user is [leaving] the row,
  /// with the keyboard closed. A blank name saves nothing and leaves edit
  /// mode.
  bool _save({bool leaving = false}) {
    final items = ref.read(itemsProvider).value ?? const [];
    final duplicate = findDuplicateItem(
      _name.text,
      items,
      excluding: widget.item,
    );
    if (duplicate != null) {
      if (leaving) {
        FocusManager.instance.primaryFocus?.unfocus();
      } else {
        _nameFocus.requestFocus();
      }
      setState(() => _duplicateName = duplicate.name);
      return false;
    }
    final item = widget.item;
    final quantity = parseQuantity(_quantity.text);
    final unchanged =
        Item.validName(_name.text) == item.name && quantity == item.quantity;
    final saved =
        unchanged ||
        ref
            .read(itemsRepositoryProvider)
            .edit(item.id, name: _name.text, quantity: quantity);
    ref.read(editedItemProvider.notifier).stop();
    return saved;
  }

  /// Tapping outside the row or closing the keyboard.
  void _leave() => _save(leaving: true);

  /// The checkbox: saves the edit, then checks or unchecks the Item.
  void _saveAndToggle() {
    if (_save()) _toggle(ref, widget.item);
  }

  /// Hides the duplicate warning once the name it was about changes.
  void _onNameChanged(String _) {
    if (_duplicateName != null) setState(() => _duplicateName = null);
  }

  @override
  Widget build(BuildContext context) {
    final duplicateName = _duplicateName;
    return KeyboardClosedListener(
      onClosed: _leave,
      child: TapRegion(
        onTapOutside: (_) => _leave(),
        child: Row(
          children: [
            Checkbox(
              value: widget.item.checked,
              onChanged: (_) => _saveAndToggle(),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: ItemNameField(
                            controller: _name,
                            focusNode: _nameFocus,
                            hintText: 'Nombre',
                            onChanged: _onNameChanged,
                            onSubmitted: _save,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ItemQuantityField(
                            controller: _quantity,
                            onSubmitted: _save,
                          ),
                        ),
                      ],
                    ),
                    if (duplicateName != null)
                      DuplicateItemWarning(name: duplicateName),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: 'Guardar',
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
