import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

class LogSceneScreen extends StatefulWidget {
  const LogSceneScreen({super.key});

  @override
  State<LogSceneScreen> createState() => _LogSceneScreenState();
}

class _LogSceneScreenState extends State<LogSceneScreen> {
  static const _emotions = [
    'Goosebumps',
    'Melancholic',
    'Heartbreaking',
    'Shocking',
    'Nostalgic',
    'Tense',
    'Mind-blowing',
    'Bittersweet',
    'Inspiring',
  ];

  final _formKey = GlobalKey<FormState>();
  final _film = TextEditingController();
  final _hours = TextEditingController(text: '00');
  final _minutes = TextEditingController(text: '00');
  final _seconds = TextEditingController(text: '00');
  final _synopsis = TextEditingController();
  final _notes = TextEditingController();
  final _selectedEmotions = <String>{};

  @override
  void dispose() {
    _film.dispose();
    _hours.dispose();
    _minutes.dispose();
    _seconds.dispose();
    _synopsis.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _requiredText(String? value) {
    return value == null || value.trim().isEmpty
        ? 'This field is required'
        : null;
  }

  String? _validateTime(String? value, int max) {
    final number = int.tryParse(value ?? '');
    if (number == null || number < 0 || number > max) {
      return 'Enter 0–$max';
    }
    return null;
  }

  String _timecode() {
    final parts = [_hours, _minutes, _seconds];
    return parts.map((field) => field.text.padLeft(2, '0')).join(':');
  }

  void _showPreview() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedEmotions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose at least one emotion.')),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SceneColors.surface,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Scene preview',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),
              Text(
                _film.text.trim(),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                _timecode(),
                style: const TextStyle(color: SceneColors.amber),
              ),
              const SizedBox(height: 16),
              Text(_synopsis.text.trim()),
              const SizedBox(height: 12),
              Text(
                _selectedEmotions.join(' • '),
                style: const TextStyle(color: SceneColors.amber),
              ),
              if (_notes.text.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(_notes.text.trim()),
              ],
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close preview'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log Scene')),
      body: SafeArea(
        child: Form(
          key: _formKey,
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
                const SizedBox(height: 28),
                TextFormField(
                  controller: _film,
                  decoration: const InputDecoration(labelText: 'Film title'),
                  textCapitalization: TextCapitalization.words,
                  validator: _requiredText,
                ),
                const SizedBox(height: 24),
                const _SectionLabel('EXACT TIMECODE'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _TimeField(
                        controller: _hours,
                        label: 'HH',
                        max: 99,
                        validator: _validateTime,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(':'),
                    ),
                    Expanded(
                      child: _TimeField(
                        controller: _minutes,
                        label: 'MM',
                        max: 59,
                        validator: _validateTime,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(':'),
                    ),
                    Expanded(
                      child: _TimeField(
                        controller: _seconds,
                        label: 'SS',
                        max: 59,
                        validator: _validateTime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _synopsis,
                  decoration: const InputDecoration(
                    labelText: 'Scene synopsis',
                    hintText: 'What happens in this moment?',
                  ),
                  maxLength: 200,
                  maxLines: 3,
                  validator: _requiredText,
                ),
                const SizedBox(height: 8),
                const _SectionLabel('RESONANCE & MOOD'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final emotion in _emotions)
                      FilterChip(
                        label: Text(emotion),
                        selected: _selectedEmotions.contains(emotion),
                        selectedColor: SceneColors.amber,
                        checkmarkColor: const Color(0xFF472A00),
                        labelStyle: TextStyle(
                          color: _selectedEmotions.contains(emotion)
                              ? const Color(0xFF472A00)
                              : SceneColors.muted,
                        ),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _selectedEmotions.add(emotion);
                          } else {
                            _selectedEmotions.remove(emotion);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _notes,
                  decoration: const InputDecoration(
                    labelText: 'Cinematography & notes',
                    hintText:
                        'Framing, sound, lighting, or your own interpretation',
                  ),
                  maxLines: 5,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _showPreview,
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Preview scene'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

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
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final int max;
  final String? Function(String?, int) validator;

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
    validator: (value) => validator(value, max),
  );
}
