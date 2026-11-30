import 'bootstrap.dart';
import 'firebase_options_dev.dart';

/// Entry point of the `dev` flavor: `flutter run --flavor dev -t lib/main_dev.dart`.
void main() => bootstrap(DefaultFirebaseOptions.currentPlatform);
