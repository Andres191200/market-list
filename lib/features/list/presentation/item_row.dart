import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/item.dart';
import 'items_provider.dart';

/// One Item on the List: checkbox · name with the quantity beside it in a
/// secondary style ("Leche · 2 litros") · pencil · red trash.
///
/// Tapping the checkbox or the text checks or unchecks the Item. A Checked
/// Item's text is struck through in the theme's error color.
class ItemRow extends ConsumerWidget {
  const ItemRow({super.key, required this.item});

  final Item item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final quantity = item.quantity;
    void toggle() => ref
        .read(itemsRepositoryProvider)
        .setChecked(item.id, checked: !item.checked);
    final strikethrough = TextStyle(
      decoration: item.checked
          ? TextDecoration.lineThrough
          : TextDecoration.none,
      decorationColor: theme.colorScheme.error,
      decorationThickness: 2,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          // One semantics node for the checkbox and its text, since both
          // toggle the Item.
          Expanded(
            child: MergeSemantics(
              child: Row(
                children: [
                  Checkbox(value: item.checked, onChanged: (_) => toggle()),
                  Expanded(
                    child: InkWell(
                      onTap: toggle,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text.rich(
                          TextSpan(
                            text: item.name,
                            style: theme.textTheme.bodyLarge?.merge(
                              strikethrough,
                            ),
                            children: [
                              // bodyMedium sets its own (empty) decoration,
                              // so the quantity needs the strikethrough too.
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
            ),
          ),
          // Editing and deleting come with their own tickets; the controls
          // are already shown, enabled, so the row looks final.
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Editar',
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
            tooltip: 'Eliminar',
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}
