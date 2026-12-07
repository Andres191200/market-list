import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/auth_gateway_provider.dart';
import '../domain/app_user.dart';

/// The signed-in user, or `null` when signed out; loading until the
/// [authGatewayProvider] reports the first auth state.
final currentUserProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authGatewayProvider).user,
);
