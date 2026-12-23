import 'package:burhant/features/profile/anket_section_screen.dart';
import 'package:burhant/features/profile/profile_details_screen.dart';
import 'package:burhant/features/profile/profile_tab.dart';
import 'package:burhant/models/profile.dart';
import 'package:burhant/screens/home_shell.dart';
import 'package:flutter/material.dart';

/// Fake employee from mockups 08–10. Nothing here talks to an API.
Employee employee({String bankAccount = '5012340000'}) => Employee(
  id: 1,
  code: 'E-001',
  lastName: 'Дорж',
  firstName: 'Бат',
  fullName: 'Дорж Бат',
  registerNo: 'УБ95010112',
  phone: '99000000',
  email: 'bat@example.mn',
  address: 'Улаанбаатар',
  gender: 'male',
  birthDate: '1995-01-01',
  photo: '',
  bankName: 'Хаан банк',
  bankAccountNumber: bankAccount,
  departmentName: 'Агуулах',
  positionName: 'Нярав',
  workStartTime: '09:00',
  workEndTime: '18:00',
  dailyWorkHours: 8,
);

AnketEntry _entry(int id, String title, String subtitle, String trailing) =>
    AnketEntry(
      id: id,
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      raw: const {},
    );

final completeProfile = Profile(
  employee: employee(),
  completion: const Completion(
    percent: 92,
    hasValidBankAccount: true,
    canUseAttendance: true,
  ),
  schools: [_entry(1, 'МУИС', 'Нягтлан бодох бүртгэл · Бакалавр', '2013–2017')],
  awards: const [],
  families: [
    _entry(1, 'Дорж Сараа', 'Эх', '99001122'),
    _entry(2, 'Бат Тэмүүлэн', 'Хүү', ''),
  ],
  emergencyContacts: [_entry(1, 'Дорж Сараа', 'Эх', '99001122')],
);

final incompleteProfile = Profile(
  employee: employee(bankAccount: ''),
  completion: const Completion(
    percent: 60,
    hasValidBankAccount: false,
    canUseAttendance: false,
    missing: ['банкны данс', 'боловсрол', 'яаралтай холбоо'],
  ),
  schools: const [],
  awards: const [],
  families: [
    _entry(1, 'Дорж Сараа', 'Эх', '99001122'),
    _entry(2, 'Бат Тэмүүлэн', 'Хүү', ''),
  ],
  emergencyContacts: const [],
);

/// Below the attendance threshold, but the API listed nothing missing.
final fallbackProfile = Profile(
  employee: employee(),
  completion: const Completion(
    percent: 70,
    hasValidBankAccount: true,
    canUseAttendance: false,
  ),
  schools: completeProfile.schools,
  awards: const [],
  families: completeProfile.families,
  emergencyContacts: completeProfile.emergencyContacts,
);

/// Callbacks the profile screen fires, recorded for assertions.
class ProfileTaps {
  final details = <ProfileDetailsKind>[];
  final sections = <String>[];
  final other = <String>[];
}

/// The Профайл tab inside the app shell, fed with fake data.
Widget profileScreen(
  Profile? profile, {
  bool loading = false,
  String? error,
  int unread = 2,
  ProfileTaps? taps,
}) {
  final record = taps ?? ProfileTaps();
  return Scaffold(
    body: ProfileView(
      profile: profile,
      loading: loading,
      error: error,
      uploading: false,
      unread: unread,
      onRefresh: () async {},
      onChangePhoto: () => record.other.add('photo'),
      onOpenDetails: record.details.add,
      onOpenSection: (AnketSectionConfig config) =>
          record.sections.add(config.title),
      onNotifications: () => record.other.add('notifications'),
      onNotes: () => record.other.add('notes'),
      onPeerReview: () => record.other.add('peer'),
      onChangePassword: () => record.other.add('password'),
      onSignOut: () => record.other.add('signout'),
    ),
    bottomNavigationBar: AppNavigationBar(selectedIndex: 2, onSelected: (_) {}),
  );
}
