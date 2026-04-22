import 'dart:io';

import 'package:flutter/material.dart';

import '../data/photo_entry.dart';
import '../data/symptom_entry.dart';
import '../data/symptom_repository.dart';
import '../symptoms/symptom_screen.dart';
import '../active_wound_controller.dart';

class PhotoDetailScreen extends StatelessWidget {
  final PhotoEntry entry;

  const PhotoDetailScreen({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final SymptomRepository symptomRepository = SymptomRepository();
    final woundId = ActiveWoundScope.maybeOf(context)?.activeWoundId ?? 'default';
    return Scaffold(
      appBar: AppBar(
        title: Text(entry.date),
        actions: [
          IconButton(
            tooltip: 'Edit symptoms',
            icon: const Icon(Icons.checklist),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SymptomScreen(dateOverride: entry.date),
                ),
              );
              // Trigger rebuild so FutureBuilder refetches.
              (context as Element).markNeedsBuild();
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: InteractiveViewer(
              child: Image.file(
                File(entry.imagePath),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) {
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Image file not found on device.'),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<SymptomEntry?>(
            future: symptomRepository.getByDate(entry.date, woundId: woundId),
            builder: (context, snapshot) {
              final symptom = snapshot.data;
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (symptom == null) {
                return Card(
                  child: ListTile(
                    title: const Text('No symptoms logged for this day'),
                    subtitle: const Text('Tap to add a symptom check-in'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SymptomScreen(dateOverride: entry.date),
                        ),
                      );
                      (context as Element).markNeedsBuild();
                    },
                  ),
                );
              }

              final tempText = symptom.temperatureC == null
                  ? '—'
                  : '${symptom.temperatureC!.toStringAsFixed(1)} °C';

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Symptoms',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      SymptomScreen(dateOverride: entry.date),
                                ),
                              );
                              (context as Element).markNeedsBuild();
                            },
                            icon: const Icon(Icons.edit),
                            label: const Text('Edit'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Pain: ${symptom.pain.toStringAsFixed(0)}/10'),
                      Text('Redness: ${symptom.redness ? 'Yes' : 'No'}'),
                      Text('Heat: ${symptom.heat ? 'Yes' : 'No'}'),
                      Text('Discharge: ${symptom.discharge ? 'Yes' : 'No'}'),
                      Text('Temperature: $tempText'),
                      if ((symptom.notes ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('Notes: ${symptom.notes}'),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

