import 'dart:io';

import 'package:flutter/material.dart';

import '../data/photo_entry.dart';

class CompareScreen extends StatefulWidget {
  final PhotoEntry left;
  final PhotoEntry right;

  const CompareScreen({super.key, required this.left, required this.right});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  late PhotoEntry _left;
  late PhotoEntry _right;
  int _resetTick = 0;

  @override
  void initState() {
    super.initState();
    _left = widget.left;
    _right = widget.right;
  }

  void _swap() {
    setState(() {
      final tmp = _left;
      _left = _right;
      _right = tmp;
    });
  }

  void _resetZoom() {
    setState(() => _resetTick++);
  }

  Widget _imagePane(PhotoEntry entry) {
    return Expanded(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              entry.date,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          Expanded(
            child: ClipRect(
              child: InteractiveViewer(
                key: ValueKey('${entry.date}-$_resetTick'),
                child: Image.file(
                  File(entry.imagePath),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) {
                    return const Center(child: Text('Image not found'));
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare'),
        actions: [
          IconButton(
            tooltip: 'Reset zoom',
            onPressed: _resetZoom,
            icon: const Icon(Icons.zoom_out_map),
          ),
          IconButton(
            tooltip: 'Swap',
            onPressed: _swap,
            icon: const Icon(Icons.swap_horiz),
          ),
        ],
      ),
      body: Row(
        children: [
          _imagePane(_left),
          const VerticalDivider(width: 1),
          _imagePane(_right),
        ],
      ),
    );
  }
}

