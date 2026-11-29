import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:renungan_harian_flutter/repositories/tumbuh_dalam_kasih_repository.dart';
import 'package:renungan_harian_flutter/screens/tumbuh_dalam_kasih/tumbuh_dalam_kasih_screen.dart';
import 'package:renungan_harian_flutter/screens/tumbuh_dalam_kasih/tumbuh_dalam_kasih_detail_screen.dart';
import 'package:renungan_harian_flutter/viewmodels/tumbuh_dalam_kasih_viewmodel.dart';

import 'tumbuh_dalam_kasih_mvvm_test.dart';

import 'package:renungan_harian_flutter/main.dart';
import 'package:renungan_harian_flutter/screens/dashboard/dashboard_screen.dart';
import 'package:renungan_harian_flutter/widgets/feature_card.dart';

Widget createTestApp(TumbuhDalamKasihViewModel viewModel) {
  return MaterialApp(
    home: ChangeNotifierProvider.value(
      value: viewModel,
      child: const TumbuhDalamKasihScreen(),
    ),
  );
}

void main() {
  group('US-03 Tumbuh dalam Kasih Widget', () {
    // TEST 1
    testWidgets('Initial state menampilkan indikator loading', (tester) async {
      final service = FakeTumbuhDalamKasihService();

      final viewModel = TumbuhDalamKasihViewModel(
        TumbuhDalamKasihRepository(service),
      );

      addTearDown(viewModel.dispose);

      await tester.pumpWidget(createTestApp(viewModel));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(viewModel.state, TumbuhDalamKasihState.initial);
    });

    // TEST 2
    testWidgets('Loading state menampilkan indikator loading', (tester) async {
      final service = DelayedTumbuhDalamKasihService();

      final viewModel = TumbuhDalamKasihViewModel(
        TumbuhDalamKasihRepository(service),
      );

      addTearDown(viewModel.dispose);

      final future = viewModel.loadPostingan();

      await tester.pumpWidget(createTestApp(viewModel));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      expect(viewModel.state, TumbuhDalamKasihState.loading);

      service.completer.complete([]);

      await future;
      await tester.pumpAndSettle();
    });

    // TEST 3
    testWidgets('Success state menampilkan galeri postingan', (tester) async {
      final service = FakeTumbuhDalamKasihService(
        data: [samplePostingan, samplePostinganKedua],
      );

      final viewModel = TumbuhDalamKasihViewModel(
        TumbuhDalamKasihRepository(service),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      await tester.pumpWidget(createTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text('Tumbuh dalam Kasih'), findsOneWidget);

      expect(find.byType(GridView), findsOneWidget);
      expect(find.byType(Card), findsNWidgets(2));
      expect(find.byType(Image), findsNWidgets(2));

      expect(find.text(samplePostingan.referensiAyat), findsOneWidget);

      expect(find.text(samplePostinganKedua.referensiAyat), findsOneWidget);

      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    // TEST 4
    testWidgets('Empty state menampilkan pesan data kosong', (tester) async {
      final service = FakeTumbuhDalamKasihService();

      final viewModel = TumbuhDalamKasihViewModel(
        TumbuhDalamKasihRepository(service),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      await tester.pumpWidget(createTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text('Belum ada postingan.'), findsOneWidget);

      expect(find.byType(GridView), findsNothing);
    });

    // TEST 5
    testWidgets('Error state menampilkan pesan kesalahan', (tester) async {
      final service = FakeTumbuhDalamKasihService(shouldFail: true);

      final viewModel = TumbuhDalamKasihViewModel(
        TumbuhDalamKasihRepository(service),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      await tester.pumpWidget(createTestApp(viewModel));

      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat postingan.'), findsOneWidget);

      expect(find.byType(GridView), findsNothing);
    });

    // TEST 6
    testWidgets('Consumer memperbarui UI dari loading menjadi success', (
      tester,
    ) async {
      final service = DelayedTumbuhDalamKasihService();

      final viewModel = TumbuhDalamKasihViewModel(
        TumbuhDalamKasihRepository(service),
      );

      addTearDown(viewModel.dispose);

      final future = viewModel.loadPostingan();

      await tester.pumpWidget(createTestApp(viewModel));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      service.completer.complete([samplePostingan]);

      await future;
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);

      expect(find.byType(GridView), findsOneWidget);

      expect(find.text(samplePostingan.referensiAyat), findsOneWidget);
    });

    // TEST 7
    testWidgets('Pemilihan kartu galeri membuka halaman detail', (
      tester,
    ) async {
      final service = FakeTumbuhDalamKasihService(data: [samplePostingan]);

      final viewModel = TumbuhDalamKasihViewModel(
        TumbuhDalamKasihRepository(service),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      await tester.pumpWidget(createTestApp(viewModel));

      await tester.pumpAndSettle();

      await tester.tap(find.text(samplePostingan.referensiAyat));

      await tester.pumpAndSettle();

      expect(find.byType(TumbuhDalamKasihDetailScreen), findsOneWidget);

      expect(find.text('Refleksi Iman'), findsOneWidget);
    });

    // TEST 8
    testWidgets('Detail menampilkan gambar, referensi ayat, dan refleksi', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: TumbuhDalamKasihDetailScreen(post: samplePostingan),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Refleksi Iman'), findsOneWidget);

      expect(find.text(samplePostingan.referensiAyat), findsOneWidget);

      expect(find.text(samplePostingan.refleksi), findsOneWidget);

      expect(find.byType(Image), findsOneWidget);

      final image = tester.widget<Image>(find.byType(Image));

      expect(image.image, isA<AssetImage>());

      final assetImage = image.image as AssetImage;

      expect(assetImage.assetName, samplePostingan.gambarAsset);
    });

    // TEST 9
    testWidgets('Navigasi kembali dari detail menuju galeri', (tester) async {
      final service = FakeTumbuhDalamKasihService(data: [samplePostingan]);

      final viewModel = TumbuhDalamKasihViewModel(
        TumbuhDalamKasihRepository(service),
      );

      addTearDown(viewModel.dispose);

      await viewModel.loadPostingan();

      await tester.pumpWidget(createTestApp(viewModel));

      await tester.pumpAndSettle();

      await tester.tap(find.text(samplePostingan.referensiAyat));

      await tester.pumpAndSettle();

      expect(find.byType(TumbuhDalamKasihDetailScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(TumbuhDalamKasihScreen), findsOneWidget);

      expect(find.byType(TumbuhDalamKasihDetailScreen), findsNothing);

      expect(find.byType(GridView), findsOneWidget);

      expect(service.requestCount, 1);
    });
  });

  group('US-03 Dashboard Navigation', () {
    testWidgets(
      'Dashboard membuka galeri Tumbuh dalam Kasih melalui route asli',
      (tester) async {
        // 1. Menjalankan aplikasi asli.
        await tester.pumpWidget(const AppRoot());
        await tester.pumpAndSettle();

        // 2. Memastikan Dashboard berhasil ditampilkan.
        expect(find.byType(DashboardScreen), findsOneWidget);

        // 3. Mencari FeatureCard Tumbuh dalam Kasih.
        final tumbuhDalamKasihCard = find.widgetWithText(
          FeatureCard,
          'Tumbuh dalam Kasih',
        );

        expect(tumbuhDalamKasihCard, findsOneWidget);

        // 4. Memastikan kartu terlihat pada layar.
        await tester.ensureVisible(tumbuhDalamKasihCard);

        // 5. Membuka halaman melalui named route asli.
        await tester.tap(tumbuhDalamKasihCard);

        // Memproses frame awal navigasi dalam lingkungan async nyata.
        await tester.runAsync(() async {
          await tester.pump();
        });

        // Menunggu proses pemuatan data dengan batas waktu.
        for (int i = 0; i < 100; i++) {
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 100));
          });

          await tester.pump(const Duration(milliseconds: 100));

          final screen = find.byType(TumbuhDalamKasihScreen);

          if (screen.evaluate().isNotEmpty) {
            final context = tester.element(screen);

            final vm = Provider.of<TumbuhDalamKasihViewModel>(
              context,
              listen: false,
            );

            if (vm.state == TumbuhDalamKasihState.success ||
                vm.state == TumbuhDalamKasihState.empty ||
                vm.state == TumbuhDalamKasihState.error) {
              break;
            }
          }
        }

        // Memastikan proses loading telah berakhir.
        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
          reason: 'Pemuatan data belum selesai dalam batas waktu pengujian.',
        );

        // Menyelesaikan animasi navigasi.
        await tester.pumpAndSettle();

        // 6. Memastikan halaman galeri berhasil dibuka.
        final galleryScreen = find.byType(TumbuhDalamKasihScreen);

        expect(galleryScreen, findsOneWidget);

        // 7. Memeriksa named route.
        final galleryContext = tester.element(galleryScreen);

        expect(
          ModalRoute.of(galleryContext)?.settings.name,
          '/tumbuh-dalam-kasih',
        );

        // 8. Mengakses ViewModel yang dibuat oleh Provider.
        final viewModel = Provider.of<TumbuhDalamKasihViewModel>(
          galleryContext,
          listen: false,
        );

        // 9. Memastikan proses pengambilan data berhasil.
        expect(viewModel.state, TumbuhDalamKasihState.success);

        expect(viewModel.errorMessage, isNull);

        // 10. Memeriksa dataset asli.
        expect(viewModel.postingan.length, 53);

        expect(viewModel.postingan.first.id, 1);
        expect(viewModel.postingan.last.id, 53);

        expect(viewModel.postingan.first.referensiAyat, 'Titus 2:11-12');

        // 11. Memastikan galeri ditampilkan.
        expect(find.byType(GridView), findsOneWidget);

        expect(find.text('Titus 2:11-12'), findsOneWidget);

        expect(find.byType(CircularProgressIndicator), findsNothing);

        // 12. Kembali menuju Dashboard.
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 13. Memastikan Dashboard kembali ditampilkan.
        expect(find.byType(DashboardScreen), findsOneWidget);

        expect(find.byType(TumbuhDalamKasihScreen), findsNothing);

        expect(
          find.widgetWithText(FeatureCard, 'Tumbuh dalam Kasih'),
          findsOneWidget,
        );
      },
    );
  });
}
