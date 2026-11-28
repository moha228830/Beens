import 'package:flutter/material.dart';

// The shapes the API answers (see api/openapi.json), read once here so screens never touch raw JSON.
double? _d(dynamic v) => v == null ? null : (v as num).toDouble();
int? _i(dynamic v) => v == null ? null : (v as num).toInt();
DateTime _t(dynamic v) => v == null ? DateTime.now() : DateTime.parse(v as String).toLocal();
String _initial(String s) => s.characters.isEmpty ? 'ن' : s.characters.first;

class User {
  const User({
    required this.id,
    required this.phone,
    required this.name,
    required this.role,
    required this.keeperStatus,
    required this.area,
    this.lat,
    this.lng,
    required this.available,
    required this.yearsExperience,
  });

  final int id;
  final String phone;
  final String name;
  final String role;
  final String keeperStatus;
  final String area;
  final double? lat;
  final double? lng;
  final bool available;
  final int yearsExperience;

  bool get isKeeper => role == 'beekeeper';
  bool get isApprovedKeeper => isKeeper && keeperStatus == 'approved';
  String get initial => _initial(name);

  factory User.fromJson(Map<String, dynamic> j) => User(
        id: j['id'] as int,
        phone: j['phone'] as String,
        name: j['name'] as String,
        role: j['role'] as String,
        keeperStatus: j['keeperStatus'] as String,
        area: j['area'] as String,
        lat: _d(j['lat']),
        lng: _d(j['lng']),
        available: j['available'] == true,
        yearsExperience: _i(j['yearsExperience']) ?? 0,
      );
}

class KeeperInfo {
  const KeeperInfo({required this.id, required this.name, this.phone, required this.yearsExperience});
  final int id;
  final String name;
  final String? phone;
  final int yearsExperience;
  String get initial => _initial(name);

  factory KeeperInfo.fromJson(Map<String, dynamic> j) => KeeperInfo(
        id: j['id'] as int,
        name: j['name'] as String,
        phone: j['phone'] as String?,
        yearsExperience: _i(j['yearsExperience']) ?? 0,
      );
}

class BeeRequest {
  const BeeRequest({
    required this.id,
    required this.type,
    required this.status,
    required this.place,
    this.size,
    required this.area,
    this.address,
    this.lat,
    this.lng,
    this.phone,
    required this.notes,
    required this.urgent,
    this.hives,
    this.spaceM2,
    this.shade,
    this.water,
    this.farFromSpray,
    this.purposes,
    required this.createdAt,
    required this.updatedAt,
    required this.ownerName,
    required this.isMine,
    required this.assignedToMe,
    this.keeper,
    this.distanceKm,
  });

  final int id;
  final String type;
  final String status;
  final String place;
  final String? size;
  final String area;
  final String? address;
  final double? lat;
  final double? lng;
  final String? phone;
  final String notes;
  final bool urgent;
  final int? hives;
  final int? spaceM2;
  final bool? shade;
  final bool? water;
  final bool? farFromSpray;
  final String? purposes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String ownerName;
  final bool isMine;
  final bool assignedToMe;
  final KeeperInfo? keeper;
  final double? distanceKm;

  bool get rescue => type == 'rescue';
  bool get open => status != 'done' && status != 'cancelled';
  int get step => switch (status) { 'pending' => 0, 'accepted' => 1, 'on_the_way' => 2, 'done' => 3, _ => -1 };
  String get title => rescue ? 'نحل في ${place == 'مكان آخر' ? 'مكان محدد' : place}' : 'منحل في $place – ${hives ?? 1} خلايا';

  factory BeeRequest.fromJson(Map<String, dynamic> j) => BeeRequest(
        id: j['id'] as int,
        type: j['type'] as String,
        status: j['status'] as String,
        place: j['place'] as String,
        size: j['size'] as String?,
        area: j['area'] as String,
        address: j['address'] as String?,
        lat: _d(j['lat']),
        lng: _d(j['lng']),
        phone: j['phone'] as String?,
        notes: (j['notes'] as String?) ?? '',
        urgent: j['urgent'] == true,
        hives: _i(j['hives']),
        spaceM2: _i(j['spaceM2']),
        shade: j['shade'] as bool?,
        water: j['water'] as bool?,
        farFromSpray: j['farFromSpray'] as bool?,
        purposes: j['purposes'] as String?,
        createdAt: _t(j['createdAt']),
        updatedAt: _t(j['updatedAt']),
        ownerName: (j['ownerName'] as String?) ?? '',
        isMine: j['isMine'] == true,
        assignedToMe: j['assignedToMe'] == true,
        keeper: j['keeper'] == null ? null : KeeperInfo.fromJson(j['keeper'] as Map<String, dynamic>),
        distanceKm: _d(j['distanceKm']),
      );
}

class SprayAlert {
  const SprayAlert({
    required this.id,
    required this.area,
    required this.location,
    this.lat,
    this.lng,
    required this.sprayDate,
    required this.sprayTime,
    required this.pesticide,
    required this.source,
    required this.level,
    required this.radiusKm,
    required this.protections,
    required this.protected,
    required this.reportedByMe,
    this.distanceKm,
  });

  final int id;
  final String area;
  final String location;
  final double? lat;
  final double? lng;
  final String sprayDate;
  final String sprayTime;
  final String pesticide;
  final String source;
  final String level;
  final double radiusKm;
  final int protections;
  final bool protected;
  final bool reportedByMe;
  final double? distanceKm;

  factory SprayAlert.fromJson(Map<String, dynamic> j) => SprayAlert(
        id: j['id'] as int,
        area: j['area'] as String,
        location: (j['location'] as String?) ?? '',
        lat: _d(j['lat']),
        lng: _d(j['lng']),
        sprayDate: j['sprayDate'] as String,
        sprayTime: j['sprayTime'] as String,
        pesticide: j['pesticide'] as String,
        source: j['source'] as String,
        level: j['level'] as String,
        radiusKm: _d(j['radiusKm']) ?? 1,
        protections: _i(j['protections']) ?? 0,
        protected: j['protected'] == true,
        reportedByMe: j['reportedByMe'] == true,
        distanceKm: _d(j['distanceKm']),
      );
}

class Author {
  const Author({required this.id, required this.name, this.area, required this.verifiedKeeper});
  final int id;
  final String name;
  final String? area;
  final bool verifiedKeeper;
  String get initial => _initial(name);

  factory Author.fromJson(Map<String, dynamic> j) => Author(
        id: j['id'] as int,
        name: j['name'] as String,
        area: j['area'] as String?,
        verifiedKeeper: j['verifiedKeeper'] == true,
      );
}

class Post {
  const Post({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    this.metric,
    this.before,
    this.after,
    required this.createdAt,
    required this.author,
    required this.likes,
    required this.tries,
    required this.comments,
    required this.liked,
    required this.tried,
    required this.isMine,
  });

  final int id;
  final String category;
  final String title;
  final String body;
  final String? metric;
  final String? before;
  final String? after;
  final DateTime createdAt;
  final Author author;
  final int likes;
  final int tries;
  final int comments;
  final bool liked;
  final bool tried;
  final bool isMine;

  bool get triable => category == 'sustainability' || category == 'research';

  factory Post.fromJson(Map<String, dynamic> j) => Post(
        id: j['id'] as int,
        category: j['category'] as String,
        title: j['title'] as String,
        body: (j['body'] as String?) ?? '',
        metric: j['metric'] as String?,
        before: j['before'] as String?,
        after: j['after'] as String?,
        createdAt: _t(j['createdAt']),
        author: Author.fromJson(j['author'] as Map<String, dynamic>),
        likes: _i(j['likes']) ?? 0,
        tries: _i(j['tries']) ?? 0,
        comments: _i(j['comments']) ?? 0,
        liked: j['liked'] == true,
        tried: j['tried'] == true,
        isMine: j['isMine'] == true,
      );
}

class Comment {
  const Comment({required this.id, required this.text, required this.createdAt, required this.author});
  final int id;
  final String text;
  final DateTime createdAt;
  final Author author;

  factory Comment.fromJson(Map<String, dynamic> j) => Comment(
        id: j['id'] as int,
        text: j['text'] as String,
        createdAt: _t(j['createdAt']),
        author: Author.fromJson(j['author'] as Map<String, dynamic>),
      );
}

class AppNotification {
  const AppNotification({required this.id, required this.kind, required this.title, required this.body, this.refId, required this.read, required this.createdAt});
  final int id;
  final String kind;
  final String title;
  final String body;
  final int? refId;
  final bool read;
  final DateTime createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'] as int,
        kind: j['kind'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
        refId: _i(j['refId']),
        read: j['read'] == true,
        createdAt: _t(j['createdAt']),
      );
}

class Keeper {
  const Keeper({required this.id, required this.name, required this.area, required this.available, required this.yearsExperience, required this.rescues, this.distanceKm});
  final int id;
  final String name;
  final String area;
  final bool available;
  final int yearsExperience;
  final int rescues;
  final double? distanceKm;
  String get initial => _initial(name);

  factory Keeper.fromJson(Map<String, dynamic> j) => Keeper(
        id: j['id'] as int,
        name: j['name'] as String,
        area: j['area'] as String,
        available: j['available'] == true,
        yearsExperience: _i(j['yearsExperience']) ?? 0,
        rescues: _i(j['rescues']) ?? 0,
        distanceKm: _d(j['distanceKm']),
      );
}

class HomeData {
  const HomeData({required this.rescued, required this.apiaries, required this.keepersCount, this.nextAlert, required this.alertsCount, required this.keepers, required this.unread});
  final int rescued;
  final int apiaries;
  final int keepersCount;
  final SprayAlert? nextAlert;
  final int alertsCount;
  final List<Keeper> keepers;
  final int unread;

  factory HomeData.fromJson(Map<String, dynamic> j) {
    final s = j['stats'] as Map<String, dynamic>;
    return HomeData(
      rescued: _i(s['rescued']) ?? 0,
      apiaries: _i(s['apiaries']) ?? 0,
      keepersCount: _i(s['keepers']) ?? 0,
      nextAlert: j['nextAlert'] == null ? null : SprayAlert.fromJson(j['nextAlert'] as Map<String, dynamic>),
      alertsCount: _i(j['alertsCount']) ?? 0,
      keepers: ((j['keepers'] as List?) ?? const []).map((e) => Keeper.fromJson(e as Map<String, dynamic>)).toList(),
      unread: _i(j['unread']) ?? 0,
    );
  }
}
