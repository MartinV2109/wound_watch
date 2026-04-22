import 'package:flutter/material.dart';

import '../active_wound_controller.dart';
import '../data/photo_repository.dart';
import '../data/symptom_repository.dart';
import '../data/wound.dart';
import '../data/wound_repository.dart';

class WoundSheet {
  static Future<void> open(BuildContext context) async {
    final woundRepo = WoundRepository();
    final photoRepo = PhotoRepository();
    final symptomRepo = SymptomRepository();
    final activeController = ActiveWoundScope.maybeOf(context);
    if (activeController == null) return;

    await woundRepo.init();

    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<List<Wound>> load() => woundRepo.listAll();

            Future<void> renameWound(Wound w) async {
              final name = await _promptText(
                context,
                title: 'Rename wound',
                initialValue: w.name,
                labelText: 'Name',
              );
              if (name == null) return;
              await woundRepo.rename(id: w.id, name: name);
              setModalState(() {});
            }

            Future<void> addWound() async {
              final name = await _promptText(
                context,
                title: 'New wound',
                initialValue: '',
                labelText: 'Name',
                hintText: 'e.g. Knee incision',
              );
              if (name == null) return;
              final wound = await woundRepo.create(name: name);
              await activeController.setActiveWoundId(wound.id);
              setModalState(() {});
            }

            Future<void> deleteWound(Wound w) async {
              if (w.id == WoundRepository.defaultWoundId) return;
              final ok = await _confirm(
                context,
                title: 'Delete wound?',
                message:
                    'This will delete all photos and symptom logs for "${w.name}".\n\nThis cannot be undone.',
                confirmText: 'Delete',
              );
              if (ok != true) return;

              // If deleting the active wound, switch first to default so screens stay stable.
              if (activeController.activeWoundId == w.id) {
                await activeController.setActiveWoundId(
                  WoundRepository.defaultWoundId,
                );
              }

              await photoRepo.deleteAllForWound(w.id);
              await symptomRepo.deleteAllForWound(w.id);
              await woundRepo.delete(id: w.id);

              setModalState(() {});
            }

            return SafeArea(
              child: DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.6,
                minChildSize: 0.35,
                maxChildSize: 0.9,
                builder: (context, scrollController) {
                  return FutureBuilder<List<Wound>>(
                    future: load(),
                    builder: (context, snapshot) {
                      final wounds = snapshot.data ?? const <Wound>[];
                      final active = activeController.activeWoundId;
                      return Material(
                        child: ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Wounds',
                                  style:
                                      Theme.of(context).textTheme.titleLarge,
                                ),
                                const Spacer(),
                                IconButton(
                                  tooltip: 'Close',
                                  onPressed: () => Navigator.of(context).pop(),
                                  icon: const Icon(Icons.close),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            for (final w in wounds)
                              Card(
                                child: ListTile(
                                  leading: Radio<String>(
                                    value: w.id,
                                    groupValue: active,
                                    onChanged: (v) async {
                                      if (v == null) return;
                                      await activeController.setActiveWoundId(v);
                                      setModalState(() {});
                                    },
                                  ),
                                  title: Text(w.name),
                                  subtitle: Text(
                                    w.id == WoundRepository.defaultWoundId
                                        ? 'Default'
                                        : 'Profile',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Rename',
                                        onPressed: () => renameWound(w),
                                        icon: const Icon(Icons.edit),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete',
                                        onPressed: w.id ==
                                                WoundRepository.defaultWoundId
                                            ? null
                                            : () => deleteWound(w),
                                        icon: const Icon(Icons.delete),
                                      ),
                                    ],
                                  ),
                                  onTap: () async {
                                    await activeController
                                        .setActiveWoundId(w.id);
                                    setModalState(() {});
                                  },
                                ),
                              ),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              onPressed: addWound,
                              icon: const Icon(Icons.add),
                              label: const Text('Add new wound'),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  static Future<bool?> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmText,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(confirmText),
            ),
          ],
        );
      },
    );
  }

  static Future<String?> _promptText(
    BuildContext context, {
    required String title,
    required String initialValue,
    required String labelText,
    String? hintText,
  }) async {
    final controller = TextEditingController(text: initialValue);
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: labelText,
              hintText: hintText,
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
    return result;
  }
}

