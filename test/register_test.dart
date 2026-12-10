import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_rice_storage/services/api_service.dart';
import 'package:smart_rice_storage/services/auth_service.dart';

AuthService _svc(int code, String body) =>
    AuthService('http://x/api', client: MockClient((_) async => http.Response(body, code)));

void main() {
  test('register sukses (201)', () async {
    await _svc(201, '{"message":"ok"}').register('budi', 'rahasia1');
  });

  test('register 409 memakai pesan default', () {
    expect(_svc(409, '{}').register('budi', 'rahasia1'),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Username sudah dipakai')));
  });

  test('register 404 = endpoint belum ada di server', () {
    expect(_svc(404, '').register('budi', 'rahasia1'),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('belum tersedia'))));
  });
}
