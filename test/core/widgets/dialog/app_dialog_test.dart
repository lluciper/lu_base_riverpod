import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/core/index.dart';
import 'package:lubaseriverpod/resources/generated/l10n.dart';

void main() {
  late BuildContext context;

  Future<void> pumpHost(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (ctx) {
          context = ctx;
          return const SizedBox();
        },
      ),
    ),
  );

  testWidgets('alert shows content and returns ok when OK is tapped', (
    tester,
  ) async {
    await pumpHost(tester);
    final result = showAppDialog(context, message: 'Hello', title: 'Title');
    await tester.pumpAndSettle();

    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    expect(find.text(S.current.cancel_button_dialog), findsNothing);

    await tester.tap(find.text(S.current.ok_button_dialog));
    await tester.pumpAndSettle();
    expect(await result, ActionDialog.ok);
  });

  testWidgets('confirm uses default button labels', (tester) async {
    await pumpHost(tester);
    final result = showAppDialog(
      context,
      message: 'Sure?',
      type: TypeDialog.confirm,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.current.cancel_button_dialog));
    await tester.pumpAndSettle();
    expect(await result, ActionDialog.cancel);
  });

  testWidgets('confirm keeps custom button labels', (tester) async {
    await pumpHost(tester);
    showAppDialog(
      context,
      message: 'Sure?',
      type: TypeDialog.confirm,
      okLabel: 'Yes',
      cancelLabel: 'No',
    );
    await tester.pumpAndSettle();

    expect(find.text('Yes'), findsOneWidget);
    expect(find.text('No'), findsOneWidget);
  });

  testWidgets('default labels follow the current language', (tester) async {
    await pumpHost(tester);
    addTearDown(() => S.load(SupportLocale.defaultLocale));
    await S.load(SupportLocale.vn);

    showAppDialog(context, message: 'Sure?', type: TypeDialog.confirm);
    await tester.pumpAndSettle();
    expect(find.text('HỦY BỎ'), findsOneWidget);
  });

  testWidgets('a tap outside or back gives cancel', (tester) async {
    await pumpHost(tester);
    final byBarrier = showAppDialog(context, message: 'Hello');
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(await byBarrier, ActionDialog.cancel);

    final byBack = showAppDialog(context, message: 'Hello');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(await byBack, ActionDialog.cancel);
  });

  testWidgets('not dismissible: a tap outside keeps it open', (tester) async {
    await pumpHost(tester);
    showAppDialog(context, message: 'Hello', dismissible: false);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('popped with a value of another type (a page pops `true` while '
      'it is on top), it closes without throwing', (tester) async {
    await pumpHost(tester);
    final result = showAppDialog(context, message: 'Upload failed');
    await tester.pumpAndSettle();

    Navigator.of(context).pop(true);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Upload failed'), findsNothing);
    expect(await result, ActionDialog.cancel);
  });

  testWidgets('renders one Material dialog on Android', (tester) async {
    await pumpHost(tester);
    showAppDialog(context, message: 'Hello');
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(CupertinoAlertDialog), findsNothing);
  });

  testWidgets(
    'renders a Cupertino dialog on iOS; a tap outside still cancels',
    (tester) async {
      await pumpHost(tester);
      final result = showAppDialog(
        context,
        message: 'Sure?',
        type: TypeDialog.confirm,
      );
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.text('Sure?'), findsNothing); // fails here, not a hang
      expect(await result, ActionDialog.cancel);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
