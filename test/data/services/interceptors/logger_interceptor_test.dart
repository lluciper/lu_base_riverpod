import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lubaseriverpod/data/index.dart';

import '../../../helpers/fakes.dart';

/// Answers with what [onFetch] returns (or throws).
class _FnAdapter implements HttpClientAdapter {
  _FnAdapter(this.onFetch);

  final Future<ResponseBody> Function(RequestOptions options) onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => onFetch(options);

  @override
  void close({bool force = false}) {}
}

/// A JSON response whose body and headers hold secrets.
ResponseBody _answer(int status) => ResponseBody.fromString(
  jsonEncode({'access_token': 'body-secret', 'msg': 'msg-secret'}),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
    'set-cookie': ['session=cookie-secret'],
  },
);

void main() {
  late List<String> logs;

  setUp(() => logs = captureLogs());

  /// Everything logged for a POST to [path], answered by [onFetch]. Every
  /// secret sent contains "secret"; the method, URL and status do not.
  Future<String> logOf(
    String path,
    Future<ResponseBody> Function(RequestOptions) onFetch,
  ) async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = _FnAdapter(onFetch)
      ..interceptors.add(LoggerInterceptor());
    try {
      await dio.post<dynamic>(
        path,
        data: {'password': 'pw-secret', 'note': 'note-secret'},
        queryParameters: {'token': 'query-secret'},
        options: Options(headers: {'Authorization': 'Bearer header-secret'}),
      );
    } on DioException {
      // An error is logged too.
    }
    return logs.join('\n');
  }

  test(
    'a response logs method, URL and status, nothing sent or received',
    () async {
      final log = await logOf('/me', (_) async => _answer(200));

      expect(log, isNot(contains('secret')));
      expect(log, contains('POST https://api.test/me'));
      expect(log, contains('200'));
    },
  );

  test('an error status logs its type and status, not the body', () async {
    final log = await logOf('/me', (_) async => _answer(400));

    expect(log, isNot(contains('secret')));
    expect(log, contains('badResponse 400 POST https://api.test/me'));
  });

  test(
    'a network error logs its type, not err.message (it quotes the query)',
    () async {
      final log = await logOf(
        '/me',
        (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'Connection closed, uri = ${options.uri}',
        ),
      );

      expect(log, isNot(contains('secret')));
      expect(log, contains('connectionError'));
      expect(log, contains('https://api.test/me'));
    },
  );

  test('a URL with credentials logs it without them', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://me:pw-secret@api.test'))
      ..httpClientAdapter = _FnAdapter((_) async => _answer(200))
      ..interceptors.add(LoggerInterceptor());
    await dio.get<dynamic>('/me');

    final log = logs.join('\n');
    expect(log, isNot(contains('secret')));
    expect(log, contains('GET https://api.test/me'));
  });

  test('login and refresh log the request, never their body', () async {
    for (final path in ApiConstants.nonAuthenticatedPaths) {
      logs.clear();
      final log = await logOf(path, (_) async => _answer(200));

      expect(log, isNot(contains('secret')), reason: path);
      expect(log, contains('https://api.test$path'), reason: path);
    }
  });
}
