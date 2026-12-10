import 'dart:async';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConnectionSettings {
  final String serverUrl;
  final String username;
  final String password;

  const ConnectionSettings({
    this.serverUrl = '',
    this.username = '',
    this.password = '',
  });

  bool get isEmpty => serverUrl.isEmpty && username.isEmpty && password.isEmpty;
}

class SettingsStore {
  static const String serverUrlKey = 'rest_api.server_url';
  static const String usernameKey = 'rest_api.username';
  static const String passwordKey = 'rest_api.password';

  Future<List> load() {
    return _run(() async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return ConnectionSettings(
        serverUrl: prefs.getString(serverUrlKey) ?? '',
        username: prefs.getString(usernameKey) ?? '',
        password: prefs.getString(passwordKey) ?? '',
      );
    });
  }

  Future<List> save(ConnectionSettings settings) {
    return _run(() async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await _write(prefs, serverUrlKey, settings.serverUrl);
      await _write(prefs, usernameKey, settings.username);
      await _write(prefs, passwordKey, settings.password);
      return null;
    });
  }

  Future<List> clear() => save(const ConnectionSettings());

  Future<void> _write(SharedPreferences prefs, String key, String value) {
    if (value == null || value.isEmpty) {
      return prefs.remove(key);
    }
    return prefs.setString(key, value);
  }

  Future<List> _run(Future<dynamic> Function() action) async {
    try {
      return [0, await action()];
    } on PlatformException catch (error) {
      return [1, error.message ?? 'Unable to access stored settings.'];
    } on MissingPluginException {
      return [1, 'Stored settings are not available on this platform.'];
    }
  }
}
