import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'data/models.dart';
import 'data/scene_repository.dart';
import 'data/seed_data.dart';
import 'film_picker_screen.dart';

class LogSceneScreen extends StatefulWidget {
  const LogSceneScreen({
    super.key,
    required this.repository,
    this.existing,
    this.initialFilm,
  });
  final SceneStore repository;
  final SceneEntry? existing;
  final Film? initialFilm;
  @override
  State<LogSceneScreen> createState() => _LogSceneScreenState();
}

class _LogSceneScreenState extends State<LogSceneScreen> {
  final _form = GlobalKey<FormState>();
  final _hh = TextEditingController(text: '00');
  final _mm = TextEditingController(text: '00');
  final _ss = TextEditingController(text: '00');
  final _synopsis = TextEditingController();
  final _notes = TextEditingController();
  final _selected = <int>{};
  List<EmotionTag> _tags = [];
  Film? _film;
  int? _primary;
  bool _loading = true, _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final tags = await widget.repository.tags();
      final old = widget.existing;
      final film = old == null
          ? widget.initialFilm
          : await widget.repository.filmById(old.filmId);
      final oldTags = old == null
          ? <EmotionTag>[]
          : await widget.repository.tagsForScene(old.id);
      if (!mounted) return;
      if (old != null) {
        final time = old.timecode.split(':');
        _hh.text = time[0];
        _mm.text = time[1];
        _ss.text = time[2];
        _synopsis.text = old.synopsis;
        _notes.text = old.displayNotes;
        _selected.addAll(oldTags.map((tag) => tag.id));
        _primary = old.primaryTagId;
      }
      setState(() {
        _tags = tags;
        _film = film;
        _loading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _hh.dispose();
    _mm.dispose();
    _ss.dispose();
    _synopsis.dispose();
    _notes.dispose();
    super.dispose();
  }

  String get _timecode =>
      [_hh, _mm, _ss].map((c) => c.text.padLeft(2, '0')).join(':');
  int get _seconds =>
      (int.tryParse(_hh.text) ?? 0) * 3600 +
      (int.tryParse(_mm.text) ?? 0) * 60 +
      (int.tryParse(_ss.text) ?? 0);
  void _adjust(int delta) {
    final max = _film?.runtimeMinutes == null
        ? 359999
        : _film!.runtimeMinutes! * 60;
    final value = (_seconds + delta).clamp(0, max);
    setState(() {
      _hh.text = (value ~/ 3600).toString().padLeft(2, '0');
      _mm.text = ((value % 3600) ~/ 60).toString().padLeft(2, '0');
      _ss.text = (value % 60).toString().padLeft(2, '0');
    });
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  bool _valid(bool draft) {
    if (_film == null) {
      _message('Choose a film first.');
      return false;
    }
    if (!_form.currentState!.validate()) return false;
    if (_film!.runtimeMinutes != null &&
        _seconds > _film!.runtimeMinutes! * 60) {
      _message('Timecode exceeds the film runtime.');
      return false;
    }
    if (!draft && (_selected.isEmpty || _primary == null)) {
      _message('Choose an emotion and a primary emotion.');
      return false;
    }
    return true;
  }

  Future<void> _pickFilm() async {
    final film = await Navigator.push<Film>(
      context,
      MaterialPageRoute(
        builder: (_) => FilmPickerScreen(repository: widget.repository),
      ),
    );
    if (film != null && mounted) setState(() => _film = film);
  }

  Future<void> _addTag() async {
    var input = '';
    try {
      final name = await showDialog<String>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('New emotion'),
          content: TextField(
            onChanged: (value) => input = value,
            autofocus: true,
            maxLength: 40,
            decoration: const InputDecoration(labelText: 'Emotion name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, input.trim()),
              child: const Text('Add'),
            ),
          ],
        ),
      );
      if (name == null || name.isEmpty) return;
      final existing = _tags.where(
        (tag) => tag.name.toLowerCase() == name.toLowerCase(),
      );
      final id = existing.isNotEmpty
          ? existing.first.id
          : await widget.repository.addCustomTag(name);
      final tags = await widget.repository.tags();
      if (mounted) {
        setState(() {
          _tags = tags;
          _selected.add(id);
          _primary ??= id;
        });
      }
    } catch (error) {
      if (mounted) _message('Could not add emotion: $error');
    }
  }

  void _preview() {
    if (!_valid(false)) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SceneColors.surface,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Scene preview',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text(
                _film!.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text('${_film!.director} • ${_film!.year}'),
              const SizedBox(height: 8),
              Text(_timecode, style: const TextStyle(color: SceneColors.amber)),
              const SizedBox(height: 16),
              Text(_synopsis.text.trim()),
              const SizedBox(height: 12),
              Text(
                _tags
                    .where((tag) => _selected.contains(tag.id))
                    .map((tag) => tag.name)
                    .join(' • '),
              ),
              if (_notes.text.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(_notes.text.trim()),
              ],
              TextButton(
                onPressed: () => Navigator.pop(sheet),
                child: const Text('Close preview'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save(bool draft) async {
    if (_saving || !_valid(draft)) return;
    setState(() => _saving = true);
    try {
      final old = widget.existing;
      if (old == null) {
        await widget.repository.addScene(
          filmId: _film!.id,
          timecode: _timecode,
          synopsis: _synopsis.text,
          notes: _notes.text,
          tagIds: _selected,
          primaryTagId: _primary,
          isDraft: draft,
        );
      } else {
        await widget.repository.updateScene(
          old.id,
          filmId: _film!.id,
          timecode: _timecode,
          synopsis: _synopsis.text,
          notes: _notes.text,
          tagIds: _selected,
          primaryTagId: _primary,
          isDraft: draft,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) _message('Could not save scene: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Could not load form: $_error')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Log Scene' : 'Edit Scene'),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Capture before it fades',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'A film, a moment, and what it made you feel.',
                  style: TextStyle(color: SceneColors.muted),
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: _pickFilm,
                  child: Row(
                    children: [
                      if (_film != null) ...[
                        SizedBox(
                          width: 48,
                          height: 72,
                          child: Image.asset(
                            _film!.poster,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Image.asset(
                              posterPlaceholder,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.movie),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_film?.title ?? 'Choose a film'),
                            if (_film != null)
                              Text(
                                '${_film!.director} • ${_film!.year}',
                                style: const TextStyle(
                                  color: SceneColors.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const _Label('EXACT TIMECODE'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _TimeField(controller: _hh, label: 'HH', max: 99),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(':'),
                    ),
                    Expanded(
                      child: _TimeField(controller: _mm, label: 'MM', max: 59),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(':'),
                    ),
                    Expanded(
                      child: _TimeField(controller: _ss, label: 'SS', max: 59),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final delta in [-10, -1, 1, 10])
                      ActionChip(
                        label: Text('${delta > 0 ? '+' : ''}${delta}s'),
                        onPressed: () => _adjust(delta),
                      ),
                  ],
                ),
                if (_film?.runtimeMinutes != null)
                  Text(
                    'Runtime: ${_film!.runtimeMinutes} min',
                    style: const TextStyle(color: SceneColors.muted),
                  ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _synopsis,
                  maxLength: 200,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Scene synopsis',
                    hintText: 'What happens in this moment?',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'This field is required'
                      : null,
                ),
                const SizedBox(height: 8),
                const _Label('RESONANCE & MOOD'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final tag in _tags)
                      FilterChip(
                        label: Text(tag.name),
                        selected: _selected.contains(tag.id),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _selected.add(tag.id);
                            _primary ??= tag.id;
                          } else {
                            _selected.remove(tag.id);
                            if (_primary == tag.id) {
                              _primary = _selected.isEmpty
                                  ? null
                                  : _selected.first;
                            }
                          }
                        }),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 16),
                      label: const Text('Custom emotion'),
                      onPressed: _addTag,
                    ),
                  ],
                ),
                if (_selected.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _primary,
                    decoration: const InputDecoration(
                      labelText: 'Primary emotion',
                    ),
                    items: [
                      for (final tag in _tags.where(
                        (tag) => _selected.contains(tag.id),
                      ))
                        DropdownMenuItem(value: tag.id, child: Text(tag.name)),
                    ],
                    onChanged: (value) => setState(() => _primary = value),
                  ),
                ],
                const SizedBox(height: 24),
                TextFormField(
                  controller: _notes,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Cinematography & personal notes',
                    hintText:
                        'Framing, sound, lighting, or your interpretation',
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _preview,
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Preview scene'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => _save(true),
                        child: const Text('Save Draft'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving ? null : () => _save(false),
                        child: Text(_saving ? 'Saving…' : 'Save Scene'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: SceneColors.muted,
      fontSize: 12,
      fontWeight: FontWeight.bold,
      letterSpacing: 0.8,
    ),
  );
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.controller,
    required this.label,
    required this.max,
  });
  final TextEditingController controller;
  final String label;
  final int max;
  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    keyboardType: TextInputType.number,
    textAlign: TextAlign.center,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(2),
    ],
    validator: (value) {
      final number = int.tryParse(value ?? '');
      return number == null || number < 0 || number > max ? '0–$max' : null;
    },
  );
}
