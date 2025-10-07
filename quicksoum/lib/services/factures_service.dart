import 'package:flutter/foundation.dart';
import 'database_helper.dart';
import '../models/facture.dart';
import 'devis_service.dart';

class FacturesService extends ChangeNotifier {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Facture> _factures = [];

  List<Facture> get factures => _factures;

  // Get next facture number
  Future<String> getNextFactureNumber(String userId) async {
    final lastNumber = await _dbHelper.getLastFactureNumber(userId);
    final nextNumber = lastNumber + 1;
    return 'FAC${nextNumber.toString().padLeft(6, '0')}';
  }

  // Create facture from approved devis
  Future<String> createFactureFromDevis(Devis devis, String userId) async {
    try {
      print(
        'FacturesService: createFactureFromDevis called with devis.id: ${devis.id}, devis.statut: ${devis.statut}, userId: $userId',
      );

      if (devis.statut != 'Approuvé') {
        print(
          'FacturesService: ERROR - Devis status is ${devis.statut}, not Approuvé',
        );
        throw Exception(
          'Seuls les devis approuvés peuvent être convertis en factures',
        );
      }

      // Check if facture already exists for this devis
      print(
        'FacturesService: Checking if facture already exists for devis ${devis.id}',
      );
      final existingFacture = await _dbHelper.getFactureByDevisId(devis.id);
      if (existingFacture != null) {
        print(
          'FacturesService: ERROR - Facture already exists for devis ${devis.id}',
        );
        throw Exception(
          'Ce devis a déjà été converti en facture. Vous pouvez consulter la facture existante dans la section "Factures".',
        );
      }

      // Get next facture number
      print('FacturesService: Getting next facture number for user $userId');
      final factureNumero = await getNextFactureNumber(userId);
      print('FacturesService: Generated facture number: $factureNumero');

      // Create facture from devis
      print('FacturesService: Creating facture from devis');
      final facture = Facture.fromDevis(devis, factureNumero, userId);
      print(
        'FacturesService: Facture created with ${facture.articles.length} articles',
      );

      // Save to database
      print('FacturesService: Inserting facture to database');
      final factureId = await _dbHelper.insertFacture(facture);
      print('FacturesService: Facture inserted with ID: $factureId');

      // Save articles
      print('FacturesService: Saving ${facture.articles.length} articles');
      for (final article in facture.articles) {
        await _dbHelper.insertFactureArticle(factureId.toString(), article);
      }
      print('FacturesService: All articles saved');

      // Reload factures
      print('FacturesService: Reloading factures from database');
      await loadFacturesFromDatabase(userId);
      print(
        'FacturesService: Factures reloaded, total count: ${_factures.length}',
      );

      return factureId.toString();
    } catch (e) {
      print('FacturesService: ERROR in createFactureFromDevis: $e');
      throw Exception('Erreur lors de la création de la facture: $e');
    }
  }

  // Create facture from approved devis with custom due date
  Future<String> createFactureFromDevisWithDueDate(
    Devis devis,
    String userId,
    DateTime dueDate,
  ) async {
    try {
      print(
        'FacturesService: createFactureFromDevisWithDueDate called with devis.id: ${devis.id}, dueDate: $dueDate',
      );

      if (devis.statut != 'Approuvé') {
        print(
          'FacturesService: ERROR - Devis status is ${devis.statut}, not Approuvé',
        );
        throw Exception(
          'Seuls les devis approuvés peuvent être convertis en factures',
        );
      }

      // Check if facture already exists for this devis
      print(
        'FacturesService: Checking if facture already exists for devis ${devis.id}',
      );
      final existingFacture = await _dbHelper.getFactureByDevisId(devis.id);
      if (existingFacture != null) {
        print(
          'FacturesService: ERROR - Facture already exists for devis ${devis.id}',
        );
        throw Exception(
          'Ce devis a déjà été converti en facture. Vous pouvez consulter la facture existante dans la section "Factures".',
        );
      }

      // Get next facture number
      print('FacturesService: Getting next facture number for user $userId');
      final factureNumero = await getNextFactureNumber(userId);
      print('FacturesService: Generated facture number: $factureNumero');

      // Create facture from devis with custom due date
      print(
        'FacturesService: Creating facture from devis with custom due date',
      );
      final facture = Facture.fromDevisWithDueDate(
        devis,
        factureNumero,
        userId,
        dueDate,
      );
      print(
        'FacturesService: Facture created with ${facture.articles.length} articles and due date: $dueDate',
      );

      // Save to database
      print('FacturesService: Inserting facture to database');
      final factureId = await _dbHelper.insertFacture(facture);
      print('FacturesService: Facture inserted with ID: $factureId');

      // Save articles
      print('FacturesService: Saving ${facture.articles.length} articles');
      for (final article in facture.articles) {
        await _dbHelper.insertFactureArticle(factureId.toString(), article);
      }
      print('FacturesService: All articles saved');

      // Reload factures
      print('FacturesService: Reloading factures from database');
      await loadFacturesFromDatabase(userId);
      print(
        'FacturesService: Factures reloaded, total count: ${_factures.length}',
      );

      return factureId.toString();
    } catch (e) {
      print('FacturesService: ERROR in createFactureFromDevisWithDueDate: $e');
      throw Exception('Erreur lors de la création de la facture: $e');
    }
  }

  // Load factures from database
  Future<void> loadFacturesFromDatabase(String userId) async {
    try {
      print(
        'FacturesService: loadFacturesFromDatabase called for userId: $userId',
      );
      final facturesData = await _dbHelper.getFacturesByUserId(userId);
      print(
        'FacturesService: Received ${facturesData.length} factures from database',
      );

      // Convert raw data to Facture objects
      _factures = [];
      for (int i = 0; i < facturesData.length; i++) {
        try {
          final factureData = facturesData[i];
          print('FacturesService: Processing facture $i: ${factureData.keys}');
          print('FacturesService: Facture data values: $factureData');

          // Convert articles data to FactureArticle objects
          final articlesData = factureData['articles'] as List<dynamic>? ?? [];
          print(
            'FacturesService: Converting ${articlesData.length} articles for facture ${factureData['id']}',
          );

          final articles =
              articlesData.map((articleData) {
                print('FacturesService: Converting article: $articleData');
                return FactureArticle.fromMap(
                  articleData as Map<String, dynamic>,
                );
              }).toList();

          // Create facture map for fromMap constructor
          final factureMap = Map<String, dynamic>.from(factureData);
          factureMap.remove(
            'articles',
          ); // Remove articles from map as it's passed separately

          print('FacturesService: Creating Facture from map: $factureMap');
          final facture = Facture.fromMap(factureMap, articles: articles);
          _factures.add(facture);
          print(
            'FacturesService: Successfully created facture ${facture.id} - ${facture.numero}',
          );
        } catch (e, stackTrace) {
          print('FacturesService: ERROR processing facture $i: $e');
          print('FacturesService: Stack trace: $stackTrace');
          print('FacturesService: Problematic data: ${facturesData[i]}');
        }
      }

      print(
        'FacturesService: Successfully converted ${_factures.length} factures',
      );
      notifyListeners();
    } catch (e, stackTrace) {
      print('FacturesService: ERROR in loadFacturesFromDatabase: $e');
      print('FacturesService: Stack trace: $stackTrace');
      print('Erreur lors du chargement des factures: $e');
    }
  }

  // Update facture status
  Future<void> updateFactureStatus(String factureId, String newStatus) async {
    try {
      print(
        'FacturesService: updateFactureStatus called with factureId: $factureId, newStatus: $newStatus',
      );
      await _dbHelper.updateFactureStatus(factureId, newStatus);
      print('FacturesService: Database update successful');

      // Update local list
      print(
        'FacturesService: Looking for facture with id $factureId in local list of ${_factures.length} factures',
      );
      final index = _factures.indexWhere((f) => f.id == factureId);
      print('FacturesService: Found facture at index: $index');
      if (index != -1) {
        _factures[index] = _factures[index].copyWith(statut: newStatus);
        print(
          'FacturesService: Updated facture status locally, notifying listeners',
        );
        notifyListeners();
      } else {
        print(
          'FacturesService: ERROR - Facture with id $factureId not found in local list',
        );
      }
    } catch (e) {
      print('FacturesService: ERROR in updateFactureStatus: $e');
      throw Exception('Erreur lors de la mise à jour du statut: $e');
    }
  }

  // Mark facture as paid
  Future<void> markAsPaid(String factureId) async {
    try {
      print('FacturesService: markAsPaid called for factureId: $factureId');
      final now = DateTime.now();
      await _dbHelper.updateFacturePayment(factureId, now);
      print('FacturesService: Database payment update successful');

      // Update local list
      print(
        'FacturesService: Looking for facture with id $factureId in local list of ${_factures.length} factures',
      );
      final index = _factures.indexWhere((f) => f.id == factureId);
      print('FacturesService: Found facture at index: $index');
      if (index != -1) {
        _factures[index] = _factures[index].copyWith(
          statut: 'Payée',
          datePaiement: now,
        );
        print(
          'FacturesService: Updated facture payment locally, notifying listeners',
        );
        notifyListeners();
      } else {
        print(
          'FacturesService: ERROR - Facture with id $factureId not found in local list',
        );
      }
    } catch (e) {
      print('FacturesService: ERROR in markAsPaid: $e');
      throw Exception('Erreur lors du marquage comme payée: $e');
    }
  }

  // Get factures by status
  List<Facture> getFacturesByStatus(String status) {
    return _factures.where((facture) => facture.statut == status).toList();
  }

  // Get facture statistics
  Map<String, dynamic> getFactureStatistics() {
    final total = _factures.length;
    final enAttente = _factures.where((f) => f.statut == 'En attente').length;
    final payees = _factures.where((f) => f.statut == 'Payée').length;
    final enRetard =
        _factures
            .where(
              (f) =>
                  f.statut == 'En attente' &&
                  f.dateEcheance != null &&
                  f.dateEcheance!.isBefore(DateTime.now()),
            )
            .length;

    final totalAmount = _factures.fold<double>(
      0.0,
      (sum, facture) => sum + facture.totalTTC,
    );

    final paidAmount = _factures
        .where((f) => f.statut == 'Payée')
        .fold<double>(0.0, (sum, facture) => sum + facture.totalTTC);

    final pendingAmount = _factures
        .where((f) => f.statut == 'En attente')
        .fold<double>(0.0, (sum, facture) => sum + facture.totalTTC);

    return {
      'total': total,
      'enAttente': enAttente,
      'payees': payees,
      'enRetard': enRetard,
      'totalAmount': totalAmount,
      'paidAmount': paidAmount,
      'pendingAmount': pendingAmount,
    };
  }

  // Search factures
  List<Facture> searchFactures(String query) {
    if (query.isEmpty) return _factures;

    final lowercaseQuery = query.toLowerCase();
    return _factures
        .where(
          (facture) =>
              facture.numero.toLowerCase().contains(lowercaseQuery) ||
              facture.clientNom.toLowerCase().contains(lowercaseQuery) ||
              (facture.clientEmail?.toLowerCase().contains(lowercaseQuery) ??
                  false) ||
              (facture.notes?.toLowerCase().contains(lowercaseQuery) ?? false),
        )
        .toList();
  }

  // Get recent factures
  List<Facture> getRecentFactures({int limit = 5}) {
    final sortedFactures = List<Facture>.from(_factures);
    sortedFactures.sort((a, b) => b.dateCreation.compareTo(a.dateCreation));
    return sortedFactures.take(limit).toList();
  }

  // Get facture by ID
  Facture? getFactureById(String id) {
    try {
      return _factures.firstWhere((facture) => facture.id == id);
    } catch (e) {
      return null;
    }
  }

  // Delete facture
  Future<void> deleteFacture(String factureId) async {
    try {
      await _dbHelper.deleteFacture(factureId);
      _factures.removeWhere((facture) => facture.id == factureId);
      notifyListeners();
    } catch (e) {
      throw Exception('Erreur lors de la suppression de la facture: $e');
    }
  }

  // Get current month statistics
  Map<String, dynamic> getCurrentMonthStatistics() {
    final now = DateTime.now();
    final currentMonthFactures =
        _factures
            .where(
              (facture) =>
                  facture.dateCreation.year == now.year &&
                  facture.dateCreation.month == now.month,
            )
            .toList();

    final totalMoisCourant = currentMonthFactures.length;
    final montantMoisCourant = currentMonthFactures.fold<double>(
      0.0,
      (sum, facture) => sum + facture.totalTTC,
    );

    final payeesMoisCourant =
        currentMonthFactures.where((f) => f.statut == 'Payée').length;

    final montantPayeMoisCourant = currentMonthFactures
        .where((f) => f.statut == 'Payée')
        .fold<double>(0.0, (sum, facture) => sum + facture.totalTTC);

    return {
      'totalMoisCourant': totalMoisCourant,
      'montantMoisCourant': montantMoisCourant,
      'payeesMoisCourant': payeesMoisCourant,
      'montantPayeMoisCourant': montantPayeMoisCourant,
    };
  }
}
