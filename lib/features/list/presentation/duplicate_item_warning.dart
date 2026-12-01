import 'package:material_ui/material_ui.dart';

/// The warning shown below a name field when the typed name is already on
/// the List: "Leche ya está en la lista", with [name] as the Item on the
/// List spells it.
class DuplicateItemWarning extends StatelessWidget {
  const DuplicateItemWarning({super.key, required this.name});

  /// The name of the Item already on the List.
  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        '$name ya está en la lista',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}
