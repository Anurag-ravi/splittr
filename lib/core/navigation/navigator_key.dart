import 'package:flutter/material.dart';

/// App-wide navigator, for navigation from code that has no BuildContext.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
