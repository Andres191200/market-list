import 'package:material_ui/material_ui.dart';

import '../../auth/presentation/app_drawer.dart';

/// The screen that shows a List.
///
/// For now only the app frame and the drawer; the List's name and Items come
/// with the Personal Group bootstrap.
class ListScreen extends StatelessWidget {
  const ListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            tooltip: 'Menú',
            onPressed: Scaffold.of(context).openDrawer,
          ),
        ),
        title: const Text('Lista del super'),
      ),
      drawer: const AppDrawer(),
    );
  }
}
