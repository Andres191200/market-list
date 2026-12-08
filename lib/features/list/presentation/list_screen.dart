import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/sync_status_provider.dart';
import '../../../core/widgets/app_button.dart';
import '../../auth/presentation/app_drawer.dart';
import '../domain/item.dart';
import '../domain/item_ordering.dart';
import '../domain/sync_status.dart';
import 'add_item_row.dart';
import 'clear_items.dart';
import 'current_list_provider.dart';
import 'edited_item_provider.dart';
import 'item_row.dart';
import 'items_provider.dart';
import 'section_changes.dart';

/// The screen that shows the current List, titled with its name: its Items,
/// unchecked ones first and newest on top, then the Checked Items, most
/// recently checked on top; or an empty state when it has none.
///
/// Only shown once the current List has loaded (see `AuthGate`). A
/// crossed-out cloud in the app bar shows while changes haven't synced. The
/// "+" in the app bar opens the input row at the top of the List; while it is
/// open, "+" puts focus back in its name field and keeps what was typed.
/// Tapping outside it, closing the keyboard or pressing Back closes it. The ⋮
/// menu holds "Limpiar lista" (Clear list). Pressing Back while a row is in
/// edit mode, with the keyboard already closed, leaves edit mode without
/// saving; opening the input row saves the edit first (see `ItemRow`).
///
/// The screen has its own [ScaffoldMessenger], so its snackbars (e.g. the
/// one to undo a deletion) go away with it, e.g. on sign-out, instead of
/// moving to the next screen.
class ListScreen extends ConsumerStatefulWidget {
  const ListScreen({super.key});

  @override
  ConsumerState<ListScreen> createState() => _ListScreenState();
}

class _ListScreenState extends ConsumerState<ListScreen> {
  bool _adding = false;

  /// The focus of the input row's name field.
  final _addNameFocus = FocusNode();

  @override
  void dispose() {
    _addNameFocus.dispose();
    super.dispose();
  }

  void _setAdding(bool adding) {
    if (adding) ref.read(editedItemProvider.notifier).stop();
    setState(() => _adding = adding);
  }

  /// "+": opens the input row, or puts focus back in its name field when it
  /// is already open.
  void _onAddPressed() {
    if (_adding) {
      _addNameFocus.requestFocus();
    } else {
      _setAdding(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(currentListProvider).requireValue;
    final editing = ref.watch(editedItemProvider) != null;
    return PopScope(
      canPop: !_adding && !editing,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _setAdding(false);
        ref.read(editedItemProvider.notifier).stop();
      },
      child: ScaffoldMessenger(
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
              const _SyncIndicator(),
              // Part of the input row's tap region, so tapping it doesn't
              // close the row.
              TapRegion(
                groupId: AddItemRow.tapRegionGroupId,
                child: IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: 'Agregar',
                  onPressed: _onAddPressed,
                ),
              ),
              const _ListMenu(),
            ],
          ),
          drawer: const AppDrawer(),
          body: Column(
            children: [
              if (_adding)
                AddItemRow(
                  nameFocus: _addNameFocus,
                  onClose: () => _setAdding(false),
                ),
              Expanded(child: _Items(adding: _adding)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The crossed-out cloud in the app bar, shown while the List's changes
/// haven't all reached the server (or the device is offline) and gone once
/// everything is synced.
class _SyncIndicator extends ConsumerWidget {
  const _SyncIndicator();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(syncStatusProvider).value == SyncStatus.synced) {
      return const SizedBox.shrink();
    }
    return const Tooltip(
      message: 'Sin sincronizar',
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: Icon(Icons.cloud_off),
      ),
    );
  }
}

/// The app bar's ⋮ menu, with "Limpiar lista" (Clear list).
///
/// Its own widget so that it sits below the List screen's
/// [ScaffoldMessenger], whose undo snackbar a Clear list removes.
class _ListMenu extends ConsumerWidget {
  const _ListMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<void>(
      tooltip: 'Más opciones',
      // The menu's own context is gone once it closes, so the confirmation
      // is shown from this widget's.
      itemBuilder: (_) => [
        PopupMenuItem(
          onTap: () => clearList(context, ref),
          child: const Text('Limpiar lista'),
        ),
      ],
    );
  }
}

/// The current List's Items, below the input row when it is open: the
/// unchecked section, then the checked section under its header (only when
/// there are Checked Items), each built lazily.
///
/// An Item entering a section (added here, synced from another device,
/// checked or unchecked) opens a space for itself and fades in there; an
/// Item leaving one (checked or unchecked, deleted) vanishes at once and its
/// gap closes. So a checked Item doesn't slide down the List: it leaves the
/// unchecked section and enters the checked one.
class _Items extends ConsumerWidget {
  const _Items({required this.adding});

  /// Whether the input row is open above the Items.
  final bool adding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(itemsProvider);
    if (items.value case final items?) {
      final sections = orderItems(items);
      return CustomScrollView(
        slivers: [
          _ItemSection(
            key: const ValueKey('unchecked'),
            items: sections.unchecked,
          ),
          if (sections.checked.isNotEmpty)
            const SliverToBoxAdapter(child: _CheckedHeader()),
          _ItemSection(key: const ValueKey('checked'), items: sections.checked),
          // The open input row already shows how to add the first Item.
          if (items.isEmpty && !adding)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyList(),
            ),
        ],
      );
    }
    if (items.hasError) {
      return const Center(child: Text('No se pudo cargar tu lista.'));
    }
    return const Center(child: CircularProgressIndicator());
  }
}

/// How long a row's space takes to open (an Item entering a section) or to
/// close (an Item leaving one).
///
/// Opening and closing use the same duration and the same symmetric curve,
/// so when one Item leaves a section as another enters it, the rows below
/// both stay still.
const _resizeDuration = Duration(milliseconds: 220);
const _resizeCurve = Curves.easeInOut;

/// How long an entering Item takes to fade in, over the last part of its
/// space opening.
const _fadeDuration = Duration(milliseconds: 150);

/// The whole animation of an entering Item: its space opens, and it fades
/// in, finishing just after.
const _enterDuration = Duration(milliseconds: 250);

/// One section of the List as a lazily built sliver, animating the Items
/// that enter or leave it.
///
/// Each time [items] changes, the Item IDs it showed are compared with the
/// new ones (see [sectionChanges]) and the animated list is told which rows
/// to remove and insert, so several changes at once (e.g. a sync batch) and
/// changes in the middle of an animation are fine. An Item whose fields
/// change in place is just rebuilt.
class _ItemSection extends StatefulWidget {
  const _ItemSection({super.key, required this.items});

  /// The section's Items, in the order they show.
  final List<Item> items;

  @override
  State<_ItemSection> createState() => _ItemSectionState();
}

class _ItemSectionState extends State<_ItemSection> {
  final _list = GlobalKey<SliverAnimatedListState>();

  /// The Items the animated list holds, kept in step with every removal and
  /// insertion it is told about.
  late List<Item> _items = widget.items;

  @override
  void didUpdateWidget(_ItemSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changes = sectionChanges(
      [for (final item in _items) item.id],
      [for (final item in widget.items) item.id],
    );
    final list = _list.currentState!;
    for (final index in changes.removed) {
      final item = _items[index];
      list.removeItem(
        index,
        (context, animation) => _LeavingItem(item: item, animation: animation),
        duration: _resizeDuration,
      );
    }
    _items = widget.items;
    for (final index in changes.inserted) {
      list.insertItem(index, duration: _enterDuration);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SliverAnimatedList(
      key: _list,
      initialItemCount: _items.length,
      itemBuilder: (context, index, animation) {
        final item = _items[index];
        return _EnteringItem(
          key: ValueKey(item.id),
          animation: animation,
          child: ItemRow(item: item),
        );
      },
      // Keeps a row's state when Items above it come or go.
      findChildIndexCallback: (key) {
        final index = _items.indexWhere((item) => ValueKey(item.id) == key);
        return index == -1 ? null : index;
      },
    );
  }
}

/// An Item's row as it enters its section: the rows below slide down to open
/// its space and it fades in there. Once [animation] has completed, it is
/// just the row.
class _EnteringItem extends StatelessWidget {
  const _EnteringItem({
    super.key,
    required this.animation,
    required this.child,
  });

  /// Runs from 0 (not in the section yet) to 1 (in its place).
  final Animation<double> animation;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizeTransition(
      sizeFactor: animation.drive(
        CurveTween(
          curve: Interval(
            0,
            _resizeDuration.inMilliseconds / _enterDuration.inMilliseconds,
            curve: _resizeCurve,
          ),
        ),
      ),
      alignment: AlignmentDirectional.topStart,
      child: FadeTransition(
        opacity: animation.drive(
          CurveTween(
            curve: Interval(
              1 - _fadeDuration.inMilliseconds / _enterDuration.inMilliseconds,
              1,
              curve: Curves.easeOut,
            ),
          ),
        ),
        child: child,
      ),
    );
  }
}

/// The gap an Item leaves in its section: the row is gone at once (not
/// shown, not tappable, not read by screen readers) and the rows below slide
/// up to close the space it took.
class _LeavingItem extends StatelessWidget {
  const _LeavingItem({required this.item, required this.animation});

  final Item item;

  /// Runs from 1 (the gap is as tall as the row) down to 0 (closed).
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return SizeTransition(
      sizeFactor: animation.drive(CurveTween(curve: _resizeCurve)),
      alignment: AlignmentDirectional.topStart,
      // Built invisibly only to take the row's height; it can't take focus
      // either, should it be the row in edit mode.
      child: ExcludeFocus(
        child: Visibility(
          visible: false,
          maintainState: true,
          maintainAnimation: true,
          maintainSize: true,
          child: ItemRow(item: item),
        ),
      ),
    );
  }
}

/// The header of the checked section, shown only while there are Checked
/// Items: its title and "Limpiar comprados" (Clear checked).
class _CheckedHeader extends ConsumerWidget {
  const _CheckedHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16, end: 8, top: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Comprados',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          AppButton.secondary(
            label: 'Limpiar comprados',
            onPressed: () => clearChecked(context, ref),
          ),
        ],
      ),
    );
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
