import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/auth_gateway_provider.dart';
import '../../../core/providers/error_reporter_provider.dart';
import '../../../core/providers/firestore_cache_provider.dart';
import '../../../core/providers/sync_status_provider.dart';
import '../../list/domain/sync_status.dart';

/// Signs out, from "Cerrar sesión" in the drawer.
///
/// Unless the List shown is synced, it first warns that the changes not yet
/// synced will be lost, and signs out only if the user goes ahead; with
/// "Cancelar" (or dismissing the warning) the user stays signed in and the
/// changes stay pending. When everything is synced it signs out at once.
///
/// Signing out terminates Firestore and clears its local persistence, then
/// signs out of Firebase and Google, so pending writes are discarded and no
/// cached List data is left for the next account. Should clearing fail, it is
/// reported and the user is signed out all the same.
Future<void> signOut(BuildContext context, WidgetRef ref) async {
  // Read before anything is awaited: once signed out, the drawer is gone.
  final firestoreCache = ref.read(firestoreCacheProvider);
  final authGateway = ref.read(authGatewayProvider);
  final errorReporter = ref.read(errorReporterProvider);
  final synced = ref.read(syncStatusProvider).value == SyncStatus.synced;

  if (!synced) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Tenés cambios sin sincronizar. Si cerrás sesión ahora, se van a '
          'perder.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión igual'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
  }

  try {
    await firestoreCache.terminateAndClear();
  } catch (error, stackTrace) {
    await errorReporter.recordError(error, stackTrace);
  }
  try {
    await authGateway.signOut();
  } catch (error, stackTrace) {
    await errorReporter.recordError(error, stackTrace);
  }
}
