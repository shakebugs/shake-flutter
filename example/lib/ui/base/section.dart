import 'package:flutter/material.dart';

/// A group of related widgets on the home screen.
class Section extends StatelessWidget {
  final List<Widget> children;

  Section({required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}
