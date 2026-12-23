int? _asInt(dynamic value) =>
    value == null ? null : (value is num ? value.toInt() : int.tryParse('$value'));

String _asString(dynamic value) => value == null ? '' : '$value';

DateTime? _asInstant(dynamic value) =>
    value == null ? null : DateTime.tryParse('$value');

/// A private to-do the employee keeps in the app.
class PersonalNote {
  const PersonalNote({
    required this.id,
    required this.title,
    required this.body,
    required this.dueDate,
    required this.isDone,
    required this.createdAt,
  });

  factory PersonalNote.fromJson(Map<String, dynamic> json) {
    return PersonalNote(
      id: _asInt(json['id']) ?? 0,
      title: _asString(json['title']),
      body: _asString(json['body']),
      dueDate: json['dueDate'] == null ? null : _asString(json['dueDate']),
      isDone: json['isDone'] == true,
      createdAt: _asInstant(json['createdAt']),
    );
  }

  final int id;
  final String title;
  final String body;
  final String? dueDate;
  final bool isDone;
  final DateTime? createdAt;
}

/// A colleague the employee may rate today.
class Peer {
  const Peer({
    required this.id,
    required this.fullName,
    required this.photo,
    required this.positionName,
    required this.reviewedToday,
  });

  factory Peer.fromJson(Map<String, dynamic> json) {
    return Peer(
      id: _asInt(json['id']) ?? 0,
      fullName: _asString(json['fullName']),
      photo: _asString(json['photo']),
      positionName: _asString(json['positionName']),
      reviewedToday: json['reviewedToday'] == true,
    );
  }

  final int id;
  final String fullName;
  final String photo;
  final String positionName;
  final bool reviewedToday;

  String get initials {
    final parts = fullName.split(' ').where((part) => part.isNotEmpty);
    if (parts.isEmpty) return '?';
    return parts.take(2).map((part) => part[0]).join().toUpperCase();
  }
}

class PeerList {
  const PeerList({required this.reviewDate, required this.peers});

  factory PeerList.fromJson(Map<String, dynamic> json) {
    final list = json['peers'] as List<dynamic>? ?? const [];
    return PeerList(
      reviewDate: _asString(json['reviewDate']),
      peers: list
          .map((item) => Peer.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  final String reviewDate;
  final List<Peer> peers;
}

class PeerReview {
  const PeerReview({
    required this.id,
    required this.reviewDate,
    required this.score,
    required this.comment,
    required this.reply,
    required this.subjectName,
  });

  factory PeerReview.fromJson(Map<String, dynamic> json) {
    return PeerReview(
      id: _asInt(json['id']) ?? 0,
      reviewDate: _asString(json['reviewDate']),
      score: _asInt(json['score']) ?? 0,
      comment: _asString(json['comment']),
      reply: _asString(json['reply']),
      subjectName: _asString(json['subject']?['fullName']),
    );
  }

  final int id;
  final String reviewDate;
  final int score;
  final String comment;
  final String reply;

  /// Empty on received reviews — reviewers stay anonymous.
  final String subjectName;
}

class PeerReviewSummary {
  const PeerReviewSummary({
    required this.averageScore,
    required this.received,
    required this.given,
  });

  factory PeerReviewSummary.fromJson(Map<String, dynamic> json) {
    List<PeerReview> parse(String key) {
      final list = json[key] as List<dynamic>? ?? const [];
      return list
          .map((item) => PeerReview.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
    }

    return PeerReviewSummary(
      averageScore: (json['averageScore'] as num?)?.toDouble(),
      received: parse('received'),
      given: parse('given'),
    );
  }

  final double? averageScore;
  final List<PeerReview> received;
  final List<PeerReview> given;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.readAt,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: _asInt(json['id']) ?? 0,
      type: _asString(json['type']),
      title: _asString(json['title']),
      body: _asString(json['body']),
      readAt: _asInstant(json['readAt']),
      createdAt: _asInstant(json['createdAt']),
    );
  }

  final int id;
  final String type;
  final String title;
  final String body;
  final DateTime? readAt;
  final DateTime? createdAt;

  bool get isUnread => readAt == null;
}
