import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/models/devotional.dart';
import 'package:renungan_harian_flutter/repositories/devotional_repository.dart';
import 'package:renungan_harian_flutter/screens/devotional/devotional_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/devotional_viewmodel.dart';

import 'devotional_mvvm_test.dart' show FakeDevotionalService, sampleDevotional;

// Service untuk menguji kegagalan API dan proses retry
class RetryDevotionalService extends FakeDevotionalService {
  int requestCount = 0;

  @override
  Future<List<Devotional>> getDevotionals() async {
    requestCount++;

    if (requestCount == 1) {
      throw Exception('Simulasi kegagalan API');
    }

    final today = DateTime.now();

    return [
      Devotional(
        id: sampleDevotional.id,
        title: sampleDevotional.title,
        verseReference: sampleDevotional.verseReference,
        verseText: sampleDevotional.verseText,
        content: sampleDevotional.content,
        closing: sampleDevotional.closing,
        month: today.month,
        day: today.day,
      ),
    ];
  }
}

// Membuat widget pengujian dengan Provider
Widget buildTestApp(DevotionalViewModel viewModel) {
  return MaterialApp(
    home: ChangeNotifierProvider<DevotionalViewModel>.value(
      value: viewModel,
      child: const DevotionalScreen(),
    ),
  );
}

void main() {
  group('Devotional Consumer Widget', () {
    testWidgets('Consumer menampilkan renungan setelah data berhasil dimuat', (
      tester,
    ) async {
      final viewModel = DevotionalViewModel(
        DevotionalRepository(FakeDevotionalService(data: [sampleDevotional])),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadTodayDevotional(date: DateTime(2026, 11, 26));

      await tester.pumpWidget(buildTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text(sampleDevotional.verseReference), findsOneWidget);

      expect(find.text(sampleDevotional.verseText), findsOneWidget);

      expect(find.byType(CircularProgressIndicator), findsNothing);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Consumer menampilkan pesan ketika renungan tidak tersedia', (
      tester,
    ) async {
      final viewModel = DevotionalViewModel(
        DevotionalRepository(FakeDevotionalService()),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadTodayDevotional(date: DateTime(2026, 11, 26));

      await tester.pumpWidget(buildTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text('Renungan hari ini belum tersedia.'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('Consumer menampilkan error dan berhasil melakukan retry', (
      tester,
    ) async {
      final service = RetryDevotionalService();

      final viewModel = DevotionalViewModel(DevotionalRepository(service));

      addTearDown(viewModel.dispose);

      await viewModel.loadTodayDevotional();

      await tester.pumpWidget(buildTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text('Gagal mengambil data renungan.'), findsOneWidget);

      expect(find.text('Coba Lagi'), findsOneWidget);

      await tester.ensureVisible(find.text('Coba Lagi'));

      await tester.tap(find.text('Coba Lagi'));

      await tester.pumpAndSettle();

      expect(viewModel.state, DevotionalState.success);

      expect(find.text(sampleDevotional.verseReference), findsOneWidget);

      expect(find.text('Coba Lagi'), findsNothing);

      expect(service.requestCount, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Consumer memperbarui ikon ketika tombol favorit ditekan', (
      tester,
    ) async {
      final viewModel = DevotionalViewModel(
        DevotionalRepository(FakeDevotionalService(data: [sampleDevotional])),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadTodayDevotional(date: DateTime(2026, 11, 26));

      await tester.pumpWidget(buildTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.favorite_border), findsOneWidget);

      await tester.ensureVisible(find.byIcon(Icons.favorite_border));

      await tester.tap(find.byIcon(Icons.favorite_border));

      await tester.pumpAndSettle();

      expect(viewModel.isFavorite, isTrue);

      expect(find.byIcon(Icons.favorite), findsOneWidget);

      await tester.tap(find.byIcon(Icons.favorite));

      await tester.pumpAndSettle();

      expect(viewModel.isFavorite, isFalse);

      expect(find.byIcon(Icons.favorite_border), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
