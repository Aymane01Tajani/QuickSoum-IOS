import '../services/devis_service.dart';

class FactureArticle {
  final String id;
  final String? articleId;
  final String designation;
  final String? description;
  final double quantite;
  final double prixUnitaire;
  final double remisePourcentage;
  final String unite;
  final double montantHT;

  FactureArticle({
    required this.id,
    this.articleId,
    required this.designation,
    this.description,
    required this.quantite,
    required this.prixUnitaire,
    this.remisePourcentage = 0.0,
    this.unite = 'pièce',
    required this.montantHT,
  });

  factory FactureArticle.fromMap(Map<String, dynamic> map) {
    return FactureArticle(
      id: map['id']?.toString() ?? '',
      articleId: map['articleId']?.toString() ?? map['article_id']?.toString(),
      designation: map['designation']?.toString() ?? '',
      description: map['description']?.toString(),
      quantite: double.tryParse((map['quantite'] ?? 0).toString()) ?? 0.0,
      prixUnitaire:
          double.tryParse(
            (map['prixUnitaire'] ?? map['prix_unitaire'] ?? 0).toString(),
          ) ??
          0.0,
      remisePourcentage:
          double.tryParse(
            (map['remisePourcentage'] ?? map['remise_pourcentage'] ?? 0)
                .toString(),
          ) ??
          0.0,
      unite: map['unite']?.toString() ?? 'pièce',
      montantHT:
          double.tryParse(
            (map['montantHT'] ?? map['montant_ht'] ?? 0).toString(),
          ) ??
          0.0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'article_id': articleId,
      'designation': designation,
      'description': description,
      'quantite': quantite,
      'prix_unitaire': prixUnitaire,
      'remise_pourcentage': remisePourcentage,
      'unite': unite,
      'montant_ht': montantHT,
    };
  }

  // Create from Article for conversion
  factory FactureArticle.fromArticle(Article article) {
    return FactureArticle(
      id: article.id,
      articleId: article.id,
      designation: article.designation,
      description: article.description,
      quantite: article.quantite,
      prixUnitaire: article.prixUnitaire,
      remisePourcentage: article.remise ?? 0.0,
      unite: article.unite,
      montantHT: article.montantHT,
    );
  }
}

class Facture {
  final String id;
  final String userId;
  final String numero;
  final String devisId;
  final String? clientId;
  final String clientNom;
  final String? clientEmail;
  final String? clientTelephone;
  final String? clientAdresse;
  final double sousTotal;
  final double tvaTaux;
  final double tvaMontant;
  final double remisePourcentage;
  final double remiseMontant;
  final double totalHT;
  final double totalTTC;
  final String statut;
  final DateTime dateCreation;
  final DateTime? dateEcheance;
  final DateTime? datePaiement;
  final String? notes;
  final List<FactureArticle> articles;

  Facture({
    required this.id,
    required this.userId,
    required this.numero,
    required this.devisId,
    this.clientId,
    required this.clientNom,
    this.clientEmail,
    this.clientTelephone,
    this.clientAdresse,
    required this.sousTotal,
    this.tvaTaux = 20.0,
    required this.tvaMontant,
    this.remisePourcentage = 0.0,
    required this.remiseMontant,
    required this.totalHT,
    required this.totalTTC,
    this.statut = 'En attente',
    required this.dateCreation,
    this.dateEcheance,
    this.datePaiement,
    this.notes,
    this.articles = const [],
  });

  // Calculated properties
  double get finalMontantTTC => totalTTC;

  factory Facture.fromMap(
    Map<String, dynamic> map, {
    List<FactureArticle>? articles,
  }) {
    return Facture(
      id: map['id']?.toString() ?? '',
      userId: map['userId']?.toString() ?? map['user_id']?.toString() ?? '',
      numero: map['numero']?.toString() ?? '',
      devisId: map['devisId']?.toString() ?? map['devis_id']?.toString() ?? '',
      clientId: map['clientId']?.toString() ?? map['client_id']?.toString(),
      clientNom:
          map['clientNom']?.toString() ?? map['client_nom']?.toString() ?? '',
      clientEmail:
          map['clientEmail']?.toString() ?? map['client_email']?.toString(),
      clientTelephone:
          map['clientTelephone']?.toString() ??
          map['client_telephone']?.toString(),
      clientAdresse:
          map['clientAdresse']?.toString() ?? map['client_adresse']?.toString(),
      sousTotal:
          double.tryParse(
            (map['sousTotal'] ?? map['sous_total'] ?? 0).toString(),
          ) ??
          0.0,
      tvaTaux:
          double.tryParse(
            (map['tvaTaux'] ?? map['tva_taux'] ?? 20).toString(),
          ) ??
          20.0,
      tvaMontant:
          double.tryParse(
            (map['tvaMontant'] ?? map['tva_montant'] ?? 0).toString(),
          ) ??
          0.0,
      remisePourcentage:
          double.tryParse(
            (map['remisePourcentage'] ?? map['remise_pourcentage'] ?? 0)
                .toString(),
          ) ??
          0.0,
      remiseMontant:
          double.tryParse(
            (map['remiseMontant'] ?? map['remise_montant'] ?? 0).toString(),
          ) ??
          0.0,
      totalHT:
          double.tryParse(
            (map['totalHT'] ?? map['total_ht'] ?? 0).toString(),
          ) ??
          0.0,
      totalTTC:
          double.tryParse(
            (map['totalTTC'] ?? map['total_ttc'] ?? 0).toString(),
          ) ??
          0.0,
      statut: map['statut']?.toString() ?? 'En attente',
      dateCreation:
          _parseDateTime(map['dateCreation'] ?? map['date_creation']) ??
          DateTime.now(),
      dateEcheance: _parseDateTime(map['dateEcheance'] ?? map['date_echeance']),
      datePaiement: _parseDateTime(map['datePaiement'] ?? map['date_paiement']),
      notes: map['notes']?.toString(),
      articles: articles ?? [],
    );
  }

  // Helper method to safely parse DateTime
  static DateTime? _parseDateTime(dynamic dateValue) {
    if (dateValue == null) return null;
    try {
      if (dateValue is String) {
        return DateTime.parse(dateValue);
      } else if (dateValue is DateTime) {
        return dateValue;
      }
      return null;
    } catch (e) {
      print('Error parsing date: $dateValue, error: $e');
      return null;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'numero': numero,
      'devis_id': devisId,
      'client_id': clientId,
      'client_nom': clientNom,
      'client_email': clientEmail,
      'client_telephone': clientTelephone,
      'client_adresse': clientAdresse,
      'sous_total': sousTotal,
      'tva_taux': tvaTaux,
      'tva_montant': tvaMontant,
      'remise_pourcentage': remisePourcentage,
      'remise_montant': remiseMontant,
      'total_ht': totalHT,
      'total_ttc': totalTTC,
      'statut': statut,
      'date_creation': dateCreation.toIso8601String(),
      'date_echeance': dateEcheance?.toIso8601String(),
      'date_paiement': datePaiement?.toIso8601String(),
      'notes': notes,
    };
  }

  // Create facture from approved devis
  factory Facture.fromDevis(Devis devis, String factureNumero, String userId) {
    // Calculate due date (30 days from creation)
    final dateEcheance = DateTime.now().add(const Duration(days: 30));

    return Facture(
      id: '', // Will be set by database
      userId: userId,
      numero: factureNumero,
      devisId: devis.id,
      clientId: devis.client?.id,
      clientNom: devis.client?.nom ?? 'Client non défini',
      clientEmail: devis.client?.email,
      clientTelephone: devis.client?.telephone,
      clientAdresse: devis.client?.adresse,
      sousTotal: devis.montantHT,
      tvaTaux: (devis.tauxTVA ?? 0.20) * 100, // Convert to percentage
      tvaMontant: devis.finalMontantTVA,
      remisePourcentage: devis.client?.remise.toDouble() ?? 0.0,
      remiseMontant: devis.remiseAmount,
      totalHT: devis.finalMontantHT,
      totalTTC: devis.finalMontantTTC,
      statut: 'En attente',
      dateCreation: DateTime.now(),
      dateEcheance: dateEcheance,
      notes:
          devis.notes?.replaceAll(
            'Devis généré automatiquement',
            'Facture générée automatiquement',
          ) ??
          'Facture générée automatiquement',
      articles:
          devis.articles
              .map((article) => FactureArticle.fromArticle(article))
              .toList(),
    );
  }

  // Create facture from approved devis with custom due date
  factory Facture.fromDevisWithDueDate(
    Devis devis,
    String factureNumero,
    String userId,
    DateTime customDueDate,
  ) {
    return Facture(
      id: '', // Will be set by database
      userId: userId,
      numero: factureNumero,
      devisId: devis.id,
      clientId: devis.client?.id,
      clientNom: devis.client?.nom ?? 'Client non défini',
      clientEmail: devis.client?.email,
      clientTelephone: devis.client?.telephone,
      clientAdresse: devis.client?.adresse,
      sousTotal: devis.montantHT,
      tvaTaux: (devis.tauxTVA ?? 0.20) * 100, // Convert to percentage
      tvaMontant: devis.finalMontantTVA,
      remisePourcentage: devis.client?.remise.toDouble() ?? 0.0,
      remiseMontant: devis.remiseAmount,
      totalHT: devis.finalMontantHT,
      totalTTC: devis.finalMontantTTC,
      statut: 'En attente',
      dateCreation: DateTime.now(),
      dateEcheance: customDueDate, // Use the custom due date
      notes:
          devis.notes?.replaceAll(
            'Devis généré automatiquement',
            'Facture générée automatiquement',
          ) ??
          'Facture générée automatiquement',
      articles:
          devis.articles
              .map((article) => FactureArticle.fromArticle(article))
              .toList(),
    );
  }

  // Copy with modifications
  Facture copyWith({
    String? id,
    String? userId,
    String? numero,
    String? devisId,
    String? clientId,
    String? clientNom,
    String? clientEmail,
    String? clientTelephone,
    String? clientAdresse,
    double? sousTotal,
    double? tvaTaux,
    double? tvaMontant,
    double? remisePourcentage,
    double? remiseMontant,
    double? totalHT,
    double? totalTTC,
    String? statut,
    DateTime? dateCreation,
    DateTime? dateEcheance,
    DateTime? datePaiement,
    String? notes,
    List<FactureArticle>? articles,
  }) {
    return Facture(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      numero: numero ?? this.numero,
      devisId: devisId ?? this.devisId,
      clientId: clientId ?? this.clientId,
      clientNom: clientNom ?? this.clientNom,
      clientEmail: clientEmail ?? this.clientEmail,
      clientTelephone: clientTelephone ?? this.clientTelephone,
      clientAdresse: clientAdresse ?? this.clientAdresse,
      sousTotal: sousTotal ?? this.sousTotal,
      tvaTaux: tvaTaux ?? this.tvaTaux,
      tvaMontant: tvaMontant ?? this.tvaMontant,
      remisePourcentage: remisePourcentage ?? this.remisePourcentage,
      remiseMontant: remiseMontant ?? this.remiseMontant,
      totalHT: totalHT ?? this.totalHT,
      totalTTC: totalTTC ?? this.totalTTC,
      statut: statut ?? this.statut,
      dateCreation: dateCreation ?? this.dateCreation,
      dateEcheance: dateEcheance ?? this.dateEcheance,
      datePaiement: datePaiement ?? this.datePaiement,
      notes: notes ?? this.notes,
      articles: articles ?? this.articles,
    );
  }
}
