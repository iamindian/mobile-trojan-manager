import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../lib/service.dart';

void main() {
  HttpServer server;
  Service service;
  final List<String> paths = [];
  Map<String, String> signinQuery;
  Map<String, String> usersQuery;
  String userCookie;
  Map<String, dynamic> createdUser;
  bool issueCookie;
  bool failCreate;

  setUp(() async {
    paths.clear();
    signinQuery = null;
    usersQuery = null;
    userCookie = null;
    createdUser = null;
    issueCookie = true;
    failCreate = false;
    service = Service();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      paths.add(request.uri.path);
      switch (request.uri.path) {
        case '/api/signin':
          signinQuery = request.uri.queryParameters;
          if (issueCookie) {
            request.response.headers
                .add(HttpHeaders.setCookieHeader, 'access_token=test-session');
          }
          request.response.statusCode = HttpStatus.ok;
          break;
        case '/api/users':
          usersQuery = request.uri.queryParameters;
          userCookie = request.headers.value(HttpHeaders.cookieHeader);
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode({
            'users': [
              {'username': 'alice', 'quota': -1}
            ],
            'total': 1,
          }));
          break;
        case '/api/adduser':
          userCookie = request.headers.value(HttpHeaders.cookieHeader);
          createdUser =
              jsonDecode(await utf8.decoder.bind(request).join());
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode(failCreate
              ? {'error': 'User already exists'}
              : {'username': createdUser['username'], 'quota': -1}));
          break;
        case '/api/signout':
          request.response.statusCode = HttpStatus.noContent;
          break;
        default:
          request.response.statusCode = HttpStatus.notFound;
      }
      await request.response.close();
    });
  });

  tearDown(() async {
    service.dispose();
    await server.close(force: true);
  });

  test('uses the REST API and session cookie for user operations', () async {
    final String baseUrl = 'http://${server.address.address}:${server.port}/api';

    expect(await service.connect(baseUrl, 'admin', 'secret'), [0, null]);
    expect(signinQuery, {'username': 'admin', 'password': 'secret'});
    final List users = await service.findUser('ali');
    expect(users[0], 0);
    expect(users[1].single.username, 'alice');
    expect(usersQuery, {'offset': '0', 'limit': '100', 'username': 'ali'});
    expect(userCookie, 'access_token=test-session');

    final List added = await service.addUser('bob', 'password');
    expect(added[0], 0);
    expect(createdUser, {'username': 'bob', 'password': 'password'});
    expect(await service.close(), [0, null]);
    expect(paths, [
      '/api/signin',
      '/api/users',
      '/api/adduser',
      '/api/signout',
    ]);
  });

  test('lists all users when the filter is blank', () async {
    final String baseUrl = 'http://${server.address.address}:${server.port}/api';
    expect(await service.connect(baseUrl, 'admin', 'secret'), [0, null]);
    final List users = await service.findUser('  ');
    expect(users[0], 0);
    expect(users[1].single.username, 'alice');
    expect(usersQuery, {'offset': '0', 'limit': '100'});
  });

  test('rejects a successful sign-in without an access token', () async {
    issueCookie = false;
    final String baseUrl = 'http://${server.address.address}:${server.port}/api';
    final List result = await service.connect(baseUrl, 'admin', 'secret');
    expect(result, [1, 'The server did not provide an access token.']);
  });

  test('reports server errors returned with a successful HTTP status', () async {
    failCreate = true;
    final String baseUrl = 'http://${server.address.address}:${server.port}/api';
    expect(await service.connect(baseUrl, 'admin', 'secret'), [0, null]);
    expect(await service.addUser('bob', 'password'),
        [1, 'User already exists']);
  });
}
