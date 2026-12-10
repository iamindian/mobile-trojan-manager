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
  Map<String, dynamic> resetBody;
  Map<String, dynamic> extendBody;
  int resetStatus;
  dynamic extendResponse;

  setUp(() async {
    paths.clear();
    signinQuery = null;
    usersQuery = null;
    userCookie = null;
    createdUser = null;
    issueCookie = true;
    failCreate = false;
    resetBody = null;
    extendBody = null;
    resetStatus = HttpStatus.noContent;
    extendResponse = null;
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
              {
                'id': 7,
                'username': 'alice',
                'quota': -1,
                'start': '2024-01-31T00:00:00.000Z',
                'delta': '1',
              }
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
        case '/api/resetPassword':
          userCookie = request.headers.value(HttpHeaders.cookieHeader);
          resetBody = jsonDecode(await utf8.decoder.bind(request).join());
          request.response.statusCode = resetStatus;
          if (resetStatus != HttpStatus.noContent) {
            request.response.headers.contentType = ContentType.json;
            request.response.write(jsonEncode({'error': 'User not found'}));
          }
          break;
        case '/api/extendById':
          userCookie = request.headers.value(HttpHeaders.cookieHeader);
          extendBody = jsonDecode(await utf8.decoder.bind(request).join());
          request.response.headers.contentType = ContentType.json;
          request.response.write(jsonEncode(extendResponse ??
              {
                'id': extendBody['id'],
                'username': 'alice',
                'quota': -1,
                'start': '2024-01-31T00:00:00.000Z',
                'delta': 1 + extendBody['quantity'],
              }));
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
<<<<<<< HEAD
    expect(usersQuery, {'offset': '0', 'limit': '100', 'username': 'ali'});
=======
    expect(users[1].single.id, 7);
    expect(users[1].single.delta, 1);
    expect(users[1].single.expiry, DateTime.utc(2024, 2, 29));
>>>>>>> refs/remotes/origin/master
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

  test('resets a user password by ID', () async {
    final String baseUrl = 'http://${server.address.address}:${server.port}/api';
    expect(await service.connect(baseUrl, 'admin', 'secret'), [0, null]);
    expect(await service.resetPassword(7, '123456'), [0, null]);
    expect(resetBody, {'id': 7, 'password': '123456'});
    expect(userCookie, 'access_token=test-session');
    expect(paths, ['/api/signin', '/api/resetPassword']);
  });

  test('rejects non-numeric passwords before contacting the server', () async {
    final String baseUrl = 'http://${server.address.address}:${server.port}/api';
    expect(await service.connect(baseUrl, 'admin', 'secret'), [0, null]);
    expect(await service.resetPassword(7, 'abc'), [1, 'Enter a numeric password.']);
    expect(await service.resetPassword(null, '123'),
        [1, 'The user has no valid ID.']);
    expect(paths, ['/api/signin']);
  });

  test('reports password reset errors', () async {
    resetStatus = HttpStatus.notFound;
    final String baseUrl = 'http://${server.address.address}:${server.port}/api';
    expect(await service.connect(baseUrl, 'admin', 'secret'), [0, null]);
    expect(await service.resetPassword(7, '123'), [1, 'User not found']);
  });

  test('renews a user by ID and returns the updated user', () async {
    final String baseUrl = 'http://${server.address.address}:${server.port}/api';
    expect(await service.connect(baseUrl, 'admin', 'secret'), [0, null]);
    final List result = await service.extendUser(7, 3);
    expect(result[0], 0);
    expect(result[1].username, 'alice');
    expect(result[1].delta, 4);
    expect(extendBody, {'id': 7, 'quantity': 3});
    expect(userCookie, 'access_token=test-session');
    expect(paths, ['/api/signin', '/api/extendById']);
  });

  test('reports renewal failures', () async {
    final String baseUrl = 'http://${server.address.address}:${server.port}/api';
    expect(await service.connect(baseUrl, 'admin', 'secret'), [0, null]);
    expect(await service.extendUser(7, 0),
        [1, 'Enter the number of months to add.']);
    extendResponse = {};
    expect(await service.extendUser(7, 1), [1, 'User not found.']);
    extendResponse = {'error': 'database unavailable'};
    expect(await service.extendUser(7, 1), [1, 'database unavailable']);
  });
}
