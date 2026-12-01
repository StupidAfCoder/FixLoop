import 'dart:convert';
import 'dart:typed_data';

import 'package:fixloop_mobile/data/fix_loop_api.dart';
import 'package:fixloop_mobile/data/http_fix_loop_api.dart';
import 'package:fixloop_mobile/data/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('API base URL resolution', () {
    test('falls back to localhost only in a debug (non-AOT) test build', () {
      // Tests run on the Dart VM, so this must never throw.
      expect(resolveApiBaseUrl(), 'http://localhost:8080');
    });

    test('HttpFixLoopApi strips trailing slashes from the injected base URL', () async {
      final requested = <Uri>[];
      final api = HttpFixLoopApi(
        baseUrl: 'https://api.example.test//',
        client: MockClient((request) async {
          requested.add(request.url);
          return http.Response(
            jsonEncode(<String, dynamic>{
              'accessToken': 'access',
              'refreshToken': 'refresh',
              'expiresInSeconds': 900,
            }),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        }),
      );

      await api.login(email: ' student@bmu.edu.in ', password: 'campus-lamp-2026');

      expect(requested.single.toString(), 'https://api.example.test/api/v1/auth/login');
    });
  });

  group('HTTP → model mapping', () {
    test('login stores tokens and sends only email and password', () async {
      late http.Request captured;
      final api = HttpFixLoopApi(
        baseUrl: 'https://api.example.test',
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode(<String, dynamic>{
              'accessToken': 'a',
              'refreshToken': 'r',
              'expiresInSeconds': 900,
            }),
            200,
          );
        }),
      );

      await api.login(email: ' student@bmu.edu.in ', password: 'campus-lamp-2026');

      expect(jsonDecode(captured.body), <String, dynamic>{
        'email': 'student@bmu.edu.in',
        'password': 'campus-lamp-2026',
      });
      expect(captured.headers['Content-Type'], contains('application/json'));
    });

    test('complaint list decodes the server pagination envelope', () async {
      final api = HttpFixLoopApi(
        baseUrl: 'https://api.example.test',
        client: MockClient((_) async => http.Response(
              jsonEncode(<String, dynamic>{
                'items': <dynamic>[
                  <String, dynamic>{
                    'id': 'c1',
                    'code': 'FL-2026-000001',
                    'title': 'Broken bench',
                    'severity': 'HIGH',
                    'status': 'ASSIGNED',
                    'categoryId': 'cat1',
                    'categoryName': 'Carpentry',
                    'locationId': 'loc1',
                    'locationName': 'Block A',
                    'locationPath': '/campus/block-a/',
                    'version': 3,
                    'slaDueAt': '2026-12-01T10:00:00Z',
                    'createdAt': '2026-11-30T09:00:00Z',
                    'updatedAt': '2026-11-30T09:30:00Z',
                  },
                ],
                'page': 0,
                'size': 20,
                'totalElements': 1,
                'totalPages': 1,
              }),
              200,
            )),
      );

      final page = await api.listComplaints();

      expect(page.totalElements, 1);
      expect(page.items.single.status, ComplaintStatus.assigned);
      expect(page.items.single.severity, ComplaintSeverity.high);
      expect(page.items.single.version, 3);
    });

    test('error bodies map to ApiException with code and traceId', () async {
      final api = HttpFixLoopApi(
        baseUrl: 'https://api.example.test',
        client: MockClient((_) async => http.Response(
              jsonEncode(<String, dynamic>{
                'code': 'INVALID_CREDENTIALS',
                'message': 'Email or password is incorrect.',
                'traceId': 'abc-123',
              }),
              401,
            )),
      );

      await expectLater(
        api.login(email: 'student@bmu.edu.in', password: 'wrong'),
        throwsA(isA<ApiException>()
            .having((e) => e.code, 'code', 'INVALID_CREDENTIALS')
            .having((e) => e.isUnauthorized, 'isUnauthorized', true)
            .having((e) => e.traceId, 'traceId', 'abc-123')),
      );
    });

    test('a transport failure surfaces as a network ApiException, not a crash', () async {
      final api = HttpFixLoopApi(
        baseUrl: 'https://api.example.test',
        client: MockClient((_) async => throw const SocketLikeException()),
      );

      await expectLater(
        api.listCategories(),
        throwsA(isA<ApiException>().having((e) => e.isNetworkError, 'isNetworkError', true)),
      );
    });

    test('attachment bytes are passed through untouched', () async {
      final bytes = Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);
      final api = HttpFixLoopApi(
        baseUrl: 'https://api.example.test',
        client: MockClient((_) async => http.Response.bytes(bytes, 200)),
      );

      expect(await api.fetchAttachmentBytes('att-1'), bytes);
    });
  });

  test('the client exposes the shared FixLoopApi contract', () {
    expect(HttpFixLoopApi(baseUrl: 'https://api.example.test'), isA<FixLoopApi>());
  });
}

/// Stands in for a socket error without importing dart:io (web-safe tests).
class SocketLikeException implements Exception {
  const SocketLikeException();
}
