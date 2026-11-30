import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'repositories/devotional_repository.dart';
import 'repositories/journal_repository.dart';
import 'repositories/tumbuh_dalam_kasih_repository.dart';

import 'screens/dashboard/dashboard_screen.dart';
import 'screens/devotional/devotional_screen.dart';
import 'screens/devotional/devotional_list_screen.dart';
import 'screens/journal/journal_editor_screen.dart';
import 'screens/tumbuh_dalam_kasih/tumbuh_dalam_kasih_screen.dart';

import 'services/devotional_service.dart';
import 'services/journal_service.dart';
import 'services/tumbuh_dalam_kasih_service.dart';

import 'viewmodels/devotional_viewmodel.dart';
import 'viewmodels/devotional_list_viewmodel.dart';
import 'viewmodels/journal_viewmodel.dart';
import 'viewmodels/tumbuh_dalam_kasih_viewmodel.dart';

void main() {
  runApp(const AppRoot());
}

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // US-04: JournalService tingkat aplikasi.
        Provider<JournalService>(create: (_) => JournalService()),

        // US-04: JournalRepository tingkat aplikasi.
        Provider<JournalRepository>(
          create: (context) =>
              JournalRepository(context.read<JournalService>()),
        ),
      ],

      child: MaterialApp(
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

          // US-03: Tumbuh dalam Kasih
          '/tumbuh-dalam-kasih': (context) {
            return ChangeNotifierProvider(
              create: (_) => TumbuhDalamKasihViewModel(
                TumbuhDalamKasihRepository(TumbuhDalamKasihService()),
              )..loadPostingan(),

              child: const TumbuhDalamKasihScreen(),
            );
          },

          // US-04: Jurnal Refleksi
          '/tulis-refleksi': (context) {
            final devotionalId =
                ModalRoute.of(context)?.settings.arguments as int?;

            return ChangeNotifierProvider<JournalViewModel>(
              create: (context) =>
                  JournalViewModel(context.read<JournalRepository>()),

              child: JournalEditorScreen(devotionalId: devotionalId),
            );
          },
        },
      ),
    );
  }
}
