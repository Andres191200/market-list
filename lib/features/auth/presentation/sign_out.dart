import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/error_reporting/error_reporter.dart';
import '../../../core/firestore/firestore_cache.dart';
import '../../../core/providers/auth_gateway_provider.dart';
import '../../../core/providers/error_reporter_provider.dart';
import '../../../core/providers/firestore_cache_provider.dart';
import '../../../core/providers/sync_status_provider.dart';
import '../../../core/widgets/app_button.dart';
import '../../list/domain/sync_status.dart';
import '../domain/auth_gateway.dart';

/// Whether a [signOut] is running, so "Cerrar sesión" shows progress and
/// ignores taps meanwhile: a second sign-out on top of the first could make
/// clearing the local Firestore cache fail, leaving the previous account's
/// Items on the device.
///
/// Kept above the drawer, so closing and reopening it doesn't lose it.
final signingOutProvider = NotifierProvider<SigningOut, bool>(SigningOut.new);

class SigningOut extends Notifier<bool> {
  @override
  bool build() => false;

  void _set(bool signingOut) => state = signingOut;
}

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
/// reported and the user is signed out all the same; so is a failure to
/// sign out of Google, once Firebase has signed out.
///
/// Does nothing while another sign-out is running (see [signingOutProvider]).
Future<void> signOut(BuildContext context, WidgetRef ref) async {
  if (ref.read(signingOutProvider)) return;
  // Read before anything is awaited: once signed out, the drawer is gone.
  final signingOut = ref.read(signingOutProvider.notifier);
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
          AppButton.secondary(
            label: 'Cancelar',
            onPressed: () => Navigator.pop(context, false),
          ),
          AppButton.primary(
            label: 'Cerrar sesión igual',
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
  }

  signingOut._set(true);
  try {
    await clearCacheAndSignOut(
      firestoreCache: firestoreCache,
      authGateway: authGateway,
      errorReporter: errorReporter,
    );
  } finally {
    signingOut._set(false);
  }
}

/// Terminates Firestore and clears its local persistence, then signs out of
/// Firebase and Google: the end of both [signOut] and Account deletion.
///
/// A failure of either step is reported and the other still runs, so the
/// user always ends up signed out.
///
/// Takes its dependencies rather than a `WidgetRef`, since the widget that
/// started it may be gone by now.
Future<void> clearCacheAndSignOut({
  required FirestoreCache firestoreCache,
  required AuthGateway authGateway,
  required ErrorReporter errorReporter,
}) async {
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
