import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'items_provider.dart';

/// The ID of the Item whose row is in edit mode on the List screen, or
/// `null` when none is. Holding a single ID keeps edit mode to one row at a
/// time. Tapping another row's pencil is a tap outside the first row, which
/// saves it first (see `ItemRow`).
///
/// Edit mode ends by itself when the Item leaves the List (deleted here or
/// on another device, or cleared), so it doesn't come back in edit mode if
/// it is restored.
final editedItemProvider = NotifierProvider.autoDispose<EditedItem, String?>(
  EditedItem.new,
);

class EditedItem extends Notifier<String?> {
  @override
  String? build() {
    ref.listen(itemsProvider, (_, items) {
      final itemId = state;
      if (itemId == null) return;
      if (items.value case final items?
          when !items.any((item) => item.id == itemId)) {
        stop();
      }
    });
    return null;
  }

  /// Puts the row of the Item [itemId] in edit mode, taking any other row
  /// out of it.
  void start(String itemId) => state = itemId;

  /// Takes the row being edited, if any, out of edit mode.
  void stop() => state = null;
}
