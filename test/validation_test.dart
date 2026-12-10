import 'package:flutter_test/flutter_test.dart';

import '../lib/validation.dart';

void main() {
  group('validateUsername', () {
    test('accepts the same characters as the web client', () {
      for (final String username in [
        'alice',
        'Alice01',
        'a_b',
        'a.b',
        'user@example.com',
        '_.@',
      ]) {
        expect(validateUsername(username), isNull, reason: username);
      }
    });

    test('rejects characters the web client rejects', () {
      for (final String username in [
        '',
        null,
        'a b',
        'a-b',
        'a+b',
        'a/b',
        'a#b',
        '\u5f20\u4e09',
        'a\nb',
      ]) {
        expect(validateUsername(username), usernameHelperText,
            reason: '$username');
      }
    });
  });
}
