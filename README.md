# mobile-trojan-manager
A flutter mobile application for trojan server user management

Connect to the Trojan Web Manager server using its base URL (including any API
prefix, such as `https://manager.example.com/api`) and administrator credentials.
The app uses the server's REST API; it does not connect directly to MySQL.
After a successful connection the server URL and administrator credentials are
stored on the device and filled in automatically the next time the app starts.

Tap a user in the user list to open its detail page, where you can renew the
subscription by a number of months or reset the user's numeric password, as in
the web manager.

![1](./screens/1.jpeg)

![2](./screens/2.jpeg)

![3](./screens/3.jpeg)
