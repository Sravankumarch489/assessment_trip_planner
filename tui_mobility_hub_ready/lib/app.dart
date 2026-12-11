import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/route_planner/presentation/trip_planner_page.dart';

class TuiMobilityApp extends StatelessWidget {
  const TuiMobilityApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TUI Mobility Hub',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: const TripPlannerPage(),
  );
}
