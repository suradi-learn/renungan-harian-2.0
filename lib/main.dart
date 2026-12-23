import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'services/favorite_service.dart';
import 'repositories/favorite_repository.dart';
import 'viewmodels/favorite_viewmodel.dart';

import 'models/bible_reading_plan.dart';
import 'models/journal_entry.dart';

import 'repositories/bible_reading_plan_repository.dart';
import 'repositories/bible_reading_progress_repository.dart';
import 'repositories/bible_repository.dart';
import 'repositories/devotional_repository.dart';
import 'repositories/journal_repository.dart';
import 'repositories/tumbuh_dalam_kasih_repository.dart';

import 'screens/bible_reading_plan/daily_reading_screen.dart';
import 'screens/bible_reading_plan/reading_plan_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/devotional/devotional_screen.dart';
import 'screens/devotional/favorite_devotionals_screen.dart';
import 'screens/devotional/devotional_list_screen.dart';
import 'screens/journal/journal_detail_screen.dart';
import 'screens/journal/journal_editor_screen.dart';
import 'screens/journal/journal_list_screen.dart';
import 'screens/tumbuh_dalam_kasih/tumbuh_dalam_kasih_screen.dart';

import 'services/bible_reading_plan_service.dart';
import 'services/bible_reading_progress_service.dart';

import 'services/devotional_service.dart';
import 'services/journal_service.dart';
import 'services/tumbuh_dalam_kasih_service.dart';

import 'viewmodels/bible_reading_plan_viewmodel.dart';
import 'viewmodels/daily_reading_viewmodel.dart';
import 'viewmodels/devotional_viewmodel.dart';
import 'viewmodels/devotional_list_viewmodel.dart';
import 'viewmodels/journal_viewmodel.dart';
import 'viewmodels/tumbuh_dalam_kasih_viewmodel.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Mengatur tampilan status bar Android.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  runApp(const AppRoot());
}

class AppRoot extends StatelessWidget {
  final JournalService? journalService;
  final BibleReadingPlanService? bibleReadingPlanService;

  final BibleRepository? bibleRepository;
  final BibleReadingProgressService? bibleReadingProgressService;
  final FavoriteService? favoriteService;

  const AppRoot({
    super.key,
    this.journalService,
    this.bibleReadingPlanService,
    this.bibleRepository,
    this.bibleReadingProgressService,
    this.favoriteService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (favoriteService != null)
          Provider<FavoriteService>.value(value: favoriteService!)
        else
          Provider<FavoriteService>(
            create: (_) => FavoriteService(),
            dispose: (_, service) async {
              await service.closeDatabase();
            },
          ),
        Provider<FavoriteRepository>(
          create: (context) =>
              FavoriteRepository(context.read<FavoriteService>()),
        ),
        ChangeNotifierProvider<FavoriteViewModel>(
          create: (context) =>
              FavoriteViewModel(context.read<FavoriteRepository>())
                ..loadFavorites(),
        ),
        // US-08: Penyimpanan status penyelesaian bacaan.
        if (bibleReadingProgressService != null)
          Provider<BibleReadingProgressService>.value(
            value: bibleReadingProgressService!,
          )
        else
          Provider<BibleReadingProgressService>(
            create: (_) => BibleReadingProgressService(),
            dispose: (_, service) async {
              await service.closeDatabase();
            },
          ),

        Provider<BibleReadingProgressRepository>(
          create: (context) => BibleReadingProgressRepository(
            context.read<BibleReadingProgressService>(),
          ),
        ),
        // JournalService tingkat aplikasi.
        // Mendukung dependency injection untuk automated testing.
        if (journalService != null)
          Provider<JournalService>.value(value: journalService!)
        else
          Provider<JournalService>(create: (_) => JournalService()),

        // US-04: JournalRepository tingkat aplikasi.
        Provider<JournalRepository>(
          create: (context) =>
              JournalRepository(context.read<JournalService>()),
        ),

        // US-06: BibleReadingPlanService tingkat aplikasi.
        // Mendukung dependency injection untuk automated testing.
        if (bibleReadingPlanService != null)
          Provider<BibleReadingPlanService>.value(
            value: bibleReadingPlanService!,
          )
        else
          Provider<BibleReadingPlanService>(
            create: (_) => BibleReadingPlanService(),
          ),

        // US-07: BibleRepository tingkat aplikasi.
        if (bibleRepository != null)
          Provider<BibleRepository>.value(value: bibleRepository!)
        else
          Provider<BibleRepository>(create: (_) => BibleRepository()),

        // US-06: BibleReadingPlanRepository tingkat aplikasi.
        Provider<BibleReadingPlanRepository>(
          create: (context) => BibleReadingPlanRepository(
            context.read<BibleReadingPlanService>(),
          ),
        ),
      ],

      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Renungan Harian 2.0',
        home: const DashboardScreen(),

        routes: {
          '/renungan-favorit': (_) => const FavoriteDevotionalsScreen(),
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

          // US-05: Daftar Jurnal Refleksi
          '/jurnal': (context) {
            return ChangeNotifierProvider<JournalViewModel>(
              create: (context) =>
                  JournalViewModel(context.read<JournalRepository>())
                    ..loadJournals(),

              child: const JournalListScreen(),
            );
          },

          // US-05: Detail Jurnal Refleksi
          '/detail-jurnal': (context) {
            final journalId = ModalRoute.of(context)!.settings.arguments as int;

            return ChangeNotifierProvider<JournalViewModel>(
              create: (context) =>
                  JournalViewModel(context.read<JournalRepository>())
                    ..loadJournalById(journalId),

              child: JournalDetailScreen(journalId: journalId),
            );
          },

          // US-05: Edit Jurnal Refleksi
          '/edit-jurnal': (context) {
            final journal =
                ModalRoute.of(context)!.settings.arguments as JournalEntry;

            return ChangeNotifierProvider<JournalViewModel>(
              create: (context) =>
                  JournalViewModel(context.read<JournalRepository>()),

              child: JournalEditorScreen(journal: journal),
            );
          },

          // US-07: Detail Bacaan Harian
          '/detail-bacaan-harian': (context) {
            final arguments = ModalRoute.of(context)?.settings.arguments;

            if (arguments is! BibleReadingPlan) {
              return Scaffold(
                appBar: AppBar(title: const Text('Detail Bacaan Harian')),
                body: const Center(
                  child: Text('Data bacaan harian tidak valid.'),
                ),
              );
            }

            return ChangeNotifierProvider<DailyReadingViewModel>(
              create: (context) =>
                  DailyReadingViewModel(
                      context.read<BibleRepository>(),
                      plan: arguments,
                      progressRepository: context
                          .read<BibleReadingProgressRepository>(),
                    )
                    ..loadBooks()
                    ..loadProgress(),

              child: const DailyReadingScreen(),
            );
          },

          // US-06: Baca Alkitab 365 Hari
          '/baca-alkitab-365-hari': (context) {
            return ChangeNotifierProvider<BibleReadingPlanViewModel>(
              create: (context) =>
                  BibleReadingPlanViewModel(
                      context.read<BibleReadingPlanRepository>(),
                      progressRepository: context
                          .read<BibleReadingProgressRepository>(),
                    )
                    ..loadPlans()
                    ..loadProgress(),

              child: const ReadingPlanScreen(),
            );
          },
        },
      ),
    );
  }
}
