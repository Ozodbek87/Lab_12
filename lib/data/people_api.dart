import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/people_page.dart';
import '../models/person.dart';

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PeopleApi {
  PeopleApi({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  static const _host = 'randomuser.me';
  static const _fields = 'name,location,email,login,dob,phone,id,picture,nat';

  Future<PeoplePage> getPeople({
    required String seed,
    int page = 1,
    int results = 20,
    List<String> nats = const [],
  }) async {
    final uri = Uri.https(_host, '/api/1.4/', {
      'seed': seed,
      'page': '$page',
      'results': '$results',
      'inc': _fields,
      if (nats.isNotEmpty) 'nat': nats.join(','),
    });
    return PeoplePage.fromJson(await _get(uri));
  }

  /// Stretch Goal 4: Send one favourite as JSON via POST to dummyjson.com/users/add.
  Future<int> exportToDummyJson(Person person) async {
    final uri = Uri.https('dummyjson.com', '/users/add');
    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'firstName': person.firstName,
              'lastName': person.lastName,
              'age': person.age,
              'email': person.email,
              'phone': person.phone,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const ApiException('Export request timed out. Please try again.');
    } on SocketException {
      throw const ApiException(
        'Could not reach DummyJSON. Check your internet connection.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to DummyJSON. Check your internet connection.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException('DummyJSON answered ${response.statusCode}');
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic> || decoded['id'] is! int) {
        throw const FormatException('Missing integer id in response');
      }
      return decoded['id'] as int;
    } on FormatException {
      throw const ApiException('DummyJSON returned an unexpected response.');
    }
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const ApiException('The request timed out. Please try again.');
    } on SocketException {
      throw const ApiException(
        'Could not reach the server. Check your internet connection.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to the server. Check your internet connection.',
      );
    }

    if (response.statusCode != 200) {
      throw ApiException('Server answered ${response.statusCode}');
    }

    final Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected JSON object');
      }
      json = decoded;
    } on FormatException {
      throw const ApiException(
        'The server returned data that could not be read.',
      );
    }

    if (json['error'] case final String message) {
      throw ApiException(message);
    }
    return json;
  }

  void close() => _client.close();
}
