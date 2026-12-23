int? _asInt(dynamic value) =>
    value == null ? null : (value is num ? value.toInt() : int.tryParse('$value'));

double _asDouble(dynamic value, [double fallback = 0]) =>
    value == null ? fallback : (value as num).toDouble();

String _asString(dynamic value) => value == null ? '' : '$value';

class Employee {
  Employee({
    required this.id,
    required this.code,
    required this.lastName,
    required this.firstName,
    required this.fullName,
    required this.registerNo,
    required this.phone,
    required this.email,
    required this.address,
    required this.gender,
    required this.birthDate,
    required this.photo,
    required this.bankName,
    required this.bankAccountNumber,
    required this.departmentName,
    required this.positionName,
    required this.workStartTime,
    required this.workEndTime,
    required this.dailyWorkHours,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: _asInt(json['id']) ?? 0,
      code: _asString(json['code']),
      lastName: _asString(json['lastName']),
      firstName: _asString(json['firstName']),
      fullName: _asString(json['fullName']),
      registerNo: _asString(json['registerNo']),
      phone: _asString(json['phone']),
      email: _asString(json['email']),
      address: _asString(json['address']),
      gender: _asString(json['gender']),
      birthDate: json['birthDate'] == null ? null : _asString(json['birthDate']),
      photo: _asString(json['photo']),
      bankName: _asString(json['bankName']),
      bankAccountNumber: _asString(json['bankAccountNumber']),
      departmentName: _asString(json['department']?['name']),
      positionName: _asString(json['position']?['name']),
      workStartTime: _asString(json['workStartTime']),
      workEndTime: _asString(json['workEndTime']),
      dailyWorkHours: _asDouble(json['dailyWorkHours'], 8),
    );
  }

  final int id;
  final String code;
  final String lastName;
  final String firstName;
  final String fullName;
  final String registerNo;
  final String phone;
  final String email;
  final String address;
  final String gender;
  final String? birthDate;
  final String photo;
  final String bankName;
  final String bankAccountNumber;
  final String departmentName;
  final String positionName;
  final String workStartTime;
  final String workEndTime;
  final double dailyWorkHours;

  String get initials {
    final first = firstName.isNotEmpty ? firstName[0] : '';
    final last = lastName.isNotEmpty ? lastName[0] : '';
    final value = '$last$first'.trim();
    return value.isEmpty ? '?' : value.toUpperCase();
  }
}

class Completion {
  const Completion({
    required this.percent,
    required this.hasValidBankAccount,
    required this.canUseAttendance,
    this.missing = const [],
  });

  factory Completion.fromJson(Map<String, dynamic> json) {
    return Completion(
      percent: _asInt(json['percent']) ?? 0,
      hasValidBankAccount: json['hasValidBankAccount'] == true,
      canUseAttendance: json['canUseAttendance'] == true,
      missing: (json['missing'] as List<dynamic>?)
              ?.map((item) => item.toString())
              .toList() ??
          const [],
    );
  }

  static const empty = Completion(
    percent: 0,
    hasValidBankAccount: false,
    canUseAttendance: false,
  );

  final int percent;
  final bool hasValidBankAccount;
  final bool canUseAttendance;
  final List<String> missing;
}

/// One row of an anket sub-section, normalised so a single widget can render
/// education, awards, family and emergency contacts alike.
class AnketEntry {
  const AnketEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.raw,
  });

  final int id;
  final String title;
  final String subtitle;
  final String trailing;
  final Map<String, dynamic> raw;

  static AnketEntry school(Map<String, dynamic> json) {
    final years = [json['startYear'], json['endYear']]
        .where((value) => value != null)
        .join('–');
    return AnketEntry(
      id: _asInt(json['id']) ?? 0,
      title: _asString(json['name']),
      subtitle: [json['profession'], json['degree']]
          .where((value) => value != null && '$value'.isNotEmpty)
          .join(' · '),
      trailing: years,
      raw: json,
    );
  }

  static AnketEntry award(Map<String, dynamic> json) => AnketEntry(
        id: _asInt(json['id']) ?? 0,
        title: _asString(json['name']),
        subtitle: _asString(json['type']),
        trailing: _asString(json['awardedAt']),
        raw: json,
      );

  static AnketEntry family(Map<String, dynamic> json) => AnketEntry(
        id: _asInt(json['id']) ?? 0,
        title: _asString(json['fullName']),
        subtitle: _asString(json['relationType']),
        trailing: _asString(json['phone']),
        raw: json,
      );

  static AnketEntry contact(Map<String, dynamic> json) => AnketEntry(
        id: _asInt(json['id']) ?? 0,
        title: _asString(json['fullName']),
        subtitle: _asString(json['relationType']),
        trailing: _asString(json['phone']),
        raw: json,
      );
}

class Profile {
  Profile({
    required this.employee,
    required this.completion,
    required this.schools,
    required this.awards,
    required this.families,
    required this.emergencyContacts,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    List<AnketEntry> parse(
      String key,
      AnketEntry Function(Map<String, dynamic>) mapper,
    ) {
      final list = json[key] as List<dynamic>? ?? const [];
      return list
          .map((item) => mapper(item as Map<String, dynamic>))
          .toList(growable: false);
    }

    return Profile(
      employee: Employee.fromJson(json['employee'] as Map<String, dynamic>),
      completion: Completion.fromJson(
        json['completion'] as Map<String, dynamic>? ?? const {},
      ),
      schools: parse('schools', AnketEntry.school),
      awards: parse('awards', AnketEntry.award),
      families: parse('families', AnketEntry.family),
      emergencyContacts: parse('emergencyContacts', AnketEntry.contact),
    );
  }

  final Employee employee;
  final Completion completion;
  final List<AnketEntry> schools;
  final List<AnketEntry> awards;
  final List<AnketEntry> families;
  final List<AnketEntry> emergencyContacts;
}
