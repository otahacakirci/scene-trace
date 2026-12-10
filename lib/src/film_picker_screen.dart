import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'data/models.dart';
import 'data/scene_repository.dart';

class FilmPickerScreen extends StatefulWidget {
  const FilmPickerScreen({super.key, required this.repository});
  final SceneStore repository;

  @override
  State<FilmPickerScreen> createState() => _FilmPickerScreenState();
}

class _FilmPickerScreenState extends State<FilmPickerScreen> {
  final _search = TextEditingController();
  List<Film> _films = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final films = await widget.repository.films();
      if (mounted) {
        setState(() {
          _films = films;
          _loading = false;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<void> _addFilm() async {
    var title = '';
    var director = '';
    var year = '';
    var runtime = '';
    var saving = false;
    String? saveError;
    final formKey = GlobalKey<FormState>();
    final created = await showDialog<Film>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add a film'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    onChanged: (value) => title = value,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    onChanged: (value) => director = value,
                    decoration: const InputDecoration(labelText: 'Director'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    onChanged: (value) => year = value,
                    decoration: const InputDecoration(labelText: 'Year'),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return n == null || n < 1888 || n > 2100
                          ? 'Enter a valid year'
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    onChanged: (value) => runtime = value,
                    decoration: const InputDecoration(
                      labelText: 'Runtime (minutes, optional)',
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) =>
                        v != null && v.isNotEmpty && (int.tryParse(v) ?? 0) < 1
                        ? 'Enter a positive runtime'
                        : null,
                  ),
                  if (saveError != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        saveError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (saving) return;
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() {
                        saving = true;
                        saveError = null;
                      });
                      try {
                        final id = await widget.repository.addFilm(
                          title: title,
                          director: director,
                          year: int.parse(year),
                          runtimeMinutes: runtime.isEmpty
                              ? null
                              : int.parse(runtime),
                        );
                        final film = await widget.repository.filmById(id);
                        if (context.mounted &&
                            ModalRoute.of(context)?.isCurrent == true) {
                          Navigator.pop(dialogContext, film);
                        }
                      } on FilmAlreadyExists {
                        if (context.mounted) {
                          setDialogState(
                            () => saveError = 'This film already exists.',
                          );
                        }
                      } catch (_) {
                        if (context.mounted) {
                          setDialogState(
                            () => saveError = 'Could not add this film.',
                          );
                        }
                      } finally {
                        if (context.mounted) {
                          setDialogState(() => saving = false);
                        }
                      }
                    },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    if (created != null && mounted) Navigator.pop(context, created);
  }

  @override
  Widget build(BuildContext context) {
    final term = _search.text.trim().toLowerCase();
    final shown = _films
        .where(
          (film) =>
              film.title.toLowerCase().contains(term) ||
              film.director.toLowerCase().contains(term),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a film')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search films or directors',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(child: Text('Could not load films: $_error'))
                  : shown.isEmpty
                  ? const Center(
                      child: Text('No matching films. Add your own below.'),
                    )
                  : ListView.builder(
                      itemCount: shown.length,
                      itemBuilder: (context, index) {
                        final film = shown[index];
                        return ListTile(
                          onTap: () => Navigator.pop(context, film),
                          leading: SizedBox(
                            width: 48,
                            height: 72,
                            child: Image.asset(
                              film.poster,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.movie),
                            ),
                          ),
                          title: Text(film.title),
                          subtitle: Text('${film.director} • ${film.year}'),
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: SceneColors.amber,
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _addFilm,
                  icon: const Icon(Icons.add),
                  label: const Text('Add a film'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
