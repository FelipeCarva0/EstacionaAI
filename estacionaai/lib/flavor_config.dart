import 'package:flutter/material.dart';

enum Endpoints { items, details }
enum AppFlavor { client, business }

class FlavorConfig {
  String appTitle;
  Map<Endpoints, String> apiEndpoint;
  String imageLocation;
  ThemeData theme;
  AppFlavor flavor;

  FlavorConfig({
    required this.appTitle,
    required this.apiEndpoint,
    required this.imageLocation,
    required this.theme,
    required this.flavor,
  });
}