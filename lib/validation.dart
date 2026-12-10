// Mirrors packages/client/src/hooks/useCheckUsername.js in
// iamindian/trojan-web-manager so the mobile and web clients accept the same
// usernames.
final RegExp usernameRegExp = RegExp(r'^[a-zA-Z0-9@_.]+$');

const String usernameHelperText = 'a-z,A-Z,0-9,@,_,.';

String validateUsername(String value) {
  return usernameRegExp.hasMatch(value ?? '') ? null : usernameHelperText;
}
