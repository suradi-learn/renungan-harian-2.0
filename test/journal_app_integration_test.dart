import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/main.dart';

import 'package:renungan_harian_flutter/repositories/journal_repository.dart';

import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';
import 'package:renungan_harian_flutter/screens/journal/journal_editor_screen.dart';

import 'package:renungan_harian_flutter/services/journal_service.dart';

import 'package:renungan_harian_flutter/viewmodels/journal_viewmodel.dart';

// Menjalankan AppRoot aplikasi sesungguhnya.
Future<void> openApplication(WidgetTester tester) async {
  await tester.pumpWidget(const AppRoot());

  await tester.pumpAndSettle();
}

// Mengambil BuildContext dari DashboardScreen.
BuildContext getDashboardContext(WidgetTester tester) {
  return tester.element(find.byType(DashboardScreen));
}

// Mengambil BuildContext dari JournalEditorScreen.
BuildContext getEditorContext(WidgetTester tester) {
  return tester.element(find.byType(JournalEditorScreen));
}

// Membuka named route aplikasi sesungguhnya.
Future<void> openJournalRoute(
  WidgetTester tester, {
  int? devotionalId = 708,
}) async {
  final context = getDashboardContext(tester);

  Navigator.of(context).pushNamed('/tulis-refleksi', arguments: devotionalId);

  await tester.pumpAndSettle();
}

// Menutup halaman editor.
Future<void> closeJournalRoute(WidgetTester tester) async {
  final context = getEditorContext(tester);

  Navigator.of(context).pop();

  await tester.pumpAndSettle();
}

void main() {
  group('US-04 AppRoot Integration', () {
    // TEST 1: AppRoot dan Dashboard.
    testWidgets('AppRoot berhasil menampilkan DashboardScreen', (tester) async {
      await openApplication(tester);

      expect(find.byType(AppRoot), findsOneWidget);

      expect(find.byType(DashboardScreen), findsOneWidget);

      expect(find.byType(MaterialApp), findsOneWidget);
    });

    // TEST 2: JournalService Provider.
    testWidgets('JournalService tersedia melalui Provider', (tester) async {
      await openApplication(tester);

      final context = getDashboardContext(tester);

      final service = context.read<JournalService>();

      expect(service, isA<JournalService>());
    });

    // TEST 3: JournalRepository Provider.
    testWidgets('JournalRepository tersedia melalui Provider', (tester) async {
      await openApplication(tester);

      final context = getDashboardContext(tester);

      final repository = context.read<JournalRepository>();

      expect(repository, isA<JournalRepository>());
    });

    // TEST 4: Named route.
    testWidgets('Named route berhasil membuka JournalEditorScreen', (
      tester,
    ) async {
      await openApplication(tester);

      await openJournalRoute(tester);

      expect(find.byType(JournalEditorScreen), findsOneWidget);

      expect(find.text('Jurnal Refleksi'), findsOneWidget);

      expect(find.text('Simpan Refleksi'), findsOneWidget);

      final context = getEditorContext(tester);

      expect(ModalRoute.of(context)?.settings.name, '/tulis-refleksi');
    });

    // TEST 5: Named route arguments.
    testWidgets('Named route menerima devotionalId dengan benar', (
      tester,
    ) async {
      await openApplication(tester);

      await openJournalRoute(tester, devotionalId: 999);

      final editor = tester.widget<JournalEditorScreen>(
        find.byType(JournalEditorScreen),
      );

      final context = getEditorContext(tester);

      expect(ModalRoute.of(context)?.settings.arguments, 999);

      expect(editor.devotionalId, 999);
    });

    // TEST 6: JournalViewModel Provider.
    testWidgets('JournalViewModel tersedia dengan initial state', (
      tester,
    ) async {
      await openApplication(tester);

      await openJournalRoute(tester);

      final context = getEditorContext(tester);

      final viewModel = context.read<JournalViewModel>();

      expect(viewModel, isA<JournalViewModel>());

      expect(viewModel.state, JournalState.initial);

      expect(viewModel.isBusy, isFalse);

      expect(viewModel.journals, isEmpty);

      expect(viewModel.errorMessage, isNull);
    });

    // TEST 7: Application-level Repository dan Service.
    testWidgets('Repository dan Service tetap menggunakan instance yang sama', (
      tester,
    ) async {
      await openApplication(tester);

      final dashboardContext = getDashboardContext(tester);

      final originalRepository = dashboardContext.read<JournalRepository>();

      final originalService = dashboardContext.read<JournalService>();

      await openJournalRoute(tester, devotionalId: 708);

      final firstContext = getEditorContext(tester);

      expect(firstContext.read<JournalRepository>(), same(originalRepository));

      expect(firstContext.read<JournalService>(), same(originalService));

      await closeJournalRoute(tester);

      await openJournalRoute(tester, devotionalId: 707);

      final secondContext = getEditorContext(tester);

      expect(secondContext.read<JournalRepository>(), same(originalRepository));

      expect(secondContext.read<JournalService>(), same(originalService));
    });

    // TEST 8: Route-level ViewModel.
    testWidgets('JournalViewModel memiliki instance baru pada setiap route', (
      tester,
    ) async {
      await openApplication(tester);

      await openJournalRoute(tester, devotionalId: 708);

      final firstViewModel = getEditorContext(tester).read<JournalViewModel>();

      expect(firstViewModel.state, JournalState.initial);

      await closeJournalRoute(tester);

      expect(find.byType(JournalEditorScreen), findsNothing);

      expect(find.byType(DashboardScreen), findsOneWidget);

      // ChangeNotifierProvider harus melakukan dispose
      // ketika route pertama dilepaskan.
      expect(() => firstViewModel.addListener(() {}), throwsFlutterError);

      await openJournalRoute(tester, devotionalId: 707);

      final secondViewModel = getEditorContext(tester).read<JournalViewModel>();

      expect(secondViewModel, isNot(same(firstViewModel)));

      expect(secondViewModel.state, JournalState.initial);

      expect(secondViewModel.isBusy, isFalse);

      final editor = tester.widget<JournalEditorScreen>(
        find.byType(JournalEditorScreen),
      );

      expect(editor.devotionalId, 707);
    });
  });
}
