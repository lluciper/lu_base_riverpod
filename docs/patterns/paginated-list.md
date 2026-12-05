# Mẫu: màn danh sách có phân trang

Nguồn quy tắc của màn danh sách (`CLAUDE.md` § View trỏ tới đây). Code dưới đây đã chạy xanh (`flutter test`, 7 test) trên bản sao của base, với tên mẫu `Item…`: thay bằng domain thật. Trước khi chép: DTO `ItemModel` + `ItemRepository.getItems({required int page})` (checklist `CLAUDE.md` § Thêm một feature, bước 1–2), field `item` trong `Repository`, key `list_empty` và `retry` trong **mọi** ARB → `make l10n`, `make gen` sau khi tạo state.

Vì sao như vậy:
- **Footer tự tải**: `ListView.builder` chỉ build footer khi cuối danh sách gần tới màn hình — lần mở đầu, khi cuộn, và khi trang vừa tải **ngắn hơn màn hình** (footer vẫn hiện nên tải tiếp tới khi đầy màn hoặc hết). Tải ở `onStateCreated` + "cuộn tới cuối" thì trang đầu ngắn không bao giờ tải thêm, `hasMore` vẫn `true` → spinner quay mãi.
- Gọi `loadMore` **sau frame** (đổi state provider trong `build` → Riverpod báo lỗi) và chỉ khi `hasMore && !loadingMore && error == null`; VM vẫn tự chặn gọi chồng.
- VM `loadMore()`: `loadingMore || !hasMore` → return (không chạy chồng); đặt `loadingMore: true, error: null`; sau `await` kiểm `ref.mounted` rồi nối `items`, `page + 1`, `hasMore: items.isNotEmpty`; lỗi → (còn `ref.mounted`) lưu `error`, `rethrow`. Page gọi `run(viewModel.loadMore(), onError: (_) {})` — lỗi không mở dialog, loading cục bộ, không overlay.
- Có lỗi: footer thành nút "Thử lại", không dialog, không tự gọi lại. Danh sách rỗng (`items` rỗng, `!hasMore`) → trạng thái rỗng.
- State chứa DTO (`ItemModel`): page đọc field qua state, không import `data/` (`CLAUDE.md` § State & Entity).

## State — `items_state.dart`

```dart
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../data/index.dart';

part 'items_state.freezed.dart';

@freezed
sealed class ItemsState with _$ItemsState {
  const factory ItemsState({
    required List<ItemModel> items,
    required int page,
    required bool hasMore,
    required bool loadingMore,
    Object? error,
  }) = _ItemsState;

  factory ItemsState.initial() =>
      const ItemsState(items: [], page: 0, hasMore: true, loadingMore: false);
}
```

## ViewModel — `items_view_model.dart`

```dart
import '../../../core/index.dart';
import 'items_state.dart';

class ItemsViewModel extends BaseViewModel<ItemsState> {
  @override
  ItemsState build() => ItemsState.initial();

  /// Loads the next page; also the retry after an error.
  Future<void> loadMore() async {
    if (state.loadingMore || !state.hasMore) return;
    state = state.copyWith(loadingMore: true, error: null);
    try {
      final items = await repository.item.getItems(page: state.page);
      if (!ref.mounted) return;
      state = state.copyWith(
        items: [...state.items, ...items],
        page: state.page + 1,
        hasMore: items.isNotEmpty,
        loadingMore: false,
      );
    } catch (e) {
      if (ref.mounted) state = state.copyWith(loadingMore: false, error: e);
      rethrow;
    }
  }
}
```

## Page — `items_page.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/index.dart';
import '../../../resources/generated/l10n.dart';
import 'items_state.dart';
import 'items_view_model.dart';

final _provider = NotifierProvider.autoDispose<ItemsViewModel, ItemsState>(
  ItemsViewModel.new,
);

class ItemsPage extends BasePage {
  const ItemsPage({super.key});

  @override
  BasePageState<ItemsPage, ItemsViewModel> createState() => _ItemsPageState();
}

class _ItemsPageState extends BasePageState<ItemsPage, ItemsViewModel> {
  @override
  ViewModelProvider<ItemsViewModel, ItemsState> get provider => _provider;

  // An error stays in the list as Retry: no dialog, no automatic retry.
  void _loadMore() => run(viewModel.loadMore(), onError: (_) {});

  @override
  Widget buildBody(BuildContext context) {
    final state = _provider.listen(ref, (s) => s);
    if (state.items.isEmpty && !state.hasMore) {
      return Center(child: Text(S.current.list_empty));
    }
    final hasFooter = state.hasMore || state.error != null;
    return ListView.builder(
      itemCount: state.items.length + (hasFooter ? 1 : 0),
      itemBuilder: (context, i) {
        if (i < state.items.length) {
          return ListTile(title: Text(state.items[i].title));
        }
        if (state.error != null) {
          return Center(
            child: TextButton(
              onPressed: _loadMore,
              child: Text(S.current.retry),
            ),
          );
        }
        // The footer is built once the end of the list nears the screen —
        // first open, scrolling, a page shorter than the screen — so it
        // loads the next page (after the frame: build must not change state).
        if (!state.loadingMore) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _loadMore();
          });
        }
        return const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator.adaptive()),
        );
      },
    );
  }
}
```

## Fake — thêm vào `test/helpers/fakes.dart`

```dart
class FakeRepository implements Repository {
  FakeRepository({AuthRepository? auth, ItemRepository? item})
    : auth = auth ?? FakeAuthRepository(),
      item = item ?? FakeItemRepository();

  @override
  final AuthRepository auth;

  @override
  final ItemRepository item;
}

/// Answers page N with [onGetItems] (by default an empty page) and records
/// the pages asked for.
class FakeItemRepository implements ItemRepository {
  FakeItemRepository({this.onGetItems});

  Future<List<ItemModel>> Function(int page)? onGetItems;
  final pages = <int>[];

  @override
  Future<List<ItemModel>> getItems({required int page}) {
    pages.add(page);
    return onGetItems?.call(page) ?? Future.value(const []);
  }
}
```

## Test ViewModel — `test/view/features/items/items_view_model_test.dart`

```dart
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/data/index.dart';
import 'package:lubaseriverpod/view/features/items/items_state.dart';
import 'package:lubaseriverpod/view/features/items/items_view_model.dart';

import '../../../helpers/fakes.dart';

List<ItemModel> items(Iterable<int> ids) => [
  for (final id in ids) ItemModel(id: id, title: 'Item $id'),
];

void main() {
  final provider = NotifierProvider.autoDispose<ItemsViewModel, ItemsState>(
    ItemsViewModel.new,
  );
  late FakeItemRepository repo;
  late ProviderContainer container;
  ItemsState state() => container.read(provider);
  ItemsViewModel vm() => container.read(provider.notifier);

  setUp(() {
    repo = FakeItemRepository();
    container = ProviderContainer.test(
      overrides: [
        repositoryProvider.overrideWithValue(FakeRepository(item: repo)),
      ],
    );
    container.listen(provider, (_, _) {});
  });

  test('appends each page; an empty page ends the list', () async {
    repo.onGetItems = (page) async => page < 2 ? items([page]) : [];

    for (var i = 0; i < 4; i++) {
      await vm().loadMore();
    }

    expect(repo.pages, [0, 1, 2]); // nothing asked after the end
    expect(state().items.map((e) => e.id), [0, 1]);
    expect(state().hasMore, isFalse);
  });

  test('a call while a page is loading does not load it twice', () async {
    final gate = Completer<List<ItemModel>>();
    repo.onGetItems = (_) => gate.future;

    final first = vm().loadMore();
    await vm().loadMore();
    gate.complete(items([1]));
    await first;

    expect(repo.pages, [0]);
  });

  test(
    'an error is kept and rethrown; the retry loads the same page',
    () async {
      final error = DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      );
      repo.onGetItems = (_) async => throw error;

      await expectLater(vm().loadMore(), throwsA(same(error)));
      expect(state().error, same(error));
      expect(state().loadingMore, isFalse);

      repo.onGetItems = (_) async => items([1]);
      await vm().loadMore();
      expect(repo.pages, [0, 0]);
      expect(state().error, isNull);
    },
  );
}
```

## Test Page — `test/view/features/items/items_page_test.dart`

Đỏ với cách cũ (tải ở `onStateCreated`, không có trạng thái rỗng): `pumpAndSettle timed out` vì spinner quay mãi, không thấy chuỗi rỗng.

```dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/data/index.dart';
import 'package:lubaseriverpod/resources/generated/l10n.dart';
import 'package:lubaseriverpod/view/features/items/items_page.dart';

import '../../../helpers/fakes.dart';

List<ItemModel> items(Iterable<int> ids) => [
  for (final id in ids) ItemModel(id: id, title: 'Item $id'),
];

void main() {
  late FakeItemRepository repo;

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(FakeRepository(item: repo)),
        ],
        child: const MaterialApp(home: ItemsPage()),
      ),
    );
    await tester.pumpAndSettle(); // also fails if a spinner never stops
  }

  testWidgets('a first page shorter than the screen loads on to the end', (
    tester,
  ) async {
    repo = FakeItemRepository(
      onGetItems: (page) async => page < 2 ? items([page]) : [],
    );
    await pumpPage(tester);

    expect(repo.pages, [0, 1, 2]);
    expect(find.text('Item 1'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('scrolling to the end loads the next page', (tester) async {
    repo = FakeItemRepository(
      onGetItems: (page) async => switch (page) {
        0 => items(List.generate(30, (i) => i)),
        1 => items([100]),
        _ => [],
      },
    );
    await pumpPage(tester);
    expect(repo.pages, [0]); // 30 rows fill the screen

    await tester.scrollUntilVisible(find.text('Item 100'), 300);
    await tester.pumpAndSettle();
    expect(repo.pages, [0, 1, 2]);
  });

  testWidgets('an empty list shows the empty state', (tester) async {
    repo = FakeItemRepository();
    await pumpPage(tester);

    expect(find.text(S.current.list_empty), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('an error shows Retry, no dialog and no automatic retry', (
    tester,
  ) async {
    var fail = true;
    repo = FakeItemRepository(
      onGetItems: (page) async {
        if (fail) {
          throw DioException(
            requestOptions: RequestOptions(),
            type: DioExceptionType.connectionError,
          );
        }
        return page == 0 ? items([1]) : [];
      },
    );
    await pumpPage(tester);

    expect(find.byType(Dialog), findsNothing);
    expect(repo.pages, [0]);

    fail = false;
    await tester.tap(find.text(S.current.retry));
    await tester.pumpAndSettle();
    expect(find.text('Item 1'), findsOneWidget);
    expect(find.text(S.current.retry), findsNothing);
  });
}
```
