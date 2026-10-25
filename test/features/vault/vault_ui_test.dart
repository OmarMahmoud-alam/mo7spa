import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mo7spa/features/vault/platform/vault_guard.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';
import 'package:mo7spa/features/stash/data/models/stored_item_model.dart';
import 'package:mo7spa/features/stash/data/repositories/stored_item_repository.dart';
import 'package:mo7spa/features/stash/presentation/blocs/stash_cubit.dart';
import 'package:mo7spa/features/stash/presentation/screens/stash_chat_screen.dart';
import 'package:mo7spa/features/vault/data/models/vault_entry.dart';
import 'package:mo7spa/features/vault/data/vault_crypto.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/data/vault_unlock.dart';
import 'package:mo7spa/features/vault/platform/secure_screen.dart';
import 'package:mo7spa/features/vault/presentation/vault_gate_screen.dart';
import 'package:mo7spa/features/vault/presentation/vault_session.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_password_sheet.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';

const _pw = 'correct horse battery staple';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late VaultService vault;

  // File IO needs the real event loop, not the test's fake clock.
  Future<void> real(Future<void> Function() body) async {
    await TestWidgetsFlutterBinding.instance.runAsync(body);
  }

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SecureScreen.channel, (call) async => null);
    await real(() async {
      dir = await Directory.systemTemp.createTemp('vault_ui_test');
      Hive.init(dir.path);
      if (!Hive.isAdapterRegistered(StoredItemModelAdapter().typeId)) {
        Hive.registerAdapter(StoredItemModelAdapter());
      }
      vault = VaultService(kdfParams: KdfParams.test);
      await vault.init();
      GetIt.I.registerSingleton<VaultService>(vault);
    });
  });

  tearDown(() async {
    VaultSession.instance.close();
    await real(() async {
      await GetIt.I.reset();
      // A write started from the fake-async zone can leave close() waiting.
      await Hive.close().timeout(const Duration(seconds: 2), onTimeout: () {});
      try {
        await dir.delete(recursive: true);
      } catch (_) {}
    });
  });

  Future<void> settle(WidgetTester t, Finder until) async {
    for (var i = 0; i < 40 && until.evaluate().isEmpty; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> leave(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    // Let pending fake-zone continuations of Hive writes finish.
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  Widget app(Widget home) => MaterialApp(
    builder: (c, child) =>
        Directionality(textDirection: TextDirection.rtl, child: child!),
    home: home,
  );

  testWidgets('too-short master password blocks setup', (t) async {
    await t.pumpWidget(app(const VaultGateScreen()));
    await t.tap(find.text('فهمت، كمّل'));
    await t.pump();
    await t.enterText(find.byType(TextField).at(0), 'my secret phrase');
    await t.enterText(find.byType(TextField).at(1), 'my secret phrase');
    await t.pump();
    await t.tap(find.text('كمّل'));
    await t.pump();

    await t.enterText(find.byType(TextField).at(0), '12345');
    await t.enterText(find.byType(TextField).at(1), '12345');
    await t.pump();

    final button = t.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'إنشاء الخزنة'),
    );
    expect(button.onPressed, isNull);
    expect(vault.isSetUp, isFalse);
    await leave(t);
  });

  testWidgets('wrong password shows an error', (t) async {
    await t.runAsync(() => vault.setup(_pw, secretPhrase: 'سر'));
    VaultUnlock? result;
    await t.pumpWidget(
      app(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  result = await askVaultPassword(context, title: 'افتح'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.enterText(find.byType(TextField), 'definitely wrong password');
    await t.tap(find.widgetWithText(FilledButton, 'فتح'));
    await t.pump();
    await settle(t, find.text('الباسورد غلط'));
    expect(find.text('الباسورد غلط'), findsOneWidget);
    expect(result, isNull);
    await leave(t);
  });

  group('password asked once', () {
    const sheetTitle = 'افتح الخزنة';

    Future<void> seed(WidgetTester t) => t.runAsync(() async {
      await vault.setup(_pw, secretPhrase: 'سر');
      final u = await vault.unlock(_pw);
      final now = DateTime.now();
      await vault.save(
        u,
        header: VaultEntryHeader(
          type: VaultEntryType.values.first,
          title: 'فيسبوك',
          createdAt: now,
          updatedAt: now,
        ),
        body: const VaultEntryBody(fields: []),
      );
      u.wipe();
    });

    Future<void> openVault(WidgetTester t) async {
      await t.pumpWidget(
        app(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  vaultRoute<void>(
                    'vault/gate',
                    (_) => const VaultGateScreen(),
                  ),
                ),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('go'));
      await settle(t, find.text(sheetTitle));
      await t.pump(const Duration(milliseconds: 500));
      await t.enterText(find.byType(TextField), _pw);
      await t.tap(find.widgetWithText(FilledButton, 'فتح'));
      await t.pump();
      await settle(t, find.text('فيسبوك'));
      await t.pump(const Duration(milliseconds: 500));
    }

    testWidgets('one prompt opens the list, entries and editor need none', (
      t,
    ) async {
      await seed(t);
      await openVault(t);
      expect(find.text('فيسبوك'), findsOneWidget);
      expect(VaultSession.instance.isOpen, isTrue);

      // Open the entry: no password sheet.
      await t.tap(find.text('فيسبوك'));
      await t.pump(const Duration(milliseconds: 500));
      await settle(t, find.byTooltip('تعديل'));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byTooltip('تعديل'), findsOneWidget);
      expect(find.text('الباسورد الرئيسي'), findsNothing);
      await t.pageBack();
      await t.pumpAndSettle();

      // Add a new entry and save: no password sheet either.
      await t.tap(find.byTooltip('إضافة'));
      await t.pumpAndSettle();
      await t.tap(find.text(VaultEntryType.values.first.arabicLabel).last);
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextField, 'الاسم'), 'جيميل');
      await t.tap(find.text('حفظ'));
      await t.pump();
      await settle(t, find.text('جيميل'));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('جيميل'), findsOneWidget);
      expect(find.text('الباسورد الرئيسي'), findsNothing);
      await leave(t);
    });

    testWidgets('delete asks the password; a wrong one deletes nothing', (
      t,
    ) async {
      await seed(t);
      await openVault(t);
      await t.tap(find.text('فيسبوك'));
      await t.pump(const Duration(milliseconds: 500));
      await settle(t, find.byTooltip('مسح'));
      await t.pump(const Duration(milliseconds: 500));

      await t.tap(find.byTooltip('مسح'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(TextButton, 'امسح'));
      await t.pump();
      await settle(t, find.text('أكّد الباسورد للمسح'));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('أكّد الباسورد للمسح'), findsOneWidget);

      await t.enterText(find.byType(TextField), 'definitely wrong password');
      await t.tap(find.widgetWithText(FilledButton, 'فتح'));
      await t.pump();
      await settle(t, find.text('الباسورد غلط'));
      expect(find.text('الباسورد غلط'), findsOneWidget);
      expect(vault.isSetUp, isTrue);
      expect(VaultSession.instance.isOpen, isTrue);
      final left = await t.runAsync(
        () => vault.readList(VaultSession.instance.unlock),
      );
      expect(left, hasLength(1));

      // Right password: deleted, session still open.
      await t.enterText(find.byType(TextField), _pw);
      await t.tap(find.widgetWithText(FilledButton, 'فتح'));
      await t.pump();
      await settle(t, find.text('الخزنة فاضية'));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('الخزنة فاضية'), findsOneWidget);
      expect(VaultSession.instance.isOpen, isTrue);
      final after = await t.runAsync(
        () => vault.readList(VaultSession.instance.unlock),
      );
      expect(after, isEmpty);
      await leave(t);
    });

    testWidgets('lock closes the session and pops out of the vault', (t) async {
      await seed(t);
      await openVault(t);
      expect(VaultSession.instance.isOpen, isTrue);

      var now = DateTime(2026, 10, 21, 12);
      VaultGuard.clock = () => now;
      addTearDown(() => VaultGuard.clock = DateTime.now);
      void away(Duration d) {
        for (final s in const [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          t.binding.handleAppLifecycleStateChanged(s);
        }
        now = now.add(d);
        for (final s in const [
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          t.binding.handleAppLifecycleStateChanged(s);
        }
      }

      // A short trip away keeps the vault open.
      away(const Duration(minutes: 1));
      await t.pump();
      expect(VaultSession.instance.isOpen, isTrue);

      away(VaultGuard.defaultTimeout);
      expect(VaultSession.instance.isOpen, isFalse);
      await t.pumpAndSettle();

      expect(VaultSession.instance.isOpen, isFalse);
      expect(find.text('go'), findsOneWidget);
      expect(find.byType(VaultGateScreen), findsNothing);
      await leave(t);
    });
  });

  group('stash chat', () {
    late StashCubit cubit;

    setUp(() async {
      await real(() async {
        final repo = StoredItemRepository();
        await repo.init();
        cubit = StashCubit(repo: repo);
      });
    });

    Future<void> pumpChat(WidgetTester t) => t.pumpWidget(
      app(BlocProvider.value(value: cubit, child: const StashChatScreen())),
    );

    testWidgets('secret phrase opens the vault gate, no chat bubble', (
      t,
    ) async {
      await pumpChat(t);
      await t.enterText(
        find.byType(TextField),
        VaultService.defaultSecretPhrase,
      );
      await t.tap(find.byTooltip('إرسال'));
      await t.pumpAndSettle();

      expect(find.byType(VaultGateScreen), findsOneWidget);
      Navigator.of(t.element(find.byType(VaultGateScreen))).pop();
      await t.pumpAndSettle();
      expect(find.text(VaultService.defaultSecretPhrase), findsNothing);
      await leave(t);
    });

    testWidgets('a normal message still works', (t) async {
      await pumpChat(t);
      await t.enterText(find.byType(TextField), 'حطيت المفاتيح في الدرج');
      await t.tap(find.byTooltip('إرسال'));
      await t.pump();
      await settle(t, find.textContaining('تمام'));

      expect(find.text('حطيت المفاتيح في الدرج'), findsOneWidget);
      expect(find.textContaining('تمام'), findsOneWidget);
      expect(find.byType(VaultGateScreen), findsNothing);
      await leave(t);
    });
  });
}
