import 'package:flutter/material.dart';

import 'active_wound_controller.dart';
import 'camera_screen.dart';
import 'home_tab_controller.dart';
import 'symptoms/symptom_screen.dart';
import 'timeline/timeline_screen.dart';

class HomeTabs extends StatefulWidget {
  const HomeTabs({super.key});

  @override
  State<HomeTabs> createState() => _HomeTabsState();
}

class _HomeTabsState extends State<HomeTabs> {
  late final HomeTabController _controller;
  late final ActiveWoundController _activeWound;

  final _screens = const [
    CameraScreen(),
    SymptomScreen(),
    TimelineScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _controller = HomeTabController();
    _activeWound = ActiveWoundController()..ensureInitialized();
  }

  @override
  void dispose() {
    _controller.dispose();
    _activeWound.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ActiveWoundScope(
      controller: _activeWound,
      child: HomeTabScope(
        controller: _controller,
        child: AnimatedBuilder(
          animation: Listenable.merge([_controller, _activeWound]),
          builder: (context, _) {
            final isLandscape =
                MediaQuery.of(context).orientation == Orientation.landscape;
            final hideBottomBarOnCamera = isLandscape && _controller.index == 0;
            return Scaffold(
              body: _screens[_controller.index],
              bottomNavigationBar: hideBottomBarOnCamera
                  ? null
                  : BottomNavigationBar(
                      currentIndex: _controller.index,
                      onTap: _controller.setIndex,
                      items: const [
                        BottomNavigationBarItem(
                          icon: Icon(Icons.camera_alt),
                          label: 'Camera',
                        ),
                        BottomNavigationBarItem(
                          icon: Icon(Icons.checklist),
                          label: 'Symptoms',
                        ),
                        BottomNavigationBarItem(
                          icon: Icon(Icons.timeline),
                          label: 'Timeline',
                        ),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }
}

