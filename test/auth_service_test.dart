import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_rice_storage/services/api_service.dart';
import 'package:smart_rice_storage/services/auth_service.dart';

void main() {
  test('extractToken mendukung beberapa bentuk respons', () {
    expect(AuthService.extractToken({'token': 'a'}), 'a');
    expect(AuthService.extractToken({'access_token': 'b'}), 'b');
    expect(AuthService.extractToken({'data': {'token': 'c'}}), 'c');
    expect(AuthService.extractToken({'x': 1}), isNull);
    expect(AuthService.extractToken('bukan map'), isNull);
  });

  test('login sukses mengembalikan token', () async {
    final a = AuthService('http://x/api', client: MockClient((_) async => http.Response('{"token":"t1"}', 200)));
    expect(await a.login('u@x.com', 'secret1'), 't1');
  });

  test('login gagal 401 memakai pesan server', () async {
    final a = AuthService('http://x/api',
        client: MockClient((_) async => http.Response('{"message":"Akun salah"}', 401)));
    expect(a.login('u', 'p'), throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Akun salah')));
  });
}
