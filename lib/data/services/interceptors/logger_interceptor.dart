import 'package:dio/dio.dart';

import '../../../utils/logger/logger_helper.dart';

/// One line per request, response and error: method, URL without its query
/// or credentials, status, time taken. Never a body, header, query or
/// `err.message` (which can quote the URL with its query) — they carry
/// passwords and tokens. The path is printed: never put a secret in it (a
/// token in `/verify-email/<token>` ends up in the debug log).
///
/// Bodies and headers: Flutter DevTools → Network. Dio's default
/// `IOHttpClientAdapter` uses `dart:io` `HttpClient`, which DevTools records
/// (`ext.dart.io.*` service extensions, debug and profile builds only — not
/// release) once its Network page is open.
///
/// Một dòng cho mỗi request, response, lỗi: method, URL bỏ query và userinfo,
/// status, thời gian. Không in body, header, query, `err.message`; path vẫn in
/// nên không đặt bí mật trong path. Xem body/header bằng Flutter DevTools →
/// Network (chỉ debug/profile, từ lúc mở trang Network).
class LoggerInterceptor extends Interceptor {
  static const _startKey = 'logger_start';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startKey] = DateTime.now();
    LoggerHelper.info('→ ${options.method} ${_url(options.uri)}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final options = response.requestOptions;
    LoggerHelper.info(
      '← ${response.statusCode} ${options.method} ${_url(options.uri)} '
      '${_elapsed(options)}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    LoggerHelper.error(
      '✕ ${err.type.name} ${err.response?.statusCode ?? '-'} '
      '${options.method} ${_url(options.uri)} ${_elapsed(options)}',
    );
    handler.next(err);
  }

  static String _url(Uri uri) =>
      '${uri.replace(userInfo: '')}'.split(RegExp('[?#]')).first;

  static String _elapsed(RequestOptions options) =>
      switch (options.extra[_startKey]) {
        final DateTime start =>
          '${DateTime.now().difference(start).inMilliseconds}ms',
        _ => '',
      };
}
