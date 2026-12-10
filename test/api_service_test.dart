import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_rice_storage/services/api_service.dart';

const _row =
    '{"temperature":29.5,"humidity":65,"weight":1250,"distance":8.5,"timestamp":"2026-10-25T10:30:00Z"}';

void main() {
  test('fetchHistory membaca {"data":[...]}', () async {
    final api = ApiService('http://x/api',
        client: MockClient((_) async => http.Response('{"data":[$_row,$_row]}', 200)));
    expect((await api.fetchHistory()).length, 2);
  });

  test('fetchHistory membaca array langsung', () async {
    final api = ApiService('http://x/api', client: MockClient((_) async => http.Response('[$_row]', 200)));
    expect((await api.fetchHistory()).single.weight, 1250);
  });

  test('HTTP error dan JSON rusak menjadi ApiException', () async {
    final a = ApiService('http://x/api', client: MockClient((_) async => http.Response('', 500)));
    expect(a.fetchLatest(), throwsA(isA<ApiException>()));
    final b = ApiService('http://x/api', client: MockClient((_) async => http.Response('bukan json', 200)));
    expect(b.fetchHistory(), throwsA(isA<ApiException>()));
  });

  test('belum dikonfigurasi tidak melakukan request', () {
    final api = ApiService('', client: MockClient((_) async => throw StateError('tidak boleh dipanggil')));
    expect(api.fetchLatest(), throwsA(isA<ApiException>()));
  });
}
