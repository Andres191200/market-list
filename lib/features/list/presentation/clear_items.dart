import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/app_button.dart';
import '../data/items_repository.dart';
import 'items_provider.dart';

/// Clear checked, from "Limpiar comprados" in the checked section's header:
/// asks for confirmation first, then deletes every Checked Item.
Future<void> clearChecked(BuildContext context, WidgetRef ref) => _clear(
  context,
  ref,
  title: '¿Limpiar comprados?',
  message: 'Se van a eliminar de la lista todos los ítems tachados.',
  clear: (repository) => repository.clearChecked(),
);

/// Clear list, from "Limpiar lista" in the app bar's ⋮ menu: asks for
/// confirmation first, then deletes every Item, checked or not.
Future<void> clearList(BuildContext context, WidgetRef ref) => _clear(
  context,
  ref,
  title: '¿Limpiar lista?',
  message: 'Se van a eliminar todos los ítems de la lista, tachados o no.',
  clear: (repository) => repository.clearList(),
);

/// Shows a confirmation modal with [title] and [message], and runs [clear]
/// only if the user confirms it; cancelling (or dismissing the modal)
/// deletes nothing.
///
/// Confirming also removes any pending undo snackbar on the List screen, so
/// "Deshacer" can't put a deleted Item back into the just cleared List.
Future<void> _clear(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required String message,
  required void Function(ItemsRepository repository) clear,
}) async {
  // Read before the modal, since this widget may be gone once it closes.
  final repository = ref.read(itemsRepositoryProvider);
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        AppButton.secondary(
          label: 'Cancelar',
          onPressed: () => Navigator.pop(context, false),
        ),
        AppButton.primary(
          label: 'Limpiar',
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  messenger
    ..clearSnackBars()
    ..removeCurrentSnackBar();
  clear(repository);
}
