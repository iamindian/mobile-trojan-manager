class User {
  final String username;
  final int quota;

  User({this.username, this.quota});

  factory User.fromJson(Map<String, dynamic> json) {
    final dynamic quota = json['quota'];
    return User(
      username: json['username'] as String,
      quota: quota is int ? quota : int.tryParse('$quota') ?? -1,
    );
  }

  static List<User> getUsers() {
    return <User>[
      User(username: 'Darren', quota: 100),
      User(username: 'Felix', quota: 100),
      User(username: 'Deekoo', quota: 100),
    ];
  }
}