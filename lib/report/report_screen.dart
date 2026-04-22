import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../data/photo_entry.dart';
import '../report/report_service.dart';

class ReportScreen extends StatefulWidget {
  final List<PhotoEntry> photosChronological;

  const ReportScreen({super.key, required this.photosChronological});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final ReportService _service = ReportService();
  bool _loading = false;
  Object? _error;
  List<PhotoEntry> _selection = const [];
  late Future<List<PhotoEntry>> _future;
  final TextEditingController _patientNameController = TextEditingController();
  final TextEditingController _patientIdController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = _init();
  }

  Future<List<PhotoEntry>> _init() async {
    final list = widget.photosChronological;
    setState(() {
      _selection = List<PhotoEntry>.from(list);
    });
    return list;
  }

  @override
  void dispose() {
    _patientNameController.dispose();
    _patientIdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  static DateTime _todayLocal() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static DateTime? _parseIsoDate(String s) {
    final parts = s.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  /// Inclusive window: today and the previous [days]-1 calendar days.
  bool _photoInLastDays(PhotoEntry e, int days) {
    final d = _parseIsoDate(e.date);
    if (d == null) return false;
    final today = _todayLocal();
    final start = today.subtract(Duration(days: days - 1));
    return !d.isBefore(start) && !d.isAfter(today);
  }

  void _applyPreset(List<PhotoEntry> all, int days) {
    setState(() {
      _selection = all.where((e) => _photoInLastDays(e, days)).toList()
        ..sort((a, b) => a.date.compareTo(b.date));
    });
  }

  void _selectAll(List<PhotoEntry> all) {
    setState(() {
      _selection = List<PhotoEntry>.from(all);
    });
  }

  void _selectNone() {
    setState(() => _selection = []);
  }

  bool _isSelected(PhotoEntry e) =>
      _selection.any((x) => x.date == e.date);

  void _toggle(PhotoEntry e, bool? v, List<PhotoEntry> all) {
    setState(() {
      final next = <PhotoEntry>[];
      for (final x in _selection) {
        if (x.date != e.date) next.add(x);
      }
      if (v == true) {
        final ref = all.firstWhere((p) => p.date == e.date);
        if (!next.any((p) => p.date == ref.date)) next.add(ref);
      }
      next.sort((a, b) => a.date.compareTo(b.date));
      _selection = next;
    });
  }

  Future<void> _sharePdf() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bytes = await _service.buildPdf(
        photosChronological: _selection,
        title: 'WoundChecker report',
        patientName: _patientNameController.text.trim().isEmpty
            ? null
            : _patientNameController.text.trim(),
        patientId: _patientIdController.text.trim().isEmpty
            ? null
            : _patientIdController.text.trim(),
        coverNotes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );
      if (!mounted) return;
      await Printing.sharePdf(bytes: bytes, filename: 'wound_report.pdf');
    } catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _printPdf() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bytes = await _service.buildPdf(
        photosChronological: _selection,
        title: 'WoundChecker report',
        patientName: _patientNameController.text.trim().isEmpty
            ? null
            : _patientNameController.text.trim(),
        patientId: _patientIdController.text.trim().isEmpty
            ? null
            : _patientIdController.text.trim(),
        coverNotes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );
      if (!mounted) return;
      await Printing.layoutPdf(onLayout: (_) async => bytes);
    } catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Export report')),
      body: FutureBuilder<List<PhotoEntry>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? const <PhotoEntry>[];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Cover (optional)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      TextField(
                        controller: _patientNameController,
                        decoration: const InputDecoration(
                          labelText: 'Patient name',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _patientIdController,
                        decoration: const InputDecoration(
                          labelText: 'Patient ID (optional)',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _notesController,
                        minLines: 2,
                        maxLines: 5,
                        decoration: const InputDecoration(
                          labelText: 'Notes for doctor (optional)',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Quick select',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Last 7 days'),
                    onPressed: items.isEmpty
                        ? null
                        : () => _applyPreset(items, 7),
                  ),
                  ActionChip(
                    label: const Text('Last 14 days'),
                    onPressed: items.isEmpty
                        ? null
                        : () => _applyPreset(items, 14),
                  ),
                  ActionChip(
                    label: const Text('Last 30 days'),
                    onPressed: items.isEmpty
                        ? null
                        : () => _applyPreset(items, 30),
                  ),
                  ActionChip(
                    label: const Text('All'),
                    onPressed: items.isEmpty
                        ? null
                        : () => _selectAll(items),
                  ),
                  ActionChip(
                    label: const Text('None'),
                    onPressed: _selectNone,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Include days (${_selection.length} selected)',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    for (final e in items)
                      CheckboxListTile(
                        value: _isSelected(e),
                        title: Text(e.date),
                        onChanged: (v) => _toggle(e, v, items),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (_error != null)
                Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'Failed to generate report: $_error',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _loading || _selection.isEmpty ? null : _sharePdf,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share),
                label: const Text('Share PDF'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _loading || _selection.isEmpty ? null : _printPdf,
                icon: const Icon(Icons.print),
                label: const Text('Print / Save as PDF'),
              ),
              const SizedBox(height: 8),
              Text(
                'Tip: you can print to a PDF file on Android if a print service is available.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}
