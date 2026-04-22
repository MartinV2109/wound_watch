import 'package:flutter/material.dart';

import '../camera_screen.dart';
import '../data/photo_repository.dart';
import '../data/symptom_entry.dart';
import '../data/symptom_repository.dart';
import '../home_tab_controller.dart';
import '../active_wound_controller.dart';
import '../wounds/wound_sheet.dart';

class SymptomScreen extends StatefulWidget {
  final String? dateOverride; // YYYY-MM-DD, if provided

  const SymptomScreen({super.key, this.dateOverride});

  @override
  State<SymptomScreen> createState() => _SymptomScreenState();
}

class _SymptomScreenState extends State<SymptomScreen> {
  final SymptomRepository _repo = SymptomRepository();
  final PhotoRepository _photoRepo = PhotoRepository();

  bool _loading = true;
  bool _saving = false;
  bool _hasPhoto = true;

  late String _date;
  String _woundId = 'default';
  bool _loadedOnce = false;

  double _pain = 0;
  bool _redness = false;
  bool _heat = false;
  bool _discharge = false;
  final TextEditingController _temperatureController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _date = widget.dateOverride ?? _isoDate(DateTime.now());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextWoundId = ActiveWoundScope.maybeOf(context)?.activeWoundId ?? 'default';
    final shouldReload = !_loadedOnce || nextWoundId != _woundId;
    _woundId = nextWoundId;
    if (shouldReload) {
      _loadedOnce = true;
      _load();
    }
  }

  @override
  void dispose() {
    _temperatureController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final existing = await _repo.getByDate(_date, woundId: _woundId);
    final hasPhoto = await _photoRepo.hasPhotoForDate(_date, woundId: _woundId);
    if (!mounted) return;

    if (existing != null) {
      _pain = existing.pain;
      _redness = existing.redness;
      _heat = existing.heat;
      _discharge = existing.discharge;
      _temperatureController.text =
          existing.temperatureC?.toStringAsFixed(1) ?? '';
      _notesController.text = existing.notes ?? '';
    }

    setState(() {
      _hasPhoto = hasPhoto;
      _loading = false;
    });
  }

  double? _parseTemperature() {
    final raw = _temperatureController.text.trim();
    if (raw.isEmpty) return null;
    final normalized = raw.replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  String? _redFlagMessage() {
    final temp = _parseTemperature();

    final flags = <String>[];
    if (temp != null && temp >= 38.0) {
      flags.add('Fever (≥ 38.0°C)');
    }
    if (_discharge) {
      flags.add('Discharge/pus');
    }
    if (_redness && _heat) {
      flags.add('Redness + heat');
    }
    if (_pain >= 7) {
      flags.add('High pain (≥ 7/10)');
    }

    // Basic heuristic: warn if any two indicators are present, or if fever/discharge alone.
    final severeAlone = (temp != null && temp >= 38.0) || _discharge;
    if (severeAlone || flags.length >= 2) {
      return 'Potential infection warning: ${flags.join(', ')}. '
          'If symptoms worsen or you feel unwell, contact a clinician.';
    }
    return null;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final entry = SymptomEntry(
        woundId: _woundId,
        date: _date,
        createdAtMillis: DateTime.now().millisecondsSinceEpoch,
        pain: _pain,
        redness: _redness,
        heat: _heat,
        discharge: _discharge,
        temperatureC: _parseTemperature(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );
      await _repo.upsert(entry);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Symptoms saved')),
      );

      final tabs = HomeTabScope.maybeOf(context);
      // If we arrived here via "photo -> symptoms" push flow, go back to tabs first.
      if (widget.dateOverride != null) {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
      tabs?.setIndex(2); // Timeline tab
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _isoDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final redFlag = _redFlagMessage();
    return Scaffold(
      appBar: AppBar(
        title: Text('Symptoms • $_date'),
        actions: [
          IconButton(
            tooltip: 'Select wound',
            icon: const Icon(Icons.healing),
            onPressed: () async {
              await WoundSheet.open(context);
              await _load();
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Daily check-in',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),

                if (!_hasPhoto) ...[
                  Card(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.photo_camera,
                            color: Theme.of(context)
                                .colorScheme
                                .onSecondaryContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No photo saved for this day yet. '
                              'Take a photo to keep symptoms and image in sync.',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CameraScreen(
                            dateOverride: _date,
                            returnAfterCapture: true,
                          ),
                        ),
                      );
                      await _load();
                    },
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Take photo for this day'),
                  ),
                  const SizedBox(height: 12),
                ] else ...[
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CameraScreen(
                            dateOverride: _date,
                            returnAfterCapture: true,
                          ),
                        ),
                      );
                      await _load();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Photo updated')),
                      );
                    },
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Redo photo'),
                  ),
                  const SizedBox(height: 12),
                ],

                if (redFlag != null) ...[
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Theme.of(context).colorScheme.onErrorContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              redFlag,
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pain level: ${_pain.toStringAsFixed(0)}/10'),
                        Slider(
                          value: _pain,
                          min: 0,
                          max: 10,
                          divisions: 10,
                          label: _pain.toStringAsFixed(0),
                          onChanged: (v) => setState(() => _pain = v),
                        ),
                        const Divider(),
                        SwitchListTile(
                          value: _redness,
                          onChanged: (v) => setState(() => _redness = v),
                          title: const Text('Increased redness'),
                        ),
                        SwitchListTile(
                          value: _heat,
                          onChanged: (v) => setState(() => _heat = v),
                          title: const Text('Increased heat/warmth'),
                        ),
                        SwitchListTile(
                          value: _discharge,
                          onChanged: (v) => setState(() => _discharge = v),
                          title: const Text('Discharge/pus'),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Body temperature (optional)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _temperatureController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Temperature (°C)',
                            hintText: 'e.g. 36.7',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Notes (optional)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _notesController,
                          minLines: 2,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            labelText: 'Notes',
                            hintText: 'Anything unusual today?',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: const Text('Save symptoms'),
                ),
              ],
            ),
    );
  }
}

