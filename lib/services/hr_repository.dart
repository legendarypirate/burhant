import '../models/attendance.dart';
import '../models/hr_extras.dart';
import '../models/profile.dart';
import 'api_client.dart';

/// Thin typed wrapper over the `/api/mobile` endpoints.
class HrRepository {
  const HrRepository._();

  static final HrRepository instance = const HrRepository._();

  ApiClient get _api => ApiClient.instance;

  static List<T> _mapList<T>(
    dynamic payload,
    T Function(Map<String, dynamic>) mapper,
  ) {
    final list = payload as List<dynamic>? ?? const [];
    return list
        .map((item) => mapper(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  // ------------------------------------------------------------ attendance

  Future<TodayAttendance> today() async {
    final payload = await _api.get('/api/mobile/attendances/today');
    return TodayAttendance.fromJson(payload as Map<String, dynamic>);
  }

  Future<AttendanceRecord> checkIn({
    required double latitude,
    required double longitude,
  }) async {
    final payload = await _api.post(
      '/api/mobile/attendances/check-in',
      body: {'latitude': latitude, 'longitude': longitude},
    );
    return AttendanceRecord.fromJson(payload as Map<String, dynamic>);
  }

  Future<AttendanceRecord> checkOut({
    required double latitude,
    required double longitude,
  }) async {
    final payload = await _api.post(
      '/api/mobile/attendances/check-out',
      body: {'latitude': latitude, 'longitude': longitude},
    );
    return AttendanceRecord.fromJson(payload as Map<String, dynamic>);
  }

  Future<List<AttendanceRecord>> history({String? month, int? limit}) async {
    final payload = await _api.get(
      '/api/mobile/attendances/history',
      query: {
        'month': ?month,
        if (limit != null) 'limit': '$limit',
      },
    );
    return _mapList(payload, AttendanceRecord.fromJson);
  }

  Future<List<OfficeLocation>> officeLocations() async {
    final payload = await _api.get('/api/mobile/attendances/office-locations');
    return _mapList(payload, OfficeLocation.fromJson);
  }

  // --------------------------------------------------------- leave requests

  Future<List<LeaveRequest>> leaveRequests() async {
    final payload = await _api.get('/api/mobile/leave-requests/me');
    return _mapList(payload, LeaveRequest.fromJson);
  }

  Future<double> previewLeaveHours({
    required String leaveType,
    required String startDate,
    required String endDate,
    DateTime? startAt,
    DateTime? endAt,
  }) async {
    final payload = await _api.post(
      '/api/mobile/leave-requests/preview-hours',
      body: {
        'leaveType': leaveType,
        'startDate': startDate,
        'endDate': endDate,
        if (startAt != null) 'startAt': startAt.toUtc().toIso8601String(),
        if (endAt != null) 'endAt': endAt.toUtc().toIso8601String(),
      },
    );
    return ((payload as Map<String, dynamic>)['totalHours'] as num).toDouble();
  }

  Future<LeaveRequest> createLeaveRequest({
    required String leaveType,
    required String startDate,
    required String endDate,
    required String reason,
    DateTime? startAt,
    DateTime? endAt,
  }) async {
    final payload = await _api.post(
      '/api/mobile/leave-requests',
      body: {
        'leaveType': leaveType,
        'startDate': startDate,
        'endDate': endDate,
        'reason': reason,
        if (startAt != null) 'startAt': startAt.toUtc().toIso8601String(),
        if (endAt != null) 'endAt': endAt.toUtc().toIso8601String(),
      },
    );
    return LeaveRequest.fromJson(payload as Map<String, dynamic>);
  }

  // ---------------------------------------------------- attendance correction

  Future<List<CorrectionRequest>> corrections() async {
    final payload = await _api.get('/api/mobile/attendance-corrections/me');
    return _mapList(payload, CorrectionRequest.fromJson);
  }

  Future<CorrectionRequest> createCorrection({
    required String workDate,
    required String correctionType,
    required String reason,
    DateTime? requestedCheckInAt,
    DateTime? requestedCheckOutAt,
  }) async {
    final payload = await _api.post(
      '/api/mobile/attendance-corrections',
      body: {
        'workDate': workDate,
        'correctionType': correctionType,
        'reason': reason,
        if (requestedCheckInAt != null)
          'requestedCheckInAt': requestedCheckInAt.toUtc().toIso8601String(),
        if (requestedCheckOutAt != null)
          'requestedCheckOutAt': requestedCheckOutAt.toUtc().toIso8601String(),
      },
    );
    return CorrectionRequest.fromJson(payload as Map<String, dynamic>);
  }

  // --------------------------------------------------------------- profile

  Future<Profile> profile() async {
    final payload = await _api.get('/api/mobile/profile/me');
    return Profile.fromJson(payload as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> changes) async {
    final payload = await _api.patch('/api/mobile/profile/me', body: changes);
    return payload as Map<String, dynamic>;
  }

  Future<String> uploadPhoto(String filePath) async {
    final payload = await _api.uploadFile(
      '/api/mobile/profile/me/photo',
      filePath: filePath,
    );
    return '${payload['url']}';
  }

  Future<void> addAnketEntry(String section, Map<String, dynamic> body) =>
      _api.post('/api/mobile/profile/me/$section', body: body);

  Future<void> deleteAnketEntry(String section, int id) =>
      _api.delete('/api/mobile/profile/me/$section/$id');

  // ---------------------------------------------------------- personal notes

  Future<List<PersonalNote>> notes() async {
    final payload = await _api.get('/api/mobile/notes/me');
    return _mapList(payload, PersonalNote.fromJson);
  }

  Future<PersonalNote> createNote({
    required String title,
    String? body,
    String? dueDate,
  }) async {
    final payload = await _api.post(
      '/api/mobile/notes',
      body: {'title': title, 'body': ?body, 'dueDate': ?dueDate},
    );
    return PersonalNote.fromJson(payload as Map<String, dynamic>);
  }

  Future<PersonalNote> setNoteDone(int id, {required bool isDone}) async {
    final payload = await _api.patch(
      '/api/mobile/notes/$id',
      body: {'isDone': isDone},
    );
    return PersonalNote.fromJson(payload as Map<String, dynamic>);
  }

  Future<void> deleteNote(int id) => _api.delete('/api/mobile/notes/$id');

  // ------------------------------------------------------------ peer reviews

  Future<PeerList> peers() async {
    final payload = await _api.get('/api/mobile/peer-reviews/peers');
    return PeerList.fromJson(payload as Map<String, dynamic>);
  }

  Future<PeerReviewSummary> myPeerReviews() async {
    final payload = await _api.get('/api/mobile/peer-reviews/me');
    return PeerReviewSummary.fromJson(payload as Map<String, dynamic>);
  }

  Future<void> ratePeer({
    required int subjectEmployeeId,
    required int score,
    String? comment,
  }) =>
      _api.post(
        '/api/mobile/peer-reviews',
        body: {
          'subjectEmployeeId': subjectEmployeeId,
          'score': score,
          'comment': ?comment,
        },
      );

  Future<void> replyToPeerReview(int id, String reply) =>
      _api.post('/api/mobile/peer-reviews/$id/reply', body: {'reply': reply});

  // ------------------------------------------------------------ notifications

  Future<List<AppNotification>> notifications() async {
    final payload = await _api.get('/api/mobile/notifications');
    return _mapList(payload, AppNotification.fromJson);
  }

  Future<int> unreadNotificationCount() async {
    final payload = await _api.get('/api/mobile/notifications/unread-count');
    return ((payload as Map<String, dynamic>)['count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markNotificationsRead() =>
      _api.post('/api/mobile/notifications/read-all');
}
