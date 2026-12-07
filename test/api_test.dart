import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:people_book/data/people_api.dart';

void main() {
  test('getPeople throws ApiException when HTTP 200 contains an error key', () async {
    final client = MockClient(
      (request) async => http.Response('{"error": "down"}', 200),
    );
    final api = PeopleApi(client: client);

    await expectLater(
      () => api.getPeople(seed: 'lab12'),
      throwsA(
        isA<ApiException>().having((e) => e.message, 'message', 'down'),
      ),
    );
  });

  test('getPeople throws ApiException on malformed JSON', () async {
    final client = MockClient(
      (request) async => http.Response('not json', 200),
    );
    final api = PeopleApi(client: client);

    await expectLater(
      () => api.getPeople(seed: 'lab12'),
      throwsA(isA<ApiException>()),
    );
  });

  test('getPeople throws ApiException on ClientException', () async {
    final client = MockClient(
      (request) async => throw http.ClientException('no internet'),
    );
    final api = PeopleApi(client: client);

    await expectLater(
      () => api.getPeople(seed: 'lab12'),
      throwsA(isA<ApiException>()),
    );
  });
}
