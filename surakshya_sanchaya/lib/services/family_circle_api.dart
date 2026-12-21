import '../models/family_circle_models.dart';
import 'auth/auth_api_client.dart';
import 'auth/auth_service.dart';

class FamilyCircleApi {
  FamilyCircleApi({AuthApiClient? client}) : _client = client ?? AuthService.instance.apiClient;

  final AuthApiClient _client;

  Future<({List<FamilyContact> members, bool completed})> getCircle() async {
    final body = await _client.getAuthed('/api/family-circle');
    final members = ((body['members'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => FamilyContact.fromJson(e.cast<String, dynamic>()))
        .toList();
    return (members: members, completed: body['familyCircleCompleted'] == true);
  }

  Future<bool> getStatus() async {
    final body = await _client.getAuthed('/api/family-circle/status');
    return body['familyCircleCompleted'] == true;
  }

  Future<List<FamilyInvitation>> getPending() async {
    final body = await _client.getAuthed('/api/family-circle/invitations/pending');
    return ((body['invitations'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => FamilyInvitation.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<List<FamilyInvitation>> getReceived() async {
    final body = await _client.getAuthed('/api/family-circle/invitations/received');
    return ((body['invitations'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => FamilyInvitation.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<({FamilyInvitation invitation, String? code})> sendInvitation({String? email, String? phone}) async {
    final payload = <String, dynamic>{};
    if (email != null && email.isNotEmpty) payload['email'] = email;
    if (phone != null && phone.isNotEmpty) payload['phone'] = phone;
    final body = await _client.postAuthed('/api/family-circle/invitations', payload);
    final inv = FamilyInvitation.fromJson((body['invitation'] as Map).cast<String, dynamic>());
    return (invitation: inv, code: body['code'] as String?);
  }

  Future<void> acceptById(String id) async {
    await _client.postAuthed('/api/family-circle/invitations/$id/accept', {});
  }

  Future<void> rejectById(String id) async {
    await _client.postAuthed('/api/family-circle/invitations/$id/reject', {});
  }

  Future<void> acceptByCode(String code) async {
    await _client.postAuthed('/api/family-circle/invitations/accept', {'code': code});
  }

  Future<void> rejectByCode(String code) async {
    await _client.postAuthed('/api/family-circle/invitations/reject', {'code': code});
  }

  Future<void> cancelInvitation(String id) async {
    await _client.deleteAuthed('/api/family-circle/invitations/$id');
  }

  Future<void> removeMember(String userId) async {
    await _client.deleteAuthed('/api/family-circle/members/$userId');
  }
}
