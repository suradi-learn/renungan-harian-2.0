import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'repositories/devotional_repository.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/devotional/devotional_screen.dart';
import 'screens/devotional/devotional_list_screen.dart';
import 'services/devotional_service.dart';
import 'viewmodels/devotional_viewmodel.dart';
import 'viewmodels/devotional_list_viewmodel.dart';

void main() {
  runApp(const AppRoot());
}

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Renungan Harian 2.0',
      home: const DashboardScreen(),

      routes: {
        // US-01: Renungan Harian
        '/renungan': (context) {
          return ChangeNotifierProvider(
            create: (_) =>
                DevotionalViewModel(DevotionalRepository(DevotionalService()))
                  ..loadTodayDevotional(),
            child: const DevotionalScreen(),
          );
        },

        // US-02: Renungan Sebelumnya
        '/renungan-sebelumnya': (context) {
          return ChangeNotifierProvider(
            create: (_) => DevotionalListViewModel(
              DevotionalRepository(DevotionalService()),
            )..loadPreviousDevotionals(),
            child: const DevotionalListScreen(),
          );
        },
      },
    );
  }
}
