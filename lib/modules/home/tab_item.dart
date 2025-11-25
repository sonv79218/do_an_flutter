import 'package:flutter/material.dart';

class TabItem {
  final String title;
  final Widget screen;
  final Icon icon;

  const TabItem({
    required this.title,
    required this.screen,
    required this.icon,
  });
}
