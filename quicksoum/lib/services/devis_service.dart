import 'package:flutter/foundation.dart';
import 'database_helper.dart';

// Models for Devis
class Client {
  final String id;
  final String nom;
  final String email;
  final String telephone;
  final String adresse;
  final String? numeroRC;
  final String? ice;
  final String? identifiantFiscal;
  final int remise; // Remise percentage (0-100)

  Client({
    required this.id,
    required this.nom,
    required this.email,
    required this.telephone,
    required this.adresse,
    this.numeroRC,
    this.ice,
    this.identifiantFiscal,
    this.remise = 0,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nom': nom,
      'email': email,
      'telephone': telephone,
      'adresse': adresse,
      'numeroRC': numeroRC,
      'ice': ice,
      'identifiantFiscal': identifiantFiscal,
      'remise': remise,
    };
  }

  factory Client.fromJson(Map<String, dynamic> json) {
    return Client(
      id: json['id'],
      nom: json['nom'],
      email: json['email'],
      telephone: json['telephone'],
      adresse: json['adresse'],
      numeroRC: json['numeroRC'],
      ice: json['ice'],
      identifiantFiscal: json['identifiantFiscal'],
      remise: json['remise'] ?? 0,
    );
  }
}

class Article {
  final String id;
  final String designation;
  final String description;
  final double quantite;
  final double prixUnitaire;
  final double? remise;
  final String unite;

  Article({
    required this.id,
    required this.designation,
    required this.description,
    required this.quantite,
    required this.prixUnitaire,
    this.remise,
    required this.unite,
  });

  double get montantHT => quantite * prixUnitaire * (1 - (remise ?? 0) / 100);

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'designation': designation,
      'description': description,
      'quantite': quantite,
      'prixUnitaire': prixUnitaire,
      'remise': remise,
      'unite': unite,
    };
  }

  factory Article.fromJson(Map<String, dynamic> json) {
    return Article(
      id: json['id'],
      designation: json['designation'],
      description: json['description'],
      quantite: json['quantite'].toDouble(),
      prixUnitaire: json['prixUnitaire'].toDouble(),
      remise: json['remise']?.toDouble(),
      unite: json['unite'],
    );
  }
}

class Devis {
  final String id;
  final String numero;
  final DateTime dateCreation;
  final DateTime? dateValidite;
  final Client? client;
  final List<Article> articles;
  final String statut;
  final String? notes;
  final double? tauxTVA;

  Devis({
    required this.id,
    required this.numero,
    required this.dateCreation,
    this.dateValidite,
    this.client,
    required this.articles,
    required this.statut,
    this.notes,
    this.tauxTVA,
  });

  double get montantHT =>
      articles.fold(0, (sum, article) => sum + article.montantHT);
  double get montantTVA => montantHT * (tauxTVA ?? 0.20);
  double get montantTTC => montantHT + montantTVA;

  // Calculate remise amount
  double get remiseAmount {
    if (client == null || client!.remise == 0) return 0;
    double remisePercentage = client!.remise / 100.0;
    return montantHT * remisePercentage;
  }

  // Calculate HT after remise
  double get montantHTAfterRemise => montantHT - remiseAmount;

  // Calculate TVA after remise
  double get montantTVAAfterRemise => montantHTAfterRemise * (tauxTVA ?? 0.20);

  // Calculate TTC after remise
  double get montantTTCAfterRemise =>
      montantHTAfterRemise + montantTVAAfterRemise;

  // Use these for final calculations (with remise applied if applicable)
  double get finalMontantHT =>
      client?.remise != null && client!.remise > 0
          ? montantHTAfterRemise
          : montantHT;
  double get finalMontantTVA =>
      client?.remise != null && client!.remise > 0
          ? montantTVAAfterRemise
          : montantTVA;
  double get finalMontantTTC =>
      client?.remise != null && client!.remise > 0
          ? montantTTCAfterRemise
          : montantTTC;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'numero': numero,
      'dateCreation': dateCreation.toIso8601String(),
      'dateValidite': dateValidite?.toIso8601String(),
      'client': client?.toJson(),
      'articles': articles.map((a) => a.toJson()).toList(),
      'statut': statut,
      'notes': notes,
      'tauxTVA': tauxTVA,
    };
  }

  factory Devis.fromJson(Map<String, dynamic> json) {
    return Devis(
      id: json['id'],
      numero: json['numero'],
      dateCreation: DateTime.parse(json['dateCreation']),
      dateValidite:
          json['dateValidite'] != null
              ? DateTime.parse(json['dateValidite'])
              : null,
      client: json['client'] != null ? Client.fromJson(json['client']) : null,
      articles:
          (json['articles'] as List?)
              ?.map((a) => Article.fromJson(a))
              .toList() ??
          [],
      statut: json['statut'],
      notes: json['notes'],
      tauxTVA: json['tauxTVA']?.toDouble(),
    );
  }
}

enum DevisStep { client, articles, settings, review }

class DevisService extends ChangeNotifier {
  // Current devis being created
  Devis? _currentDevis;
  Client? _currentClient;
  List<Article> _currentArticles = [];
  DevisStep _currentStep = DevisStep.client;

  // Devis settings
  double? _tauxTVA = 0.20; // Default 20% but can be changed
  DateTime? _dateValidite; // User-defined validity date

  // Saved devis list (in memory for now)
  final List<Devis> _savedDevis = [];

  // Getters
  Devis? get currentDevis => _currentDevis;
  Client? get currentClient => _currentClient;
  List<Article> get currentArticles => List.unmodifiable(_currentArticles);
  DevisStep get currentStep => _currentStep;
  double? get tauxTVA => _tauxTVA;
  DateTime? get dateValidite => _dateValidite;
  List<Devis> get savedDevis => List.unmodifiable(_savedDevis);

  // Progress calculation
  double get progress {
    switch (_currentStep) {
      case DevisStep.client:
        return _currentClient != null ? 0.33 : 0.0;
      case DevisStep.articles:
        return _currentArticles.isNotEmpty ? 0.66 : 0.33;
      case DevisStep.settings:
        return 0.90;
      case DevisStep.review:
        return 1.0;
    }
  }

  String get progressText {
    switch (_currentStep) {
      case DevisStep.client:
        return _currentClient != null
            ? 'Client ajouté - Passez aux articles'
            : 'Ajoutez les informations du client';
      case DevisStep.articles:
        return _currentArticles.isNotEmpty
            ? 'Articles ajoutés - Configurez le devis'
            : 'Ajoutez des articles au devis';
      case DevisStep.settings:
        return 'Configurez la TVA et la validité';
      case DevisStep.review:
        return 'Devis prêt à être généré';
    }
  }

  // Initialize new devis
  void startNewDevis() {
    _currentDevis = null;
    _currentClient = null;
    _currentArticles.clear();
    _currentStep = DevisStep.client;
    _tauxTVA = 0.20; // Reset to default 20%
    _dateValidite = null; // Reset validity date
    notifyListeners();
  }

  // Set client
  void setClient(Client client) {
    _currentClient = client;
    if (_currentStep == DevisStep.client) {
      _currentStep = DevisStep.articles;
    }
    notifyListeners();
  }

  // Update client
  void updateClient(Client client) {
    _currentClient = client;
    notifyListeners();
  }

  // Add article
  void addArticle(Article article) {
    _currentArticles.add(article);
    notifyListeners();
  }

  // Update article
  void updateArticle(int index, Article article) {
    if (index >= 0 && index < _currentArticles.length) {
      _currentArticles[index] = article;
      notifyListeners();
    }
  }

  // Remove article
  void removeArticle(int index) {
    if (index >= 0 && index < _currentArticles.length) {
      _currentArticles.removeAt(index);
      notifyListeners();
    }
  }

  // Navigate between steps
  void goToStep(DevisStep step) {
    _currentStep = step;
    notifyListeners();
  }

  void nextStep() {
    switch (_currentStep) {
      case DevisStep.client:
        if (_currentClient != null) {
          _currentStep = DevisStep.articles;
        }
        break;
      case DevisStep.articles:
        if (_currentArticles.isNotEmpty) {
          _currentStep = DevisStep.settings;
        }
        break;
      case DevisStep.settings:
        _currentStep = DevisStep.review;
        break;
      case DevisStep.review:
        // Already at final step
        break;
    }
    notifyListeners();
  }

  void previousStep() {
    switch (_currentStep) {
      case DevisStep.client:
        // Already at first step
        break;
      case DevisStep.articles:
        _currentStep = DevisStep.client;
        break;
      case DevisStep.settings:
        _currentStep = DevisStep.articles;
        break;
      case DevisStep.review:
        _currentStep = DevisStep.settings;
        break;
    }
    notifyListeners();
  }

  // Settings methods
  void setTauxTVA(double? taux) {
    _tauxTVA = taux;
    notifyListeners();
  }

  void setDateValidite(DateTime? date) {
    _dateValidite = date;
    notifyListeners();
  }

  // Validation for settings step
  bool get canProceedFromSettings => true; // Settings are optional

  // Save devis
  Future<String> saveDevis({required String userId, String? notes}) async {
    if (_currentClient == null || _currentArticles.isEmpty) {
      throw Exception('Client et articles requis pour sauvegarder le devis');
    }

    final DatabaseHelper dbHelper = DatabaseHelper.instance;

    // Get next devis number from database
    final String numero = await dbHelper.getNextDevisNumber(userId);
    final DateTime now = DateTime.now();
    final DateTime validityDate =
        _dateValidite ?? now.add(const Duration(days: 30));

    // Calculate amounts
    final double montantHT = calculateMontantHT();
    final double remiseAmount = calculateRemiseAmount();
    final double montantHTAfterRemise = calculateMontantHTAfterRemise();
    final double montantTVA = calculateMontantTVAAfterRemise();
    final double montantTTC = calculateMontantTTCAfterRemise();

    // Prepare devis data for database
    final Map<String, dynamic> devisData = {
      'user_id': userId,
      'numero': numero,
      'client_id':
          _currentClient!.id.isNotEmpty
              ? int.tryParse(_currentClient!.id)
              : null,
      'client_nom': _currentClient!.nom,
      'client_email': _currentClient!.email,
      'client_telephone': _currentClient!.telephone,
      'client_adresse': _currentClient!.adresse,
      'sous_total': montantHT,
      'tva_taux': (_tauxTVA ?? 0.0) * 100, // Store as percentage
      'tva_montant': montantTVA,
      'remise_pourcentage': _currentClient!.remise.toDouble(),
      'remise_montant': remiseAmount,
      'total_ht': montantHTAfterRemise,
      'total_ttc': montantTTC,
      'statut': 'En attente',
      'date_creation': now.toIso8601String(),
      'date_validite': validityDate.toIso8601String(),
      'notes': notes,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    };

    // Prepare articles data for database
    final List<Map<String, dynamic>> articlesData =
        _currentArticles.map((article) {
          return {
            'article_id':
                article.id.isNotEmpty ? int.tryParse(article.id) : null,
            'designation': article.designation,
            'description': article.description,
            'quantite': article.quantite,
            'prix_unitaire': article.prixUnitaire,
            'remise_pourcentage': article.remise ?? 0.0,
            'unite': article.unite,
            'montant_ht': article.montantHT,
            'created_at': now.toIso8601String(),
          };
        }).toList();

    try {
      // Save to database
      final int dbDevisId = await dbHelper.insertDevis(devisData, articlesData);

      // Create Devis object for in-memory storage
      final devis = Devis(
        id: dbDevisId.toString(),
        numero: numero,
        dateCreation: now,
        dateValidite: validityDate,
        client: _currentClient,
        articles: List.from(_currentArticles),
        statut: 'En attente',
        notes: notes,
        tauxTVA: tauxTVA ?? 0.20,
      );

      _savedDevis.add(devis);
      _currentDevis = devis;

      notifyListeners();

      return dbDevisId.toString();
    } catch (e) {
      throw Exception('Erreur lors de la sauvegarde: $e');
    }
  }

  // Generate PDF (placeholder)
  Future<void> generatePDF(String devisId) async {
    // TODO: Implement PDF generation
    await Future.delayed(const Duration(seconds: 2));
  }

  // Calculate totals
  double calculateMontantHT() {
    return _currentArticles.fold(0, (sum, article) => sum + article.montantHT);
  }

  double calculateMontantTVA() {
    final taux = _tauxTVA ?? 0.0; // Use 0% if null
    return calculateMontantHT() * taux;
  }

  double calculateMontantTTC() {
    return calculateMontantHT() + calculateMontantTVA();
  }

  // Calculate discount amount
  double calculateRemiseAmount() {
    if (_currentClient == null) return 0;
    double remisePercentage = _currentClient!.remise / 100.0;
    return calculateMontantHT() * remisePercentage;
  }

  // Calculate HT after discount
  double calculateMontantHTAfterRemise() {
    return calculateMontantHT() - calculateRemiseAmount();
  }

  // Calculate TVA after discount
  double calculateMontantTVAAfterRemise() {
    final taux = _tauxTVA ?? 0.0; // Use 0% if null
    return calculateMontantHTAfterRemise() * taux;
  }

  // Calculate TTC after discount
  double calculateMontantTTCAfterRemise() {
    return calculateMontantHTAfterRemise() + calculateMontantTVAAfterRemise();
  }

  // Clear current devis
  void clearCurrentDevis() {
    _currentDevis = null;
    _currentClient = null;
    _currentArticles.clear();
    _currentStep = DevisStep.client;
    notifyListeners();
  }

  // Load devis from database
  Future<void> loadDevisFromDatabase(String userId) async {
    final DatabaseHelper dbHelper = DatabaseHelper.instance;

    try {
      // Get all devis for user
      final List<Map<String, dynamic>> devisData = await dbHelper
          .getDevisByUserId(userId);

      _savedDevis.clear();

      for (Map<String, dynamic> devisMap in devisData) {
        // Get articles for this devis
        final Map<String, dynamic>? devisWithArticles = await dbHelper
            .getDevisWithArticles(devisMap['id']);

        if (devisWithArticles != null) {
          final Devis devis = _mapDatabaseToDevis(devisWithArticles);
          _savedDevis.add(devis);
        }
      }

      notifyListeners();

      // Check for expired devis after loading
      await checkAndUpdateExpiredDevis();
    } catch (e) {
      throw Exception('Erreur lors du chargement des devis: $e');
    }
  }

  // Map database data to Devis object
  Devis _mapDatabaseToDevis(Map<String, dynamic> data) {
    // Map client data
    final Client? client = Client(
      id: data['client_id']?.toString() ?? '',
      nom: data['client_nom'] ?? '',
      email: data['client_email'] ?? '',
      telephone: data['client_telephone'] ?? '',
      adresse: data['client_adresse'] ?? '',
      remise: (data['remise_pourcentage'] ?? 0.0).toInt(),
    );

    // Map articles data
    final List<Article> articles =
        (data['articles'] as List<dynamic>? ?? []).map((articleData) {
          return Article(
            id: articleData['id']?.toString() ?? '',
            designation: articleData['designation'] ?? '',
            description: articleData['description'] ?? '',
            quantite: (articleData['quantite'] ?? 0.0).toDouble(),
            prixUnitaire: (articleData['prix_unitaire'] ?? 0.0).toDouble(),
            remise: (articleData['remise_pourcentage'] ?? 0.0).toDouble(),
            unite: articleData['unite'] ?? 'pièce',
          );
        }).toList();

    return Devis(
      id: data['id'].toString(),
      numero: data['numero'] ?? '',
      dateCreation: DateTime.parse(data['date_creation']),
      dateValidite:
          data['date_validite'] != null
              ? DateTime.parse(data['date_validite'])
              : null,
      client: client,
      articles: articles,
      statut: data['statut'] ?? 'En attente',
      notes: data['notes'],
      tauxTVA: (data['tva_taux'] ?? 20.0) / 100.0, // Convert from percentage
    );
  }

  // Check and update expired devis
  Future<void> checkAndUpdateExpiredDevis() async {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    bool hasUpdates = false;

    for (int i = 0; i < _savedDevis.length; i++) {
      final Devis devis = _savedDevis[i];

      // Check if devis has a validity date and is still "En attente"
      if (devis.dateValidite != null && devis.statut == 'En attente') {
        final DateTime validityDate = DateTime(
          devis.dateValidite!.year,
          devis.dateValidite!.month,
          devis.dateValidite!.day,
        );

        // If validity date has passed (today is after validity date)
        if (today.isAfter(validityDate)) {
          try {
            // Update status to "Expiré" in database
            await updateDevisStatus(devis.id, 'Expiré');
            hasUpdates = true;
          } catch (e) {
            print(
              'Erreur lors de la mise à jour du devis expiré ${devis.id}: $e',
            );
          }
        }
      }
    }

    // Notify listeners if any updates were made
    if (hasUpdates) {
      notifyListeners();
    }
  }

  // Public method to manually trigger expiration check
  Future<void> refreshAndCheckExpiredDevis(String userId) async {
    await loadDevisFromDatabase(userId);
    // The loadDevisFromDatabase method already calls checkAndUpdateExpiredDevis
  }

  // Update devis status in database
  Future<void> updateDevisStatus(String devisId, String status) async {
    final DatabaseHelper dbHelper = DatabaseHelper.instance;

    try {
      await dbHelper.updateDevisStatus(int.parse(devisId), status);

      // Update in-memory list
      final int index = _savedDevis.indexWhere((d) => d.id == devisId);
      if (index != -1) {
        final Devis oldDevis = _savedDevis[index];
        final Devis updatedDevis = Devis(
          id: oldDevis.id,
          numero: oldDevis.numero,
          dateCreation: oldDevis.dateCreation,
          dateValidite: oldDevis.dateValidite,
          client: oldDevis.client,
          articles: oldDevis.articles,
          statut: status,
          notes: oldDevis.notes,
          tauxTVA: oldDevis.tauxTVA,
        );
        _savedDevis[index] = updatedDevis;
        notifyListeners();
      }
    } catch (e) {
      throw Exception('Erreur lors de la mise à jour du statut: $e');
    }
  }

  // Delete devis from database
  Future<void> deleteDevis(String devisId) async {
    final DatabaseHelper dbHelper = DatabaseHelper.instance;

    try {
      await dbHelper.deleteDevis(int.parse(devisId));

      // Remove from in-memory list
      _savedDevis.removeWhere((d) => d.id == devisId);
      notifyListeners();
    } catch (e) {
      throw Exception('Erreur lors de la suppression: $e');
    }
  }

  // Search devis
  Future<List<Devis>> searchDevis(String userId, String query) async {
    final DatabaseHelper dbHelper = DatabaseHelper.instance;

    try {
      final List<Map<String, dynamic>> results = await dbHelper.searchDevis(
        userId,
        query,
      );

      List<Devis> searchResults = [];
      for (Map<String, dynamic> devisMap in results) {
        final Map<String, dynamic>? devisWithArticles = await dbHelper
            .getDevisWithArticles(devisMap['id']);
        if (devisWithArticles != null) {
          searchResults.add(_mapDatabaseToDevis(devisWithArticles));
        }
      }

      return searchResults;
    } catch (e) {
      throw Exception('Erreur lors de la recherche: $e');
    }
  }

  // Get devis by status
  Future<List<Devis>> getDevisByStatus(String userId, String status) async {
    final DatabaseHelper dbHelper = DatabaseHelper.instance;

    try {
      final List<Map<String, dynamic>> results = await dbHelper
          .getDevisByStatus(userId, status);

      List<Devis> statusResults = [];
      for (Map<String, dynamic> devisMap in results) {
        final Map<String, dynamic>? devisWithArticles = await dbHelper
            .getDevisWithArticles(devisMap['id']);
        if (devisWithArticles != null) {
          statusResults.add(_mapDatabaseToDevis(devisWithArticles));
        }
      }

      return statusResults;
    } catch (e) {
      throw Exception('Erreur lors du filtrage: $e');
    }
  }

  // Validation methods
  bool get canProceedFromClient => _currentClient != null;
  bool get canProceedFromArticles => _currentArticles.isNotEmpty;
  bool get canSaveDevis =>
      _currentClient != null && _currentArticles.isNotEmpty;

  // Get step titles
  String getStepTitle(DevisStep step) {
    switch (step) {
      case DevisStep.client:
        return 'Informations Client';
      case DevisStep.articles:
        return 'Articles du Devis';
      case DevisStep.settings:
        return 'Configuration du Devis';
      case DevisStep.review:
        return 'Révision et Finalisation';
    }
  }

  // Get step descriptions
  String getStepDescription(DevisStep step) {
    switch (step) {
      case DevisStep.client:
        return 'Ajoutez ou sélectionnez un client';
      case DevisStep.articles:
        return 'Ajoutez les articles et services';
      case DevisStep.settings:
        return 'Configurez la TVA et la date de validité';
      case DevisStep.review:
        return 'Vérifiez et générez le devis';
    }
  }
}
