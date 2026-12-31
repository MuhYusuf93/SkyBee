import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasir_app/app/app_services.dart';
import 'package:kasir_app/core/domain/app_error.dart';
import 'package:kasir_app/core/domain/value_types.dart';
import 'package:kasir_app/data/database/database_coordinator.dart';
import 'package:kasir_app/features/inventory/application/inventory_service.dart';
import 'package:kasir_app/features/inventory/application/receipt_photo_validation.dart';
import 'package:kasir_app/features/inventory/domain/inventory_models.dart';
import 'package:kasir_app/features/inventory/domain/receipt_photo.dart';
import 'package:kasir_app/features/inventory/domain/stock_input.dart';
import 'package:kasir_app/features/inventory/presentation/receipt_photo_screen.dart';
import 'package:kasir_app/features/management/domain/management_role.dart';
import 'package:kasir_app/features/management/presentation/management_session_provider.dart';
import 'package:kasir_app/l10n/localization.dart';
import 'support/m54_receipt_photo_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  m54ReceiptPhotoSuite(databaseFactoryFfi);

  group('native photo route', () {
    late AppServices app;
    late Directory root;
    late DatabaseCoordinator db;
    setUpAll(() async {
      root = await Directory.systemTemp.createTemp('m54-camera-');
      db = DatabaseCoordinator(
        factory: databaseFactoryFfi,
        databasePath: '${root.path}/camera.db',
        closeAfterOperation: true,
      );
      app = AppServices(db);
      await app.management.configure('Synthetic camera store', '4817', '4817');
      await app.management.unlock('4817');
    });
    tearDownAll(() => root.delete(recursive: true));
    testWidgets(
      'photo capture keeps the lit native preview through capture and rearms on retake',
      (tester) async {
        final messenger = tester.binding.defaultBinaryMessenger;
        final observer = RouteObserver<ModalRoute<dynamic>>();
        final views = <MethodChannel>[];
        final events = <String>[];
        final jpeg = Completer<Uint8List>();
        const control = MethodChannel('kasir_app/barcode_camera');
        const codec = StandardMethodCodec();
        messenger.setMockMethodCallHandler(control, (call) async {
          expect(call.method, 'probe');
          return {'available': true, 'permission': true, 'flash': true};
        });
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
          call,
        ) async {
          if (call.method == 'create') {
            final id = (call.arguments as Map)['id'];
            final view = MethodChannel('kasir_app/barcode_camera/$id');
            views.add(view);
            messenger.setMockMethodCallHandler(view, (call) async {
              events.add(call.method);
              if (call.method == 'capturePhoto') return jpeg.future;
              if (call.method == 'armPhoto') {
                await messenger.handlePlatformMessage(
                  view.name,
                  codec.encodeMethodCall(const MethodCall('started')),
                  (_) {},
                );
              }
              return null;
            });
            return id;
          }
          if (call.method == 'dispose') events.add('dispose');
          return null;
        });
        addTearDown(() {
          messenger.setMockMethodCallHandler(control, null);
          messenger.setMockMethodCallHandler(
            SystemChannels.platform_views,
            null,
          );
          for (final view in views) {
            messenger.setMockMethodCallHandler(view, null);
          }
        });

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider.value(value: app),
              Provider<RouteObserver<ModalRoute<dynamic>>>.value(
                value: observer,
              ),
              ChangeNotifierProvider(
                create: (_) => ManagementSessionProvider(app.management),
              ),
            ],
            child: MaterialApp(
              navigatorObservers: [observer],
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const InternalPhotoCaptureScreen(product: true),
            ),
          ),
        );

        Future<void> waitFor(bool Function() condition) async {
          for (var frame = 0; frame < 100 && !condition(); frame++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)),
            );
            await tester.pump(const Duration(milliseconds: 16));
          }
          expect(condition(), isTrue);
        }

        await tester.tap(find.byType(FilledButton));
        final take = find.byType(FilledButton);
        await waitFor(
          () =>
              events.contains('armPhoto') &&
              find.byType(SwitchListTile).evaluate().isNotEmpty &&
              tester.widget<FilledButton>(take).onPressed != null,
        );
        final camera = find.byType(AndroidView);
        final openedView = tester.state(camera);
        await tester.tap(find.byType(SwitchListTile));
        await tester.pump();
        expect(events, contains('photoTorch'));
        await tester.tap(take);
        await waitFor(() => events.contains('capturePhoto'));
        await tester.pump();
        expect(tester.state(camera), same(openedView));
        expect(events, isNot(contains('pause')));
        expect(events, isNot(contains('dispose')));

        jpeg.complete(publicReceiptPhoto().jpeg);
        await waitFor(() => events.contains('pause'));
        await tester.pumpAndSettle();
        expect(find.text('Use photo'), findsOneWidget);
        expect(camera, findsNothing);
        expect(views, hasLength(1));
        await tester.tap(find.text('Retake'));
        await waitFor(
          () => events.where((method) => method == 'armPhoto').length == 2,
        );
        expect(camera, findsOneWidget);
        expect(views, hasLength(2));
        expect(find.text('Use photo'), findsNothing);
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
          isFalse,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
      timeout: const Timeout(Duration(seconds: 30)),
    );
  });
}

void m54ReceiptPhotoSuite(DatabaseFactory factory) {
  test(
    'M54 receipt photo rejects metadata, trailing data and invalid size',
    () {
      final photo = publicReceiptPhoto();
      expect((photo.width, photo.height), (80, 64));
      expect(publicReceiptPhoto(alternate: true).hash, isNot(photo.hash));
      for (final bytes in [
        Uint8List.fromList([
          ...photo.jpeg.take(2),
          0xff,
          0xe1,
          0,
          4,
          0x11,
          0x22,
          ...photo.jpeg.skip(2),
        ]),
        Uint8List.fromList([...photo.jpeg, 0xff, 0xd9]),
        Uint8List(ReceiptPhotoAsset.maxBytes + 1),
      ]) {
        expect(
          () => ReceiptPhotoAsset.fromJpeg(bytes),
          throwsA(isA<AppError>()),
        );
      }
    },
  );

  test(
    'M54 receipt photo pages honor revision, rollback, warehouse draft and owner audit',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'm54_receipt_photo_test_',
      );
      final db = DatabaseCoordinator(
        factory: factory,
        databasePath: '${root.path}/m5_regression_54.db',
      );
      final app = AppServices(db);
      final first = publicReceiptPhoto(),
          second = publicReceiptPhoto(alternate: true);
      try {
        await app.management.configure('PUBLIC PHOTO FIXTURE', '0001', '0001');
        await app.management.unlock('0001');
        final product = await app.inventory.create(
          ProductInput(
            name: 'PUBLIC RECEIVING GOODS',
            sellingPrice: Money(12000, 'IDR', 0),
          ),
        );
        var draft = await app.inventory.createReceiptDraft();
        draft = await app.inventory.addReceiptDraftProduct(
          draft.id,
          draft.revision,
          product,
        );
        draft = await app.inventory.updateReceiptDraftLine(
          draft.id,
          draft.revision,
          draft.lines.single.id,
          input: StockInput(2),
          cost: CostAmount.fromMoney(Money(1000, 'IDR', 0)),
        );
        await app.management.reauthenticate('0001', 'security');
        await app.management.setTaskPattern(
          3,
          warehousePin: '1234',
          confirmation: '1234',
        );
        await app.management.unlock('1234', role: ManagementRole.warehouse);

        await app.inventory.saveReceiptPhoto(draft.id, draft.revision, first);
        await expectLater(
          app.inventory.saveReceiptPhoto(draft.id, draft.revision, second),
          throwsA(isA<AppError>()),
        );
        var pages = await app.inventory.receiptPhotoPages(draft.id);
        final kept = pages.pages.single.id;
        var checks = 0;
        await expectLater(
          app.inventory.saveReceiptPhoto(
            draft.id,
            pages.revision,
            second,
            requireIntent: () {
              if (++checks == 2) throw const AppError('m54ScanRouteChanged');
            },
          ),
          throwsA(isA<AppError>()),
        );
        expect(
          (await app.inventory.receiptPhotoPages(draft.id)).pages,
          hasLength(1),
        );
        await app.inventory.saveReceiptPhoto(draft.id, pages.revision, second);
        pages = await app.inventory.receiptPhotoPages(draft.id);
        expect(pages.pages.map((p) => p.position), [0, 1]);
        final discarded = pages.pages.last.id;
        await app.inventory.rotateReceiptPhoto(draft.id, pages.revision, kept);
        pages = await app.inventory.receiptPhotoPages(draft.id);
        expect(pages.pages.first.rotation, 1);
        await app.inventory.saveReceiptPhoto(
          draft.id,
          pages.revision,
          second,
          replace: kept,
        );
        pages = await app.inventory.receiptPhotoPages(draft.id);
        expect(pages.pages.first.rotation, 0);
        expect(pages.pages.first.width, 96);
        await app.inventory.removeReceiptPhoto(
          draft.id,
          pages.revision,
          discarded,
        );
        pages = await app.inventory.receiptPhotoPages(draft.id);
        expect(pages.pages.single.id, kept);
        expect(
          (await app.inventory.receiptPhoto(draft.id, kept)).hash,
          second.hash,
        );

        await db.transaction((sql) async {
          await sql.update('receipt_photos', {'sha256': '0' * 64});
          await expectLater(
            ReceiptPhotoValidation.validate(sql),
            throwsA(isA<FormatException>()),
          );
          await sql.update('receipt_photos', {'sha256': second.hash});
        });
        final cancelled = await app.inventory.createReceiptDraft();
        await app.inventory.saveReceiptPhoto(
          cancelled.id,
          cancelled.revision,
          first,
        );
        final toCancel = await app.inventory.receiptDraft(cancelled.id);
        await app.inventory.cancelReceiptDraft(toCancel.id, toCancel.revision);
        expect(
          await db.read(
            (sql) => sql.query(
              'receipt_photos',
              where: 'draft_id=?',
              whereArgs: [cancelled.id.value],
            ),
          ),
          isEmpty,
        );

        await app.inventory.confirmReceiptDraft(draft.id, pages.revision);
        await expectLater(
          app.inventory.receiptPhoto(draft.id, kept),
          throwsA(isA<AppError>()),
        );
        await app.management.unlock('0001');
        expect(
          (await app.inventory.receiptPhotoPages(draft.id)).editable,
          isFalse,
        );
        expect(
          (await app.inventory.receiptPhoto(draft.id, kept)).jpeg,
          second.jpeg,
        );
        expect((await app.inventory.detail(product)).quantity, 2);
        await expectLater(
          db.transaction(
            (sql) => sql.update('receipt_photos', {'quarter_turns': 2}),
          ),
          throwsA(isA<DatabaseException>()),
        );
        await db.read(ReceiptPhotoValidation.validate);
      } finally {
        await db.close();
        await factory.deleteDatabase(db.databasePath);
        await root.delete();
      }
    },
  );
}
