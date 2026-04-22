import 'dart:io';

import 'package:flutter/material.dart';

import '../data/photo_entry.dart';
import '../data/photo_repository.dart';
import '../report/report_screen.dart';
import '../active_wound_controller.dart';
import '../wounds/wound_sheet.dart';
import 'compare_screen.dart';
import 'photo_detail_screen.dart';

class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  final PhotoRepository _repo = PhotoRepository();

  late Future<List<PhotoEntry>> _future;
  final Set<String> _selectedDates = <String>{};
  String _woundId = 'default';

  @override
  void initState() {
    super.initState();
    _future = _repo.listAll(newestFirst: true, woundId: _woundId);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextWoundId = ActiveWoundScope.maybeOf(context)?.activeWoundId ?? 'default';
    if (nextWoundId == _woundId) return;
    _woundId = nextWoundId;
    _selectedDates.clear();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _repo.listAll(newestFirst: true, woundId: _woundId);
    });
    await _future;
  }

  void _toggleSelected(PhotoEntry entry) {
    setState(() {
      if (_selectedDates.contains(entry.date)) {
        _selectedDates.remove(entry.date);
        return;
      }
      if (_selectedDates.length >= 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select at most 2 days to compare')),
        );
        return;
      }
      _selectedDates.add(entry.date);
    });
  }

  Future<void> _openCompare(List<PhotoEntry> entries) async {
    if (_selectedDates.length != 2) return;
    final selected = entries
        .where((e) => _selectedDates.contains(e.date))
        .toList(growable: false);
    if (selected.length != 2) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CompareScreen(left: selected[0], right: selected[1]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Healing Timeline'),
        actions: [
          IconButton(
            tooltip: 'Select wound',
            icon: const Icon(Icons.healing),
            onPressed: () async {
              await WoundSheet.open(context);
            },
          ),
          IconButton(
            tooltip: 'Export report',
            onPressed: () async {
              final entries = await _repo.listAll(
                newestFirst: false,
                woundId: _woundId,
              ); // chronological
              if (!context.mounted) return;
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ReportScreen(photosChronological: entries),
                ),
              );
            },
            icon: const Icon(Icons.picture_as_pdf),
          ),
          if (_selectedDates.isNotEmpty)
            TextButton(
              onPressed: () => setState(_selectedDates.clear),
              child: const Text('Clear'),
            ),
        ],
      ),
      body: FutureBuilder<List<PhotoEntry>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data ?? const <PhotoEntry>[];
          if (entries.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                children: const [
                  SizedBox(height: 80),
                  Center(child: Text('No photos yet. Take your first one.')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: Stack(
              children: [
                ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    final selected = _selectedDates.contains(entry.date);
                    return ListTile(
                      contentPadding: const EdgeInsets.all(8),
                      tileColor: selected
                          ? Theme.of(context)
                              .colorScheme
                              .primaryContainer
                              .withOpacity(0.65)
                          : Theme.of(context).colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context)
                                  .dividerColor
                                  .withOpacity(0.3),
                        ),
                      ),
                      leading: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(entry.imagePath),
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) {
                                return Container(
                                  width: 56,
                                  height: 56,
                                  alignment: Alignment.center,
                                  color: Colors.black12,
                                  child: const Icon(Icons.broken_image),
                                );
                              },
                            ),
                          ),
                          if (selected)
                            Container(
                              margin: const EdgeInsets.all(2),
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check,
                                size: 14,
                                color:
                                    Theme.of(context).colorScheme.onPrimary,
                              ),
                            ),
                        ],
                      ),
                      title: Text(entry.date),
                      subtitle: Text(
                        _selectedDates.isEmpty
                            ? 'Tap to view • Long-press to compare'
                            : 'Tap to select (${_selectedDates.length}/2) • Tap again to unselect',
                      ),
                      trailing: selected
                          ? const Icon(Icons.compare)
                          : const Icon(Icons.chevron_right),
                      onLongPress: () => _toggleSelected(entry),
                      onTap: () {
                        if (_selectedDates.isEmpty) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PhotoDetailScreen(entry: entry),
                            ),
                          );
                          return;
                        }
                        _toggleSelected(entry);
                      },
                    );
                  },
                ),
                if (_selectedDates.isNotEmpty)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: SafeArea(
                      minimum:
                          const EdgeInsets.only(left: 12, right: 12, bottom: 12),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Selected ${_selectedDates.length}/2',
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              FilledButton.icon(
                                onPressed: _selectedDates.length == 2
                                    ? () => _openCompare(entries)
                                    : null,
                                icon: const Icon(Icons.compare_arrows),
                                label: const Text('Compare'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

