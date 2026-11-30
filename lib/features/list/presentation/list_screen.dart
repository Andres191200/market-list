import 'package:material_ui/material_ui.dart';

/// The screen that shows a List.
///
/// For now only the app frame; the List's name and Items come with the
/// Personal Group bootstrap.
class ListScreen extends StatelessWidget {
  const ListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Lista del super')));
  }
}
