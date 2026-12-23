import 'package:flutter/foundation.dart';

import '../models/profile.dart';
import 'api_client.dart';

/// App-wide cache of the signed-in employee.
///
/// Screens listen to this instead of refetching the profile, so the anket
/// completion badge and attendance gating stay consistent everywhere.
class SessionStore extends ChangeNotifier {
  SessionStore._();

  static final SessionStore instance = SessionStore._();

  Profile? _profile;
  bool _mustChangePassword = false;

  Profile? get profile => _profile;
  Employee? get employee => _profile?.employee;
  Completion get completion => _profile?.completion ?? Completion.empty;
  bool get mustChangePassword => _mustChangePassword;

  void setMustChangePassword(bool value) {
    if (_mustChangePassword == value) return;
    _mustChangePassword = value;
    notifyListeners();
  }

  Future<Profile> refresh() async {
    final payload = await ApiClient.instance.get('/api/mobile/profile/me');
    final profile = Profile.fromJson(payload as Map<String, dynamic>);
    _profile = profile;
    notifyListeners();
    return profile;
  }

  /// Adopts a profile payload that another call already fetched.
  void adopt(Map<String, dynamic> payload) {
    _profile = Profile.fromJson(payload);
    notifyListeners();
  }

  void clear() {
    _profile = null;
    _mustChangePassword = false;
    notifyListeners();
  }
}
