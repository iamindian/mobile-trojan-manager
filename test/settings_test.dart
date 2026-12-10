import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel =
      MethodChannel('plugins.flutter.io/shared_preferences');
  Map<String, dynamic> stored;
  List<String> calls;
  SettingsStore store;

  setUp(() {
    stored = {};
    calls = [];
    store = SettingsStore();
    // Reset the SharedPreferences singleton, then back it with an in-memory
    // map so that writes can be verified.
    SharedPreferences.setMockInitialValues({});
    channel.setMockMethodCallHandler((MethodCall call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'getAll':
          return Map<String, dynamic>.from(stored);
        case 'setString':
          stored[call.arguments['key']] = call.arguments['value'];
          return true;
        case 'remove':
          stored.remove(call.arguments['key']);
          return true;
        default:
          throw PlatformException(code: 'unsupported', message: call.method);
      }
    });
  });

  tearDown(() {
    channel.setMockMethodCallHandler(null);
  });

  test('returns empty settings when nothing has been stored', () async {
    final List result = await store.load();
    expect(result[0], 0);
    final ConnectionSettings settings = result[1];
    expect(settings.isEmpty, isTrue);
    expect(settings.serverUrl, '');
    expect(settings.username, '');
    expect(settings.password, '');
  });

  test('stores the REST API connection details for reuse', () async {
    expect(
        await store.save(ConnectionSettings(
          serverUrl: 'https://manager.example.com/api',
          username: 'admin',
          password: 'secret',
        )),
        [0, null]);
    expect(stored, {
      'flutter.${SettingsStore.serverUrlKey}':
          'https://manager.example.com/api',
      'flutter.${SettingsStore.usernameKey}': 'admin',
      'flutter.${SettingsStore.passwordKey}': 'secret',
    });

    final List result = await store.load();
    expect(result[0], 0);
    final ConnectionSettings settings = result[1];
    expect(settings.serverUrl, 'https://manager.example.com/api');
    expect(settings.username, 'admin');
    expect(settings.password, 'secret');
  });

  test('loads previously stored connection details', () async {
    stored['flutter.${SettingsStore.serverUrlKey}'] = 'http://10.0.0.1/api';
    stored['flutter.${SettingsStore.usernameKey}'] = 'root';
    stored['flutter.${SettingsStore.passwordKey}'] = 'pw';

    final List result = await store.load();
    expect(result[0], 0);
    final ConnectionSettings settings = result[1];
    expect(settings.serverUrl, 'http://10.0.0.1/api');
    expect(settings.username, 'root');
    expect(settings.password, 'pw');
  });

  test('removes blank values instead of storing them', () async {
    stored['flutter.${SettingsStore.serverUrlKey}'] = 'http://10.0.0.1/api';
    stored['flutter.${SettingsStore.usernameKey}'] = 'root';
    stored['flutter.${SettingsStore.passwordKey}'] = 'pw';

    expect(
        await store.save(ConnectionSettings(
          serverUrl: 'http://10.0.0.2/api',
          username: 'root',
          password: '',
        )),
        [0, null]);
    expect(stored, {
      'flutter.${SettingsStore.serverUrlKey}': 'http://10.0.0.2/api',
      'flutter.${SettingsStore.usernameKey}': 'root',
    });

    expect(await store.clear(), [0, null]);
    expect(stored, isEmpty);
    final List result = await store.load();
    expect(result[0], 0);
    expect((result[1] as ConnectionSettings).isEmpty, isTrue);
  });

  test('reports platform errors instead of throwing', () async {
    channel.setMockMethodCallHandler((MethodCall call) async {
      throw PlatformException(code: 'io', message: 'storage unavailable');
    });
    expect(await store.load(), [1, 'storage unavailable']);
  });
}
