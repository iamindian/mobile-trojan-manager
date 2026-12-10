import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'user.dart';

class Service {
  final HttpClient _client = HttpClient();
  Uri _baseUri;
  String _cookie;

  Service() {
    _client.connectionTimeout = Duration(seconds: 15);
  }

  void dispose() {
    _client.close(force: true);
  }

  Future<List> connect(
      String baseUrl, String username, String password) async {
    final result = await _run(() async {
      final Uri uri = Uri.parse(baseUrl.trim());
      if ((uri.scheme != 'http' && uri.scheme != 'https') ||
          !uri.hasAuthority ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          uri.hasQuery ||
          uri.hasFragment) {
        throw ApiException('Enter a valid server URL.');
      }

      _baseUri = uri;
      _cookie = null;
      final response = await _request('GET', '/signin', queryParameters: {
        'username': username,
        'password': password,
      });
      if (response.statusCode != HttpStatus.ok) {
        if (response.statusCode == HttpStatus.unauthorized) {
          throw ApiException('Invalid administrator credentials.');
        }
        throw ApiException(_errorMessage(response));
      }
      if (_cookie == null) {
        throw ApiException('The server did not provide an access token.');
      }
      return null;
    });

    if (result[0] != 0) {
      _baseUri = null;
      _cookie = null;
    }
    return result;
  }

  Future<List> addUser(String username, String password) {
    return _run(() async {
      final response = await _request('POST', '/adduser', body: {
        'username': username,
        'password': password,
      });
      if (response.statusCode != HttpStatus.ok) {
        throw ApiException(_errorMessage(response));
      }
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] is String) {
        throw ApiException(decoded['error']);
      }
      if (decoded is! Map || decoded['username'] is! String) {
        throw FormatException('The server returned an invalid user.');
      }
      return decoded;
    });
  }

  Future<List> resetPassword(int id, String password) {
    return _run(() async {
      if (id == null || id < 1) {
        throw ApiException('The user has no valid ID.');
      }
      if (!RegExp(r'^[0-9]+$').hasMatch(password)) {
        throw ApiException('Enter a numeric password.');
      }
      final response = await _request('PUT', '/resetPassword', body: {
        'id': id,
        'password': password,
      });
      if (response.statusCode != HttpStatus.noContent) {
        throw ApiException(_errorMessage(response));
      }
      return null;
    });
  }

  Future<List> extendUser(int id, int quantity) {
    return _run(() async {
      if (id == null || id < 1) {
        throw ApiException('The user has no valid ID.');
      }
      if (quantity == null || quantity < 1) {
        throw ApiException('Enter the number of months to add.');
      }
      final response = await _request('PUT', '/extendById', body: {
        'id': id,
        'quantity': quantity,
      });
      if (response.statusCode != HttpStatus.ok) {
        throw ApiException(_errorMessage(response));
      }
      final dynamic decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] is String) {
        throw ApiException(decoded['error']);
      }
      if (decoded is Map && decoded.isEmpty) {
        throw ApiException('User not found.');
      }
      if (decoded is! Map || decoded['username'] is! String) {
        throw FormatException('The server returned an invalid user.');
      }
      return User.fromJson(Map<String, dynamic>.from(decoded));
    });
  }

  Future<List> findUser(String keyword) {
    return _run(() async {
      const int pageSize = 100;
      final String filter = (keyword ?? '').trim();
      final List<User> users = [];
      int offset = 0;
      int total = 0;
      do {
        final Map<String, String> queryParameters = {
          'offset': '$offset',
          'limit': '$pageSize',
        };
        if (filter.isNotEmpty) {
          queryParameters['username'] = filter;
        }
        final response =
            await _request('GET', '/users', queryParameters: queryParameters);
        if (response.statusCode != HttpStatus.ok) {
          throw ApiException(_errorMessage(response));
        }

        final dynamic decoded = jsonDecode(response.body);
        if (decoded is! Map ||
            decoded['users'] is! List ||
            decoded['total'] is! int) {
          throw FormatException('The server returned an invalid user list.');
        }
        final List<dynamic> page = decoded['users'];
        total = decoded['total'];
        for (final dynamic item in page) {
          if (item is! Map) {
            throw FormatException('The server returned an invalid user.');
          }
          users.add(User.fromJson(Map<String, dynamic>.from(item)));
        }
        if (page.isEmpty && offset < total) {
          throw FormatException('The server returned an incomplete user list.');
        }
        offset += page.length;
      } while (offset < total);
      return users;
    });
  }

  Future<List> close() async {
    if (_baseUri == null) {
      _cookie = null;
      return [0, null];
    }
    final result = await _run(() async {
      final response = await _request('POST', '/signout');
      if (response.statusCode != HttpStatus.noContent) {
        throw ApiException(_errorMessage(response));
      }
      return null;
    });
    if (result[0] == 0) {
      _baseUri = null;
      _cookie = null;
    }
    return result;
  }

  Future<List> _run(Future<dynamic> Function() action) async {
    try {
      return [0, await action()];
    } on ApiException catch (error) {
      return [1, error.message];
    } on SocketException catch (error) {
      return [1, error.message];
    } on HttpException catch (error) {
      return [1, error.message];
    } on TimeoutException catch (error) {
      return [1, error.message];
    } on FormatException catch (error) {
      return [1, error.message];
    }
  }

  Future<_ApiResponse> _request(String method, String path,
      {Map<String, String> queryParameters, Map<String, dynamic> body}) async {
    if (_baseUri == null) {
      throw ApiException('Connect to a server first.');
    }
    final String basePath =
        _baseUri.path.replaceFirst(RegExp(r'/+$'), '');
    final Uri uri = _baseUri.replace(
      path: '$basePath$path',
      queryParameters: queryParameters,
    );
    final HttpClientRequest request = await _client.openUrl(method, uri);
    request.followRedirects = false;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (_cookie != null) {
      request.headers.set(HttpHeaders.cookieHeader, _cookie);
    }
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }

    final HttpClientResponse response = await request.close();
    final List<String> cookies = response.headers[HttpHeaders.setCookieHeader];
    if (cookies != null) {
      for (final cookie in cookies) {
        final value = cookie.split(';').first;
        if (value.startsWith('access_token=') &&
            value.length > 'access_token='.length) {
          _cookie = value;
        }
      }
    }
    return _ApiResponse(
      response.statusCode,
      await response.transform(utf8.decoder).join(),
    );
  }

  String _errorMessage(_ApiResponse response) {
    if (response.body.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['error'] is String) {
          return decoded['error'];
        }
      } on FormatException {
        return 'Request failed (${response.statusCode}).';
      }
    }
    return 'Request failed (${response.statusCode}).';
  }
}

class _ApiResponse {
  final int statusCode;
  final String body;

  _ApiResponse(this.statusCode, this.body);
}

class ApiException implements Exception {
  final String message;

  ApiException(this.message);
}
