import 'package:flutter/material.dart';

class HomeTabController extends ChangeNotifier {
  int _index;

  HomeTabController({int initialIndex = 0}) : _index = initialIndex;

  int get index => _index;

  void setIndex(int index) {
    if (index == _index) return;
    _index = index;
    notifyListeners();
  }
}

class HomeTabScope extends InheritedNotifier<HomeTabController> {
  const HomeTabScope({
    super.key,
    required HomeTabController controller,
    required super.child,
  }) : super(notifier: controller);

  static HomeTabController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<HomeTabScope>()
        ?.notifier;
  }

  static HomeTabController of(BuildContext context) {
    final c = maybeOf(context);
    assert(c != null, 'HomeTabScope not found in widget tree');
    return c!;
  }
}

