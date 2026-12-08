import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/firebase/no_connection.dart';
import '../../../core/providers/auth_gateway_provider.dart';
import '../../../core/providers/error_reporter_provider.dart';
import '../../../core/providers/firestore_cache_provider.dart';
import '../../../core/widgets/app_button.dart';
import '../../list/data/account_data_deleter.dart';
import '../domain/auth_gateway.dart';
import 'current_user_provider.dart';
import 'sign_out.dart';

/// Shown when the user re-authenticates with another Google account.
const wrongAccountMessage =
    'Elegí la misma cuenta de Google con la que entraste.';

/// Shown when Account deletion fails for any other reason.
const deleteAccountFailedMessage =
    'No se pudo eliminar la cuenta. Revisá tu conexión e intentá de nuevo.';

/// Whether a [deleteAccount] is running, so "Eliminar cuenta" shows progress
/// and ignores taps meanwhile, and a second tap can't start a second
/// deletion.
///
/// Kept above the drawer, so closing and reopening it doesn't lose it.
final deletingAccountProvider = NotifierProvider<DeletingAccount, bool>(
  DeletingAccount.new,
);

class DeletingAccount extends Notifier<bool> {
  @override
  bool build() => false;

  bool get _running => state;

  void _set(bool deleting) => state = deleting;
}

/// Account deletion, from "Eliminar cuenta" in the drawer.
///
/// After the user confirms, in this order:
///
/// 1. Re-authenticates with Google, before touching any data, so a cancelled
///    or failed re-authentication leaves everything as it was.
/// 2. Deletes the Personal Group with its Lists and Items, waiting for the
///    server (see [AccountDataDeleter]).
/// 3. Deletes the sign-in account, which signs the user out of Firebase and
///    takes the app back to the launch screen.
/// 4. Clears the local Firestore cache and signs out of Google, as "Cerrar
///    sesión" does (see [clearCacheAndSignOut]).
///
/// Cancelling the confirmation or the account picker does nothing. Picking
/// another Google account, or any failure, deletes nothing more and shows a
/// snackbar; failures other than having no connection are also reported.
/// Every step tolerates data already gone, so trying again after a partial
/// deletion finishes it.
///
/// Does nothing while another deletion is running (see
/// [deletingAccountProvider]).
Future<void> deleteAccount(BuildContext context, WidgetRef ref) async {
  if (ref.read(deletingAccountProvider)) return;
  final uid = ref.read(currentUserProvider).value?.uid;
  if (uid == null) return;
  // Read before anything is awaited: once the account is deleted, the
  // drawer is gone.
  final deleting = ref.read(deletingAccountProvider.notifier);
  final authGateway = ref.read(authGatewayProvider);
  final dataDeleter = ref.read(accountDataDeleterProvider);
  final firestoreCache = ref.read(firestoreCacheProvider);
  final errorReporter = ref.read(errorReporterProvider);
  final messenger = ScaffoldMessenger.of(context);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('¿Eliminar tu cuenta?'),
      content: const Text(
        'Se van a borrar tu lista y todos sus productos. No se puede deshacer.',
      ),
      actions: [
        AppButton.secondary(
          label: 'Cancelar',
          onPressed: () => Navigator.pop(context, false),
        ),
        AppButton.primary(
          label: 'Eliminar cuenta',
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  if (confirmed != true || deleting._running) return;

  void showMessage(String message) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  deleting._set(true);
  try {
    try {
      await authGateway.reauthenticateWithGoogle();
      await dataDeleter.deletePersonalGroup(uid);
      await authGateway.deleteUser();
    } on ReauthenticationCancelledException {
      return;
    } on ReauthenticationWrongAccountException {
      showMessage(wrongAccountMessage);
      return;
    } catch (error, stackTrace) {
      if (!_isNoConnection(error)) {
        await errorReporter.recordError(error, stackTrace);
      }
      showMessage(deleteAccountFailedMessage);
      return;
    }
    await clearCacheAndSignOut(
      firestoreCache: firestoreCache,
      authGateway: authGateway,
      errorReporter: errorReporter,
    );
  } finally {
    deleting._set(false);
  }
}

/// Whether [error], or the error an auth failure wraps, only means there was
/// no connection.
bool _isNoConnection(Object error) => switch (error) {
  ReauthenticationFailedException(:final cause) ||
  DeleteUserFailedException(:final cause) => isNoConnectionError(cause),
  _ => isNoConnectionError(error),
};
