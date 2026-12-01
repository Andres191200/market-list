import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The ID of the Item whose row is in edit mode on the List screen, or
/// `null` when none is. Holding a single ID keeps edit mode to one row at a
/// time: editing another Item leaves the first row without saving it.
final editedItemProvider = NotifierProvider.autoDispose<EditedItem, String?>(
  EditedItem.new,
);

class EditedItem extends Notifier<String?> {
  @override
  String? build() => null;

  /// Puts the row of the Item [itemId] in edit mode, taking any other row
  /// out of it.
  void start(String itemId) => state = itemId;

  /// Takes the row being edited, if any, out of edit mode.
  void stop() => state = null;
}
