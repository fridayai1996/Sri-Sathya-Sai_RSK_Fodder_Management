enum UserRole {
  admin('admin', 'District Admin'),
  mandal('mandal', 'Mandal Verifier'),
  field('field', 'Field / RSK Officer');

  const UserRole(this.code, this.label);
  final String code;
  final String label;

  static UserRole fromCode(String code) {
    return UserRole.values.firstWhere(
      (r) => r.code == code,
      orElse: () => UserRole.field,
    );
  }
}

class FmisUser {
  final int? id;
  final String username;
  final String displayName;
  final String passwordHash;
  final String passwordSalt;
  final UserRole role;
  final String mandal;
  final String rskCode;
  final bool active;

  const FmisUser({
    this.id,
    required this.username,
    required this.displayName,
    required this.passwordHash,
    required this.passwordSalt,
    required this.role,
    this.mandal = '',
    this.rskCode = '',
    this.active = true,
  });

  bool get isAdmin => role == UserRole.admin;
  bool get isMandal => role == UserRole.mandal;
  bool get isField => role == UserRole.field;
  bool get canVerify => isAdmin || isMandal;

  String get scopeLabel {
    if (isAdmin) return 'All Mandals (District)';
    if (isMandal) return 'Mandal: $mandal';
    return 'RSK: $rskCode';
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'username': username,
        'display_name': displayName,
        'password_hash': passwordHash,
        'password_salt': passwordSalt,
        'role': role.code,
        'mandal': mandal,
        'rsk_code': rskCode,
        'active': active ? 1 : 0,
      };

  factory FmisUser.fromMap(Map<String, Object?> m) => FmisUser(
        id: m['id'] as int?,
        username: m['username'] as String,
        displayName: (m['display_name'] as String?) ?? (m['username'] as String),
        passwordHash: m['password_hash'] as String,
        passwordSalt: m['password_salt'] as String,
        role: UserRole.fromCode(m['role'] as String),
        mandal: (m['mandal'] as String?) ?? '',
        rskCode: (m['rsk_code'] as String?) ?? '',
        active: ((m['active'] as int?) ?? 1) == 1,
      );
}
