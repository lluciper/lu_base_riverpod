import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show nonVirtual;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../resources/resources.dart';
import '../../utils/index.dart';
import '../index.dart';

/// Every page needs to inherit from this class.
/// A page should not be created with `StateFulWidget`
/// Mỗi trang cần kế thừa từ lớp này.
/// Trang không nên được tạo với `StatefulWidget`.
abstract class BasePage extends ConsumerStatefulWidget {
  const BasePage({super.key});
}

abstract class BasePageState<P extends BasePage, VM extends BaseViewModel>
    extends ConsumerState<P> {
  // Plain notifier, not a provider: Riverpod forbids changing providers while
  // the tree builds, and pages start loading from onInitState.
  final _loading = ValueNotifier<bool>(false);

  bool _isShowingError = false;

  /// Futures run with `loading: true` ([run]).
  final Set<Future<Object?>> _loadingFutures = {};

  // Whether the page is on screen (see didChangeDependencies), and what the
  // hooks were last told.
  bool _onScreen = false;
  bool _reportedOnScreen = false;

  /// The page's ViewModel provider, declared private top-level in the page file.
  /// Provider ViewModel của trang, khai báo private top-level trong file page.
  ViewModelProvider<VM, Object?> get provider;

  /// This is the only ViewModel of the page. Use it instead of creating a new one.
  /// Đây là ViewModel duy nhất của trang. Dùng nó thay vì tạo ViewModel mới.
  VM get viewModel => provider.viewModel(ref);

  // Keeps the autoDispose ViewModel alive for the page's lifetime, even when
  // nothing in the page watches it.
  late ViewModelProvider<VM, Object?> _keptProvider;
  late ProviderSubscription<Object?> _keepAlive;

  /// Final: override [onInitState] instead. Không ghi đè — dùng [onInitState].
  @override
  @nonVirtual
  void initState() {
    super.initState();
    _keptProvider = provider;
    _keepAlive = ref.listenManual(_keptProvider, (_, _) {});
    onInitState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => onStateCreated(context),
    );
  }

  /// Off once an opaque route fully covers the page (the Overlay puts it
  /// offstage when the transition ends) or its tab is hidden (tabs that set
  /// TickerMode only): not under a dialog. Built offstage (below a deep-linked page), it has not appeared.
  @override
  @mustCallSuper
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onScreen = TickerMode.valuesOf(context).enabled;
    if (onScreen == _onScreen) return;
    _onScreen = onScreen;
    // After the frame: the tree is building now, and a hook may change state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _onScreen == _reportedOnScreen) return;
      _reportedOnScreen = _onScreen;
      _onScreen ? onAppearedPage() : onDisappearedPage();
    });
  }

  /// go_router reuses the State when only the query changes (a new deep link
  /// to the same page): a family provider then means a new ViewModel, which
  /// is kept alive instead of the old one.
  @override
  @mustCallSuper
  void didUpdateWidget(covariant P oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = provider;
    if (current == _keptProvider) return;
    _keepAlive.close();
    _keptProvider = current;
    _keepAlive = ref.listenManual(current, (_, _) {});
  }

  /// Final: override [buildBody] / [buildAppBar] instead. Không ghi đè — dùng
  /// [buildBody] / [buildAppBar].
  @override
  @nonVirtual
  Widget build(BuildContext context) {
    // Pages read S.current, which never rebuilds them: depending on the
    // locale here re-renders every page when the language changes.
    Localizations.maybeLocaleOf(context);
    return LoadingWrapper(loading: _loading, child: _scaffold());
  }

  /// Final: override [onDispose] instead. Không ghi đè — dùng [onDispose].
  @override
  @nonVirtual
  void dispose() {
    onDispose();
    _loading.dispose();
    super.dispose();
  }

  /// This function is called when the start page state is initialized.
  /// Can't get context here. The tree is building: do not change provider
  /// state here (Riverpod throws) — load the page's data in [onStateCreated].
  /// Hàm này được gọi khi trạng thái trang bắt đầu được khởi tạo. Không thể lấy context tại đây.
  /// Cây widget đang build: không đổi state provider ở đây (Riverpod ném lỗi) —
  /// tải dữ liệu của trang trong [onStateCreated].
  void onInitState() {}

  /// This function is called when the page state has been created (after the
  /// first frame). The context can be obtained here; load the page's data here.
  /// Hàm này được gọi khi trạng thái trang đã được tạo (sau frame đầu). Context
  /// có thể lấy ở đây; tải dữ liệu của trang ở đây.
  void onStateCreated(BuildContext context) {}

  /// Called after the first frame when the page opens on screen, and when it
  /// shows again: a page covering it starts to leave (pop), or its tab is
  /// shown. A dialog over the page does not hide it. Tabs count only where they
  /// set TickerMode (`StatefulShellRoute.indexedStack`, `CupertinoTabScaffold`),
  /// not in a `TabBarView`/`PageView`.
  /// Gọi sau frame đầu khi page mở trên màn hình, và khi page hiện lại: màn che
  /// nó bắt đầu đóng (pop) hoặc tab của nó được chọn. Dialog đè lên không tính.
  /// Tab chỉ tính khi có đặt TickerMode (`StatefulShellRoute.indexedStack`,
  /// `CupertinoTabScaffold`), không tính trong `TabBarView`/`PageView`.
  /// App to the background and back: use `AppLifecycleListener`.
  void onAppearedPage() {}

  /// Called when the page leaves the screen: an opaque page pushed over it has
  /// finished its transition, or its tab is hidden (as in [onAppearedPage]:
  /// not in a `TabBarView`/`PageView`; not under a dialog). Not
  /// called once the page is disposed. Clean up the ViewModel's resources with
  /// `ref.onDispose` inside the ViewModel; [onDispose] must not use
  /// `viewModel`/`ref` (Riverpod throws).
  /// Gọi khi page rời màn hình: màn đục đè lên đã chuyển xong, hoặc tab của nó bị
  /// ẩn (như [onAppearedPage]: không tính `TabBarView`/`PageView`; dialog không
  /// tính). Không gọi sau dispose. Tài nguyên của ViewModel dọn
  /// bằng `ref.onDispose` trong ViewModel; [onDispose] không được dùng
  /// `viewModel`/`ref` (Riverpod ném lỗi).
  void onDisappearedPage() {}

  /// This function is called when the page is actually disposed
  /// Hàm này được gọi khi trang thực sự bị dispose.
  void onDispose() {}

  PreferredSizeWidget? buildAppBar(BuildContext context) => null;

  Widget buildBody(BuildContext context);

  bool get resizeToAvoidBottomInset => true;

  /// If this property is `true`
  /// then it will allow tap outside the screen to hide the keyboard
  /// Nếu thuộc tính này là `true`
  /// thì sẽ cho phép chạm ngoài màn hình để ẩn bàn phím
  bool get tapOutsideHideKeyBoard => true;

  /// This is page background color
  /// Đây là màu nền của trang
  Color? get backgroundColor => null;

  /// If this property is `true`
  /// then it will wrap the page body (not the AppBar) in a `SafeArea`
  /// Nếu thuộc tính này là `true`
  /// thì body của trang (không gồm AppBar) được bọc trong `SafeArea`
  bool get hasUseSafeArea => false;

  Widget _scaffold() => GestureDetector(
    // Otherwise a screen reader reads the whole page as one tappable node.
    excludeFromSemantics: true,
    onTap: tapOutsideHideKeyBoard
        ? () {
            FocusManager.instance.primaryFocus?.unfocus();
          }
        : null,
    child: Scaffold(
      backgroundColor: backgroundColor ?? context.colors.background,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      appBar: buildAppBar(context),
      // Inside the Scaffold: the AppBar already pads itself for the status
      // bar, and padding the whole Scaffold would leave that band unpainted.
      body: hasUseSafeArea
          ? SafeArea(child: buildBody(context))
          : buildBody(context),
    ),
  );

  /// Runs [future] for the page: with [loading], a full-screen overlay until
  /// every future run with it is done. [onSuccess] runs only while the page is
  /// mounted, so it may use `context`. An error shows one dialog
  /// ([handleError]), even when several fail, or goes to [onError] instead;
  /// a cancelled request (`DioExceptionType.cancel`) is ignored; anything but
  /// an API error is a bug, sent to `reportError`. Completes with `null` on
  /// error.
  /// Chạy [future] cho page: [loading] → overlay tới khi mọi future có loading
  /// xong; [onSuccess] chỉ chạy khi page còn mounted; lỗi → một dialog (hoặc
  /// [onError]); request huỷ → bỏ qua; lỗi không phải API → `reportError`;
  /// trả `null` khi lỗi.
  Future<T?> run<T>(
    Future<T> future, {
    bool loading = false,
    void Function(T value)? onSuccess,
    void Function(Object error)? onError,
  }) async {
    if (loading) {
      _loadingFutures.add(future);
      if (mounted) _loading.value = true;
    }
    try {
      final value = await future;
      _stopLoading(future);
      // Inside the try: a throwing onSuccess is a bug, reported and shown like
      // any other, not lost by a fire-and-forget caller.
      if (mounted) onSuccess?.call(value);
      return value;
    } catch (error, stackTrace) {
      // API errors are expected; anything else is a bug worth reporting. So
      // is Dio's `unknown`: DioInterceptor already maps connection drops,
      // what is left is an interceptor or transformer that threw.
      if (error is! DioException || error.type == DioExceptionType.unknown) {
        reportError(error, stackTrace);
      }
      _stopLoading(future);
      // Cancelled on purpose (CancelToken), e.g. replaced by a newer search.
      if (!mounted ||
          error is DioException && error.type == DioExceptionType.cancel) {
        return null;
      }
      if (onError != null) {
        onError(error);
      } else if (!_isShowingError) {
        _isShowingError = true;
        handleError(error).whenComplete(() => _isShowingError = false);
      }
      return null;
    }
  }

  /// Hides the overlay unless another future run with loading still runs.
  void _stopLoading(Future<Object?> future) {
    if (_loadingFutures.remove(future) && _loadingFutures.isEmpty && mounted) {
      _loading.value = false;
    }
  }

  /// The error dialog of [run]. Override to show errors another way.
  /// Dialog lỗi của [run]; ghi đè để hiện lỗi theo cách khác.
  Future<void> handleError(Object error) =>
      showAppDialog(context, message: ErrorHelper.getError(error));
}
