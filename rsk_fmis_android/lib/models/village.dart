class Village {
  final int? id;
  final String rskCode;
  final String rskName;
  final String mandal;
  final String gp;
  final String village;
  final bool active;

  const Village({
    this.id,
    required this.rskCode,
    required this.rskName,
    required this.mandal,
    required this.gp,
    required this.village,
    this.active = true,
  });

  String get displayLabel => '$village ($rskCode · $mandal)';

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'rsk_code': rskCode.trim(),
        'rsk_name': rskName.trim(),
        'mandal': mandal.trim(),
        'gp': gp.trim(),
        'village': village.trim(),
        'active': active ? 1 : 0,
      };

  factory Village.fromMap(Map<String, Object?> m) => Village(
        id: m['id'] as int?,
        rskCode: m['rsk_code'] as String,
        rskName: (m['rsk_name'] as String?) ?? (m['rsk_code'] as String),
        mandal: m['mandal'] as String,
        gp: m['gp'] as String,
        village: m['village'] as String,
        active: ((m['active'] as int?) ?? 1) == 1,
      );

  Village copyWith({
    int? id,
    String? rskCode,
    String? rskName,
    String? mandal,
    String? gp,
    String? village,
    bool? active,
  }) =>
      Village(
        id: id ?? this.id,
        rskCode: rskCode ?? this.rskCode,
        rskName: rskName ?? this.rskName,
        mandal: mandal ?? this.mandal,
        gp: gp ?? this.gp,
        village: village ?? this.village,
        active: active ?? this.active,
      );
}
