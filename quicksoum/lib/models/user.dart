class User {
  final String? id;
  final String userId;
  final String nom;
  final String email;
  final String passwordHash;
  final String adresse;
  final String telephone;
  final String numeroRC;
  final String ice;
  final String identifiantFiscal;
  final String rib;
  final String? logoUrl;
  final String? signatureUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  User({
    this.id,
    required this.userId,
    required this.nom,
    required this.email,
    required this.passwordHash,
    required this.adresse,
    required this.telephone,
    required this.numeroRC,
    required this.ice,
    required this.identifiantFiscal,
    required this.rib,
    this.logoUrl,
    this.signatureUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  // Convert User to Map for database insertion
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'nom': nom,
      'email': email,
      'password_hash': passwordHash,
      'adresse': adresse,
      'telephone': telephone,
      'numero_rc': numeroRC,
      'ice': ice,
      'identifiant_fiscal': identifiantFiscal,
      'rib': rib,
      'logo_url': logoUrl,
      'signature_url': signatureUrl,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Create User from Map (database query result)
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id']?.toString(),
      userId: map['user_id'] ?? '',
      nom: map['nom'] ?? '',
      email: map['email'] ?? '',
      passwordHash: map['password_hash'] ?? '',
      adresse: map['adresse'] ?? '',
      telephone: map['telephone'] ?? '',
      numeroRC: map['numero_rc'] ?? '',
      ice: map['ice'] ?? '',
      identifiantFiscal: map['identifiant_fiscal'] ?? '',
      rib: map['rib'] ?? '',
      logoUrl: map['logo_url'],
      signatureUrl: map['signature_url'],
      createdAt: DateTime.parse(
        map['created_at'] ?? DateTime.now().toIso8601String(),
      ),
      updatedAt: DateTime.parse(
        map['updated_at'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  // Create a copy of User with updated fields
  User copyWith({
    String? id,
    String? userId,
    String? nom,
    String? email,
    String? passwordHash,
    String? adresse,
    String? telephone,
    String? numeroRC,
    String? ice,
    String? identifiantFiscal,
    String? rib,
    String? logoUrl,
    String? signatureUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      nom: nom ?? this.nom,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      adresse: adresse ?? this.adresse,
      telephone: telephone ?? this.telephone,
      numeroRC: numeroRC ?? this.numeroRC,
      ice: ice ?? this.ice,
      identifiantFiscal: identifiantFiscal ?? this.identifiantFiscal,
      rib: rib ?? this.rib,
      logoUrl: logoUrl ?? this.logoUrl,
      signatureUrl: signatureUrl ?? this.signatureUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'User{id: $id, userId: $userId, nom: $nom, email: $email}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is User && other.userId == userId && other.email == email;
  }

  @override
  int get hashCode => userId.hashCode ^ email.hashCode;
}
