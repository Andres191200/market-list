import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/firebase_auth_gateway.dart';
import '../../features/auth/domain/auth_gateway.dart';

/// The [AuthGateway] every sign-in, sign-out and current-user lookup goes
/// through.
///
/// Tests override it with a fake.
final authGatewayProvider = Provider<AuthGateway>(
  (ref) => FirebaseAuthGateway(),
);
