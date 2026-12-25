// Gene - Dec, 25, 2026: org invitation model for email/code onboarding with role and optional branch scope
enum OrgInvitationStatus {
  pending('pending'),
  accepted('accepted'),
  revoked('revoked'),
  expired('expired');

  const OrgInvitationStatus(this.wire);
  final String wire;

  static OrgInvitationStatus fromWire(String value) {
    for (final s in OrgInvitationStatus.values) {
      if (s.wire == value) return s;
    }
    return OrgInvitationStatus.pending;
  }
}

class OrgInvitation {
  const OrgInvitation({
    required this.id,
    required this.orgId,
    required this.email,
    required this.role,
    required this.inviteCode,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    this.scopedNodeId,
    this.invitedBy,
    this.acceptedAt,
  });

  final String id;
  final String orgId;
  final String email;
  final String role;
  final String? scopedNodeId;
  final String inviteCode;
  final OrgInvitationStatus status;
  final String? invitedBy;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? acceptedAt;

  bool get isPending => status == OrgInvitationStatus.pending;

  factory OrgInvitation.fromJson(Map<String, dynamic> json) {
    return OrgInvitation(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      email: json['email'] as String,
      role: json['role'] as String? ?? 'cashier',
      scopedNodeId: json['scoped_node_id'] as String?,
      inviteCode: json['invite_code'] as String,
      status: OrgInvitationStatus.fromWire(
        json['status'] as String? ?? 'pending',
      ),
      invitedBy: json['invited_by'] as String?,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      expiresAt:
          DateTime.tryParse(json['expires_at'] as String? ?? '') ??
          DateTime.now().toUtc().add(const Duration(days: 7)),
      acceptedAt: json['accepted_at'] != null
          ? DateTime.tryParse(json['accepted_at'] as String)
          : null,
    );
  }
}
