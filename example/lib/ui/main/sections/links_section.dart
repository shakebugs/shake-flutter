import 'package:flutter/material.dart';
import 'package:shake_example/ui/base/link.dart';
import 'package:shake_example/ui/base/section.dart';

class LinksSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Section(
      children: [
        Link(
          'Dashboard',
          'https://app.staging5h4k3.com/',
        ),
        Link(
          'Documentation',
          'https://www.staging5h4k3.com/docs',
        ),
      ],
    );
  }
}
