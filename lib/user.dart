class User {
  final int id;
  final String username;
  final int quota;
  final DateTime start;
  final int delta;

  User({this.id, this.username, this.quota, this.start, this.delta});

  factory User.fromJson(Map<String, dynamic> json) {
    final dynamic id = json['id'];
    final dynamic quota = json['quota'];
    final dynamic start = json['start'];
    final dynamic delta = json['delta'];
    return User(
      id: id is int ? id : int.tryParse('$id'),
      username: json['username'] as String,
      quota: quota is int ? quota : int.tryParse('$quota') ?? -1,
      start: start is String ? DateTime.tryParse(start) : null,
      delta: delta is int ? delta : int.tryParse('$delta'),
    );
  }

  /// The subscription expiry, `start` plus `delta` months, or null when the
  /// server did not provide either value.
  DateTime get expiry {
    if (start == null || delta == null) {
      return null;
    }
    final DateTime s = start.toUtc();
    final int months = s.month - 1 + delta;
    final int year = s.year + (months / 12).floor();
    final int month = months - (months / 12).floor() * 12 + 1;
    final int lastDay = DateTime.utc(year, month + 1, 0).day;
    return DateTime.utc(year, month, s.day < lastDay ? s.day : lastDay, s.hour,
        s.minute, s.second, s.millisecond);
  }

  bool get isExpired {
    final DateTime end = expiry;
    return end != null && end.isBefore(DateTime.now());
  }

  static List<User> getUsers() {
    return <User>[
      User(username: 'Darren', quota: 100),
      User(username: 'Felix', quota: 100),
      User(username: 'Deekoo', quota: 100),
    ];
  }
}
