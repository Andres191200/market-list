import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/keyboard_closed_listener.dart';
import '../domain/duplicate_items.dart';
import 'duplicate_item_warning.dart';
import 'item_fields.dart';
import 'items_provider.dart';

/// The input row at the top of the List: a name field and a smaller quantity
/// field, with the keyboard open and focus in the name.
///
/// Enter in either field adds the Item, clears both fields and puts focus
/// back in the name, so several Items can be typed in a row; a blank name
/// adds nothing. A name already on the List, checked or not, adds nothing
/// either: a warning shows below the fields and the typed text stays, so it
/// can be tweaked (e.g. into "Leche descremada"). Tapping outside the row
/// calls [onClose], unless the tap lands in a [TapRegion] of
/// [tapRegionGroupId] (e.g. the "+" that opened it); so does closing the
/// keyboard (e.g. with Back). See [ItemNameField] and [ItemQuantityField]
/// for what the fields accept.
class AddItemRow extends ConsumerStatefulWidget {
  const AddItemRow({super.key, required this.nameFocus, required this.onClose});

  /// The [TapRegion.groupId] of the row: taps in other regions of the group
  /// don't count as outside it.
  static const tapRegionGroupId = AddItemRow;

  /// The focus of the name field, owned by the caller so it can put focus
  /// back there while the row is open.
  final FocusNode nameFocus;

  /// Closes the row.
  final VoidCallback onClose;

  @override
  ConsumerState<AddItemRow> createState() => _AddItemRowState();
}

class _AddItemRowState extends ConsumerState<AddItemRow> {
  final _name = TextEditingController();
  final _quantity = TextEditingController();

  FocusNode get _nameFocus => widget.nameFocus;

  /// The name of the Item already on the List that the typed name matched,
  /// while its warning shows.
  String? _duplicateName;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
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
        .add(name: _name.text, quantity: parseQuantity(_quantity.text));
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
    final duplicateName = _duplicateName;
    return KeyboardClosedListener(
      onClosed: widget.onClose,
      child: TapRegion(
        groupId: AddItemRow.tapRegionGroupId,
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
                    child: ItemNameField(
                      controller: _name,
                      focusNode: _nameFocus,
                      hintText: 'Qué necesitás',
                      onChanged: _onNameChanged,
                      onSubmitted: _add,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ItemQuantityField(
                      controller: _quantity,
                      onSubmitted: _add,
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
    );
  }
}
