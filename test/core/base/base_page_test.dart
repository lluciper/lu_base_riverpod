import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/core/index.dart';
import 'package:lubaseriverpod/resources/generated/l10n.dart';

import '../../helpers/fakes.dart';

class _TestViewModel extends BaseViewModel<int> {
  @override
  int build() => 0;

  void increment() => state++;
}

final _provider = NotifierProvider.autoDispose<_TestViewModel, int>(
  _TestViewModel.new,
);

class _TestPage extends BasePage {
  const _TestPage(this.log);

  final List<String> log;

  @override
  BasePageState<_TestPage, _TestViewModel> createState() => _TestPageState();
}

class _TestPageState extends BasePageState<_TestPage, _TestViewModel> {
  @override
  ViewModelProvider<_TestViewModel, int> get provider => _provider;

  @override
  void onInitState() => widget.log.add('init');

  @override
  void onStateCreated(BuildContext context) => widget.log.add('created');

  @override
  void onAppearedPage() => widget.log.add('appeared');

  @override
  void onDisappearedPage() => widget.log.add('disappeared');

  @override
  void onDispose() => widget.log.add('dispose');

  @override
  Color? get backgroundColor => Colors.red;

  @override
  Widget buildBody(BuildContext context) =>
      Text('count ${_provider.listen(ref, (s) => s)}');
}

/// A page that never watches its own provider and reads `S.current` directly.
class _PlainPage extends BasePage {
  const _PlainPage();

  @override
  BasePageState<_PlainPage, _TestViewModel> createState() => _PlainPageState();
}

class _PlainPageState extends BasePageState<_PlainPage, _TestViewModel> {
  @override
  ViewModelProvider<_TestViewModel, int> get provider => _provider;

  @override
  Widget buildBody(BuildContext context) => Text(S.current.home_title);
}

/// Sets its own background, so nothing in it reads the theme.
class _ColoredPage extends BasePage {
  const _ColoredPage();

  @override
  BasePageState<_ColoredPage, _TestViewModel> createState() =>
      _ColoredPageState();
}

class _ColoredPageState extends BasePageState<_ColoredPage, _TestViewModel> {
  @override
  ViewModelProvider<_TestViewModel, int> get provider => _provider;

  @override
  Color? get backgroundColor => Colors.white;

  @override
  Widget buildBody(BuildContext context) => Text(S.current.home_title);
}

/// Starts loading in onInitState, the first hook a page sees.
class _InitLoadingPage extends BasePage {
  const _InitLoadingPage();

  @override
  BasePageState<_InitLoadingPage, _TestViewModel> createState() =>
      _InitLoadingPageState();
}

class _InitLoadingPageState
    extends BasePageState<_InitLoadingPage, _TestViewModel> {
  @override
  ViewModelProvider<_TestViewModel, int> get provider => _provider;

  @override
  void onInitState() => run(Completer<int>().future, loading: true);

  @override
  Widget buildBody(BuildContext context) => const SizedBox();
}

/// Safe area on, with an AppBar (which pads itself for the status bar).
class _SafeAreaPage extends BasePage {
  const _SafeAreaPage();

  @override
  BasePageState<_SafeAreaPage, _TestViewModel> createState() =>
      _SafeAreaPageState();
}

class _SafeAreaPageState extends BasePageState<_SafeAreaPage, _TestViewModel> {
  @override
  ViewModelProvider<_TestViewModel, int> get provider => _provider;

  @override
  bool get hasUseSafeArea => true;

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) =>
      AppBar(title: const Text('title'));

  @override
  Widget buildBody(BuildContext context) => const Text('body');
}

/// Plain texts, with the default tap-outside-to-hide-the-keyboard on.
class _TextsPage extends BasePage {
  const _TextsPage();

  @override
  BasePageState<_TextsPage, _TestViewModel> createState() => _TextsPageState();
}

class _TextsPageState extends BasePageState<_TextsPage, _TestViewModel> {
  @override
  ViewModelProvider<_TestViewModel, int> get provider => _provider;

  @override
  Widget buildBody(BuildContext context) =>
      const Column(children: [Text('Hello page'), Text('Second line')]);
}

var _payTaps = 0;

class _PayPage extends BasePage {
  const _PayPage();

  @override
  BasePageState<_PayPage, _TestViewModel> createState() => _PayPageState();
}

class _PayPageState extends BasePageState<_PayPage, _TestViewModel> {
  @override
  ViewModelProvider<_TestViewModel, int> get provider => _provider;

  @override
  Widget buildBody(BuildContext context) => Center(
    child: ElevatedButton(
      onPressed: () => _payTaps++,
      child: const Text('Pay'),
    ),
  );
}

final _disposedIds = <String>[];

class _FamilyViewModel extends BaseViewModel<String> {
  _FamilyViewModel(this._id);

  final String _id;

  @override
  String build() {
    ref.onDispose(() => _disposedIds.add(_id));
    return _id;
  }
}

final _family = NotifierProvider.autoDispose
    .family<_FamilyViewModel, String, String>(_FamilyViewModel.new);

/// Like DetailPage: one ViewModel per route param; nothing in it watches it.
class _FamilyPage extends BasePage {
  const _FamilyPage(this.id);

  final String id;

  @override
  BasePageState<_FamilyPage, _FamilyViewModel> createState() =>
      _FamilyPageState();
}

class _FamilyPageState extends BasePageState<_FamilyPage, _FamilyViewModel> {
  @override
  ViewModelProvider<_FamilyViewModel, String> get provider =>
      _family(widget.id);

  @override
  Widget buildBody(BuildContext context) => const SizedBox();
}

/// Uses its ViewModel when it disappears, e.g. to pause a player.
class _PausingPage extends BasePage {
  const _PausingPage();

  @override
  BasePageState<_PausingPage, _TestViewModel> createState() =>
      _PausingPageState();
}

class _PausingPageState extends BasePageState<_PausingPage, _TestViewModel> {
  @override
  ViewModelProvider<_TestViewModel, int> get provider => _provider;

  @override
  void onDisappearedPage() => viewModel.increment();

  @override
  Widget buildBody(BuildContext context) => const SizedBox();
}

void main() {
  late List<String> log;

  setUp(() => log = []);

  Future<_TestPageState> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp(home: _TestPage(log))),
    );
    await tester.pump();
    return tester.state<_TestPageState>(find.byType(_TestPage));
  }

  bool isLoading() =>
      find.byType(CircularProgressIndicator).evaluate().isNotEmpty;

  testWidgets(
    'renders buildBody inside a Scaffold and rebuilds on state change',
    (tester) async {
      final page = await pumpPage(tester);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.text('count 0'), findsOneWidget);

      page.viewModel.increment();
      await tester.pump();
      expect(find.text('count 1'), findsOneWidget);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        Colors.red, // backgroundColor override
      );
    },
  );

  testWidgets('lifecycle hooks run in order', (tester) async {
    await pumpPage(tester);
    expect(log, ['init', 'created', 'appeared']);

    await tester.pumpWidget(const SizedBox());
    expect(log.last, 'dispose');
  });

  group('onAppearedPage / onDisappearedPage', () {
    testWidgets('a dialog over the page does not hide it', (tester) async {
      final page = await pumpPage(tester);
      showAppDialog(page.context, message: 'Hi');
      await tester.pumpAndSettle();
      await tester.tap(find.text(S.current.ok_button_dialog));
      await tester.pumpAndSettle();

      expect(log, ['init', 'created', 'appeared']);
    });

    testWidgets('a page pushed over it hides it once its transition ends; '
        'back shows it again', (tester) async {
      final page = await pumpPage(tester);
      Navigator.of(
        page.context,
      ).push(MaterialPageRoute<void>(builder: (_) => const Text('next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(log.last, 'appeared', reason: 'still on screen mid-transition');

      await tester.pumpAndSettle();
      expect(log.last, 'disappeared');

      Navigator.of(tester.element(find.text('next'))).pop();
      await tester.pumpAndSettle();
      expect(log, ['init', 'created', 'appeared', 'disappeared', 'appeared']);
    });

    testWidgets('built below another page (a deep link), it appears only '
        'once that page is gone', (tester) async {
      var covered = true;
      late StateSetter setCovered;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: StatefulBuilder(
              builder: (context, setState) {
                setCovered = setState;
                return Navigator(
                  pages: [
                    MaterialPage<void>(child: _TestPage(log)),
                    if (covered) const MaterialPage<void>(child: Text('top')),
                  ],
                  onDidRemovePage: (_) {},
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(log, ['init', 'created']);

      setCovered(() => covered = false);
      await tester.pumpAndSettle();
      expect(log, ['init', 'created', 'appeared']);
    });

    testWidgets('a hidden tab hides the page, shown again it appears', (
      tester,
    ) async {
      var active = true;
      late StateSetter setActive;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            // Like go_router's StatefulShellRoute.indexedStack branches.
            home: StatefulBuilder(
              builder: (context, setState) {
                setActive = setState;
                return TickerMode(enabled: active, child: _TestPage(log));
              },
            ),
          ),
        ),
      );
      await tester.pump();

      setActive(() => active = false);
      await tester.pump();
      setActive(() => active = true);
      await tester.pump();

      expect(log, ['init', 'created', 'appeared', 'disappeared', 'appeared']);
    });

    testWidgets(
      'a page covered and removed at once, like go(), does not throw',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(child: MaterialApp(home: _PausingPage())),
        );
        await tester.pump();
        // Covered and removed at once, like go() replacing the stack.
        Navigator.of(
          tester.element(find.byType(_PausingPage)),
        ).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const Text('next')),
          (_) => false,
        );
        await tester.pumpAndSettle();
        await tester.pumpWidget(const ProviderScope(child: SizedBox()));
        await tester.pump();

        expect(tester.takeException(), isNull);
      },
    );
  });

  testWidgets('loading stays until every future run with it is done', (
    tester,
  ) async {
    final page = await pumpPage(tester);
    final first = Completer<int>();
    final second = Completer<int>();

    page.run(first.future, loading: true);
    page.run(second.future, loading: true);
    await tester.pump();

    first.complete(1);
    await tester.pump();
    expect(isLoading(), isTrue);

    second.complete(2);
    await tester.pump();
    expect(isLoading(), isFalse);
  });

  testWidgets('run delivers the value to onSuccess and returns it', (
    tester,
  ) async {
    final page = await pumpPage(tester);
    int? value;
    expect(await page.run(Future.value(7), onSuccess: (v) => value = v), 7);
    expect(value, 7);
  });

  testWidgets('an onSuccess that throws is reported like any bug: dialog, '
      'null', (tester) async {
    final page = await pumpPage(tester);
    final logs = captureLogs();

    // Called fire-and-forget (onPressed: () => run(...)): a throw would be lost.
    final result = await page.run(
      Future.value(7),
      onSuccess: (_) => throw StateError('onSuccess bug'),
    );
    await tester.pumpAndSettle();

    expect(result, isNull);
    expect(logs, [contains('onSuccess bug')]);
    expect(find.byType(Dialog), findsOneWidget);
  });

  testWidgets('run reports bugs, not API errors', (tester) async {
    final page = await pumpPage(tester);
    final logs = captureLogs();
    final options = RequestOptions(path: '/a');

    // The server said no: expected, only shown to the user.
    final result = await page.run(
      Future<int>.error(
        DioException.badResponse(
          statusCode: 400,
          requestOptions: options,
          response: Response(requestOptions: options, statusCode: 400),
        ),
      ),
      onError: (_) {},
    );
    expect(result, isNull);
    expect(logs, isEmpty);

    // Dio's `unknown` once connection drops are mapped by the interceptor: an
    // interceptor or transformer threw, e.g. on a body it cannot parse.
    await page.run(
      Future<int>.error(
        DioException(
          requestOptions: options,
          error: const FormatException('Unexpected character'),
        ),
      ),
      onError: (_) {},
    );
    expect(logs, [contains('FormatException: Unexpected character')]);
  });

  testWidgets('run uses the custom onError instead of the dialog', (
    tester,
  ) async {
    final page = await pumpPage(tester);
    Object? received;

    await page.run(Future<int?>.error('custom'), onError: (e) => received = e);
    await tester.pumpAndSettle();

    expect(received, 'custom');
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('only one error dialog is shown when several futures fail', (
    tester,
  ) async {
    final page = await pumpPage(tester);

    page.run(Future<int?>.error(Exception('a')));
    page.run(Future<int?>.error(Exception('b')));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
  });

  testWidgets('a future finishing after the page is disposed does not throw', (
    tester,
  ) async {
    final page = await pumpPage(tester);
    final success = Completer<int?>();
    final failure = Completer<int?>();

    page.run(success.future, loading: true);
    page.run(failure.future, loading: true);
    await tester.pumpWidget(const SizedBox());

    success.complete(1);
    failure.completeError(Exception('late'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the ViewModel lives as long as the page even if nothing watches it',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: _PlainPage())),
      );
      final page = tester.state<_PlainPageState>(find.byType(_PlainPage));
      final viewModel = page.viewModel..increment();
      await tester.pump();
      await tester.pump();

      expect(page.viewModel, same(viewModel));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(_PlainPage)),
      );
      expect(container.read(_provider), 1);
    },
  );

  testWidgets('an error hides loading and shows the error dialog, '
      'on a non-nullable Future too', (tester) async {
    final page = await pumpPage(tester);

    final result = page.run(
      Future<int>.error(Exception('boom')),
      loading: true,
    );
    await tester.pumpAndSettle();

    expect(await result, isNull);
    expect(isLoading(), isFalse);
    expect(find.text(S.current.unknown_error), findsOneWidget);
  });

  for (final page in const <BasePage>[_PlainPage(), _ColoredPage()]) {
    testWidgets('switching localeProvider re-renders S.current texts '
        '(${page.runtimeType})', (tester) async {
      addTearDown(() => S.load(SupportLocale.defaultLocale));
      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (context, ref, _) => MaterialApp(
              locale: ref.watch(localeProvider),
              supportedLocales: SupportLocale.support,
              localizationsDelegates: const [
                S.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: page,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final locale = ProviderScope.containerOf(
        tester.element(find.byWidget(page)),
      ).read(localeProvider.notifier);
      locale.setLocale(SupportLocale.en); // whatever the app's default is
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);

      locale.setLocale(SupportLocale.vn);
      await tester.pumpAndSettle();
      expect(find.text('Trang chủ'), findsOneWidget);
    });
  }

  testWidgets('loading can start in onInitState', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: _InitLoadingPage())),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(isLoading(), isTrue);
  });

  testWidgets('the loading overlay hides the page from screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    _payTaps = 0;
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: _PayPage())),
    );
    await tester.pump();
    expect(find.semantics.byLabel('Pay'), findsOneWidget);

    tester
        .state<_PayPageState>(find.byType(_PayPage))
        .run(Completer<int>().future, loading: true);
    await tester.pump();

    // A screen reader cannot reach "Pay" and double tap it a second time.
    expect(find.semantics.byLabel('Pay'), findsNothing);
    // It announces the loading instead of a silent, empty screen.
    expect(
      tester.getSemantics(find.byType(CircularProgressIndicator)),
      isSemantics(label: S.current.loading, isLiveRegion: true),
    );
    semantics.dispose();
  });

  testWidgets('the loading overlay blocks the keyboard too', (tester) async {
    _payTaps = 0;
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: _PayPage())),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab); // focuses "Pay"
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(_payTaps, 1, reason: 'the keyboard reaches the button');

    tester
        .state<_PayPageState>(find.byType(_PayPage))
        .run(Completer<int>().future, loading: true);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();

    // An external keyboard cannot press it a second time.
    expect(_payTaps, 1);
  });

  testWidgets('a new route param keeps the new ViewModel, frees the old one', (
    tester,
  ) async {
    _disposedIds.clear();
    late StateSetter setId;
    var id = '1';
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              setId = setState;
              return _FamilyPage(id);
            },
          ),
        ),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(_FamilyPage)),
    );

    // go_router reuses the page State when only the query changes.
    setId(() => id = '2');
    await tester.pump();
    await tester.pump();

    expect(container.exists(_family('2')), isTrue);
    expect(container.exists(_family('1')), isFalse);
    expect(_disposedIds, ['1']);
  });

  testWidgets('a screen reader reads each text, not the page as one button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: _TextsPage())),
    );
    await tester.pump();

    for (final text in ['Hello page', 'Second line']) {
      expect(
        tester.getSemantics(find.text(text)),
        isSemantics(label: text, hasTapAction: false),
      );
    }
    semantics.dispose();
  });

  testWidgets('hasUseSafeArea pads the body, not the AppBar', (tester) async {
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 47 * 3);
    tester.view.viewPadding = const FakeViewPadding(top: 47 * 3);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: _SafeAreaPage())),
    );
    await tester.pump();

    // The AppBar paints behind the status bar and pads its own content.
    expect(tester.getTopLeft(find.byType(AppBar)).dy, 0);
    expect(
      tester.getTopLeft(find.text('body')).dy,
      tester.getBottomLeft(find.byType(AppBar)).dy,
    );
  });

  testWidgets('a cancelled request hides loading without an error dialog', (
    tester,
  ) async {
    final page = await pumpPage(tester);

    page.run(
      Future<int?>.error(
        DioException.requestCancelled(
          requestOptions: RequestOptions(),
          reason: 'a newer search replaced it',
        ),
      ),
      loading: true,
    );
    await tester.pumpAndSettle();

    expect(isLoading(), isFalse);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('run skips onSuccess after the page is disposed', (tester) async {
    final page = await pumpPage(tester);
    final completer = Completer<int>();
    var called = false;

    page.run(completer.future, onSuccess: (_) => called = true);
    await tester.pumpWidget(const SizedBox());
    completer.complete(1);
    await tester.pump();

    expect(called, isFalse);
  });

  testWidgets('a failing future keeps the overlay while another one runs', (
    tester,
  ) async {
    final page = await pumpPage(tester);
    final failing = Completer<int?>();
    final running = Completer<int?>();

    page.run(failing.future, loading: true, onError: (_) {});
    page.run(running.future, loading: true);
    await tester.pump();

    failing.completeError(Exception('fail'));
    await tester.pump();
    expect(isLoading(), isTrue);

    running.complete(1);
    await tester.pump();
    expect(isLoading(), isFalse);
  });
}
