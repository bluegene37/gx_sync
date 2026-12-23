/// Organization membership record mapping a user to a role and optional node scope.
class OrgMember {
  const OrgMember({
    required this.orgId,
    required this.userId,
    required this.role,
    this.scopedNodeId,
    this.displayLabel,
  });

  final String orgId;
  final String userId;
  final String role;
  final String? scopedNodeId;
  final String? displayLabel;

  static const supportedRoles = [
    'owner',
    'admin',
    'warehouse_manager',
    'location_manager',
    'cashier',
  ];

  factory OrgMember.fromJson(Map<String, dynamic> json) {
    final userId = json['user_id'] as String;
    return OrgMember(
      orgId: json['org_id'] as String,
      userId: userId,
      role: json['role'] as String? ?? 'cashier',
      scopedNodeId: json['scoped_node_id'] as String?,
      displayLabel:
          json['display_label'] as String? ??
          'User ${userId.length > 8 ? userId.substring(0, 8) : userId}',
    );
  }
}
