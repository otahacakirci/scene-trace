import 'package:material_ui/material_ui.dart';

Future<String?> showCollectionNameDialog(
  BuildContext context, {
  String? initialName,
  required Iterable<String> existingNames,
}) async {
  var input = initialName ?? '';
  String? error;
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(
          initialName == null ? 'New collection' : 'Rename collection',
        ),
        content: TextFormField(
          key: const Key('collection-name'),
          initialValue: initialName,
          autofocus: true,
          maxLength: 60,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Collection name',
            errorText: error,
          ),
          onChanged: (value) {
            input = value;
            setDialogState(() => error = null);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final name = input.trim();
              if (name.isEmpty) {
                setDialogState(() => error = 'Enter a name');
                return;
              }
              if (existingNames.any(
                (other) =>
                    other.toLowerCase() == name.toLowerCase() &&
                    other.toLowerCase() != initialName?.toLowerCase(),
              )) {
                setDialogState(() => error = 'A collection has this name');
                return;
              }
              Navigator.pop(dialogContext, name);
            },
            child: Text(initialName == null ? 'Create' : 'Save'),
          ),
        ],
      ),
    ),
  );
}
