import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/presentation/app_drawer.dart';
import '../domain/item_ordering.dart';
import 'add_item_row.dart';
import 'current_list_provider.dart';
import 'item_row.dart';
import 'items_provider.dart';
import 'slide_on_move.dart';

/// The screen that shows the current List, titled with its name: its Items,
/// unchecked ones first and newest on top, then the Checked Items, most
/// recently checked on top; or an empty state when it has none.
///
/// Only shown once the current List has loaded (see `AuthGate`). The "+" in
/// the app bar opens the input row at the top of the List; tapping outside
/// it or pressing Back closes it.
class ListScreen extends ConsumerStatefulWidget {
  const ListScreen({super.key});

  @override
  ConsumerState<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends ConsumerState<ListScreen> {
  bool _adding = false;

  void _setAdding(bool adding) => setState(() => _adding = adding);

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(currentListProvider).requireValue;
    return PopScope(
      canPop: !_adding,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setAdding(false);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu),
              tooltip: 'Menú',
              onPressed: Scaffold.of(context).openDrawer,
            ),
          ),
          title: Text(list.name),
          actions: [
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Agregar',
              onPressed: () => _setAdding(true),
            ),
          ],
        ),
        drawer: const AppDrawer(),
        body: Column(
          children: [
            if (_adding) AddItemRow(onClose: () => _setAdding(false)),
            Expanded(child: _Items(adding: _adding)),
          ],
        ),
      ),
    );
  }
}

/// The current List's Items, below the input row when it is open.
///
/// An Item whose place changes, e.g. because it was checked or unchecked,
/// slides to its new place instead of jumping there.
class _Items extends ConsumerWidget {
  const _Items({required this.adding});

  /// Whether the input row is open above the Items.
  final bool adding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itemsProvider);
    if (items.value case final items?) {
      if (items.isEmpty) {
        // The open input row already shows how to add the first Item.
        return adding ? const SizedBox.shrink() : const _EmptyList();
      }
      final sections = orderItems(items);
      // A Column rather than a lazy ListView: every row stays laid out, so
      // a row moving between sections can slide all the way to its place.
      //
      // Each row is painted on an opaque surface, so a sliding row covers
      // whatever it passes instead of drawing its text over it.
      // SlideOnMoveColumn paints sliding rows on top, the one travelling
      // furthest last, so an Item moving between sections stays in sight
      // whether it moves down (checked) or up (unchecked). An inserted Item
      // (added here, synced from another device or restored) doesn't slide:
      // it shows at once in its slot, but the rows after it start painted at
      // their old positions, over it, and are revealed by sliding down off
      // it. The row's own Material keeps the InkWell splash visible and
      // moving with the row.
      final surface = Theme.of(context).colorScheme.surface;
      return SingleChildScrollView(
        child: SlideOnMoveColumn(
          children: [
            for (final item in [...sections.unchecked, ...sections.checked])
              SlideOnMove(
                key: ValueKey(item.id),
                child: Material(
                  color: surface,
                  child: ItemRow(item: item),
                ),
              ),
          ],
        ),
      );
    }
    if (items.hasError) {
      return const Center(child: Text('No se pudo cargar tu lista.'));
    }
    return const Center(child: CircularProgressIndicator());
  }
}

/// What an empty List shows: a friendly pointer to the "+" button.
class _EmptyList extends StatelessWidget {
  const _EmptyList();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.shopping_basket_outlined,
              size: 72,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'Tu lista está vacía',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Tocá + para agregar lo que necesitás.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
