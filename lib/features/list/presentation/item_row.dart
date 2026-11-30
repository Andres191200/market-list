import 'package:material_ui/material_ui.dart';

import '../domain/item.dart';

/// One Item on the List: checkbox · name with the quantity beside it in a
/// secondary style ("Leche · 2 litros") · pencil · red trash.
class ItemRow extends StatelessWidget {
  const ItemRow({super.key, required this.item});

  final Item item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quantity = item.quantity;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          // Checking, editing and deleting come with their own tickets; the
          // controls are already shown, enabled, so the row looks final.
          Checkbox(value: item.checked, onChanged: (_) {}),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: item.name,
                style: theme.textTheme.bodyLarge,
                children: [
                  if (quantity != null)
                    TextSpan(
                      text: ' · $quantity',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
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
