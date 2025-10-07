class Client {
  final int? id;
  final String userId;
  final String nom;
  final String? email;
  final String? telephone;
  final int? remise;
  final String? adresse;
  final String? numeroRC;
  final String? ice;
  final String? identifiantFiscal;
  final DateTime createdAt;
  final DateTime updatedAt;

  Client({
    this.id,
    required this.userId,
    required this.nom,
    this.email,
    this.telephone,
    this.remise,
    this.adresse,
    this.numeroRC,
    this.ice,
    this.identifiantFiscal,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  // Convert to Map for database operations
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'nom': nom,
      'email': email,
      'telephone': telephone,
      'remise': remise,
      'adresse': adresse,
      'numero_rc': numeroRC,
      'ice': ice,
      'identifiant_fiscal': identifiantFiscal,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Create from Map (database result)
  factory Client.fromMap(Map<String, dynamic> map) {
    return Client(
      id: map['id'],
      userId: map['user_id'],
      nom: map['nom'],
      email: map['email'],
      telephone: map['telephone'],
      remise: map['remise'],
      adresse: map['adresse'],
      numeroRC: map['numero_rc'],
      ice: map['ice'],
      identifiantFiscal: map['identifiant_fiscal'],
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }

  // JSON serialization (for API or storage)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'nom': nom,
      'email': email,
      'telephone': telephone,
      'remise': remise,
      'adresse': adresse,
      'numeroRC': numeroRC,
      'ice': ice,
      'identifiantFiscal': identifiantFiscal,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory Client.fromJson(Map<String, dynamic> json) {
    return Client(
      id: json['id'],
      userId: json['userId'],
      nom: json['nom'],
      email: json['email'],
      telephone: json['telephone'],
      remise: json['remise'],
      adresse: json['adresse'],
      numeroRC: json['numeroRC'],
      ice: json['ice'],
      identifiantFiscal: json['identifiantFiscal'],
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  // Create a copy with modified fields
  Client copyWith({
    int? id,
    String? userId,
    String? nom,
    String? email,
    String? telephone,
    int? remise,
    String? adresse,
    String? numeroRC,
    String? ice,
    String? identifiantFiscal,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Client(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      nom: nom ?? this.nom,
      email: email ?? this.email,
      telephone: telephone ?? this.telephone,
      remise: remise ?? this.remise,
      adresse: adresse ?? this.adresse,
      numeroRC: numeroRC ?? this.numeroRC,
      ice: ice ?? this.ice,
      identifiantFiscal: identifiantFiscal ?? this.identifiantFiscal,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'Client{id: $id, nom: $nom, email: $email, telephone: $telephone remise: $remise}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Client &&
        other.id == id &&
        other.userId == userId &&
        other.nom == nom &&
        other.email == email;
  }

  @override
  int get hashCode {
    return id.hashCode ^ userId.hashCode ^ nom.hashCode ^ email.hashCode;
  }
}
