import 'package:flutter/material.dart';

import 'data/wound_repository.dart';

class ActiveWoundController extends ChangeNotifier {
  final WoundRepository _repo;

  ActiveWoundController({WoundRepository? repo}) : _repo = repo ?? WoundRepository();

  String _activeWoundId = WoundRepository.defaultWoundId;
  bool _initialized = false;

  String get activeWoundId => _activeWoundId;

  Future<void> init() async {
    if (_initialized) return;
    await _repo.init();
    _activeWoundId = _repo.activeWoundId;
    _initialized = true;
    notifyListeners();
  }

  Future<void> setActiveWoundId(String id) async {
    await init();
    if (id == _activeWoundId) return;
    await _repo.setActiveWoundId(id);
    _activeWoundId = id;
    notifyListeners();
  }

  Future<void> ensureInitialized() => init();
}

class ActiveWoundScope extends InheritedNotifier<ActiveWoundController> {
  const ActiveWoundScope({
    super.key,
    required ActiveWoundController controller,
    required super.child,
  }) : super(notifier: controller);

  static ActiveWoundController of(BuildContext context) {
    final c =
        context.dependOnInheritedWidgetOfExactType<ActiveWoundScope>()?.notifier;
    assert(c != null, 'ActiveWoundScope not found in widget tree');
    return c!;
  }

  static ActiveWoundController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ActiveWoundScope>()
        ?.notifier;
  }
}

