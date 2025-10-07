import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';

class DatabaseHelper {
  static const _databaseName = "quicksoum.db";
  static const _databaseVersion =
      4; // Incremented for password reset tokens table

  // Singleton pattern
  DatabaseHelper._privateConstructor();
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  // Initialize the database
  Future<Database> _initDatabase() async {
    String path;

    if (kIsWeb) {
      // For web, use a simple path since it uses IndexedDB under the hood
      path = _databaseName;
    } else {
      // For mobile/desktop, use the standard approach
      String documentsPath = await getDatabasesPath();
      path = join(documentsPath, _databaseName);
    }

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  } // Create tables

  Future<void> _onCreate(Database db, int version) async {
    // Users table
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT UNIQUE NOT NULL,
        nom TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        adresse TEXT NOT NULL,
        telephone TEXT NOT NULL,
        numero_rc TEXT NOT NULL,
        ice TEXT NOT NULL,
        identifiant_fiscal TEXT NOT NULL,
        rib TEXT NOT NULL,
        logo_url TEXT,
        signature_url TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Clients table
    await db.execute('''
      CREATE TABLE clients(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        nom TEXT NOT NULL,
        email TEXT,
        telephone TEXT,
        remise INTEGER NOT NULL DEFAULT 0,
        adresse TEXT,
        numero_rc TEXT,
        ice TEXT,
        identifiant_fiscal TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (user_id)
      )
    ''');

    // Articles table
    await db.execute('''
      CREATE TABLE articles(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        designation TEXT NOT NULL,
        description TEXT,
        prix_unitaire REAL NOT NULL,
        unite TEXT NOT NULL DEFAULT 'pièce',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (user_id)
      )
    ''');

    // Devis table
    await db.execute('''
      CREATE TABLE devis(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        numero TEXT UNIQUE NOT NULL,
        client_id INTEGER,
        client_nom TEXT NOT NULL,
        client_email TEXT,
        client_telephone TEXT,
        client_adresse TEXT,
        sous_total REAL NOT NULL DEFAULT 0,
        tva_taux REAL NOT NULL DEFAULT 20,
        tva_montant REAL NOT NULL DEFAULT 0,
        remise_pourcentage REAL NOT NULL DEFAULT 0,
        remise_montant REAL NOT NULL DEFAULT 0,
        total_ht REAL NOT NULL DEFAULT 0,
        total_ttc REAL NOT NULL DEFAULT 0,
        statut TEXT NOT NULL DEFAULT 'En attente',
        date_creation TEXT NOT NULL,
        date_validite TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (user_id),
        FOREIGN KEY (client_id) REFERENCES clients (id)
      )
    ''');

    // Devis articles table (line items)
    await db.execute('''
      CREATE TABLE devis_articles(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        devis_id INTEGER NOT NULL,
        article_id INTEGER,
        designation TEXT NOT NULL,
        description TEXT,
        quantite REAL NOT NULL,
        prix_unitaire REAL NOT NULL,
        remise_pourcentage REAL NOT NULL DEFAULT 0,
        unite TEXT NOT NULL DEFAULT 'pièce',
        montant_ht REAL NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (devis_id) REFERENCES devis (id) ON DELETE CASCADE,
        FOREIGN KEY (article_id) REFERENCES articles (id)
      )
    ''');

    // Images table for Cloudinary references
    await db.execute('''
      CREATE TABLE images(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        cloudinary_public_id TEXT UNIQUE NOT NULL,
        cloudinary_url TEXT NOT NULL,
        original_filename TEXT,
        file_size INTEGER,
        image_type TEXT NOT NULL,
        reference_table TEXT,
        reference_id INTEGER,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (user_id)
      )
    ''');

    // Factures table
    await db.execute('''
      CREATE TABLE factures(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        numero TEXT UNIQUE NOT NULL,
        devis_id INTEGER NOT NULL,
        client_id INTEGER,
        client_nom TEXT NOT NULL,
        client_email TEXT,
        client_telephone TEXT,
        client_adresse TEXT,
        sous_total REAL NOT NULL DEFAULT 0,
        tva_taux REAL NOT NULL DEFAULT 20,
        tva_montant REAL NOT NULL DEFAULT 0,
        remise_pourcentage REAL NOT NULL DEFAULT 0,
        remise_montant REAL NOT NULL DEFAULT 0,
        total_ht REAL NOT NULL DEFAULT 0,
        total_ttc REAL NOT NULL DEFAULT 0,
        statut TEXT NOT NULL DEFAULT 'En attente',
        date_creation TEXT NOT NULL,
        date_echeance TEXT,
        date_paiement TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (user_id),
        FOREIGN KEY (devis_id) REFERENCES devis (id),
        FOREIGN KEY (client_id) REFERENCES clients (id)
      )
    ''');

    // Facture articles table (line items)
    await db.execute('''
      CREATE TABLE facture_articles(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        facture_id INTEGER NOT NULL,
        article_id INTEGER,
        designation TEXT NOT NULL,
        description TEXT,
        quantite REAL NOT NULL,
        prix_unitaire REAL NOT NULL,
        remise_pourcentage REAL NOT NULL DEFAULT 0,
        unite TEXT NOT NULL DEFAULT 'pièce',
        montant_ht REAL NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (facture_id) REFERENCES factures (id) ON DELETE CASCADE,
        FOREIGN KEY (article_id) REFERENCES articles (id)
      )
    ''');

    // Password reset tokens table
    await db.execute('''
      CREATE TABLE password_reset_tokens(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL,
        token TEXT UNIQUE NOT NULL,
        expires_at TEXT NOT NULL,
        used BOOLEAN NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (email) REFERENCES users (email)
      )
    ''');

    // Create indexes for better performance
    await db.execute('CREATE INDEX idx_users_user_id ON users(user_id)');
    await db.execute('CREATE INDEX idx_users_email ON users(email)');
    await db.execute('CREATE INDEX idx_clients_user_id ON clients(user_id)');
    await db.execute('CREATE INDEX idx_articles_user_id ON articles(user_id)');
    await db.execute('CREATE INDEX idx_devis_user_id ON devis(user_id)');
    await db.execute('CREATE INDEX idx_devis_numero ON devis(numero)');
    await db.execute(
      'CREATE INDEX idx_devis_articles_devis_id ON devis_articles(devis_id)',
    );
    await db.execute('CREATE INDEX idx_images_user_id ON images(user_id)');
    await db.execute(
      'CREATE INDEX idx_images_reference ON images(reference_table, reference_id)',
    );
    await db.execute('CREATE INDEX idx_factures_user_id ON factures(user_id)');
    await db.execute('CREATE INDEX idx_factures_numero ON factures(numero)');
    await db.execute(
      'CREATE INDEX idx_factures_devis_id ON factures(devis_id)',
    );
    await db.execute(
      'CREATE INDEX idx_facture_articles_facture_id ON facture_articles(facture_id)',
    );
    await db.execute(
      'CREATE INDEX idx_password_reset_tokens_email ON password_reset_tokens(email)',
    );
    await db.execute(
      'CREATE INDEX idx_password_reset_tokens_token ON password_reset_tokens(token)',
    );
  }

  // Handle database upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database schema updates here
    if (oldVersion < 2) {
      // Add factures tables in version 2
      print(
        'DatabaseHelper: Upgrading database from version $oldVersion to $newVersion - Adding factures tables',
      );

      // Create factures table
      await db.execute('''
        CREATE TABLE factures(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id TEXT NOT NULL,
          numero TEXT NOT NULL,
          devis_id INTEGER,
          client_id INTEGER,
          client_nom TEXT NOT NULL,
          client_email TEXT,
          client_telephone TEXT,
          client_adresse TEXT,
          sous_total REAL NOT NULL,
          tva_taux REAL NOT NULL DEFAULT 20.0,
          tva_montant REAL NOT NULL,
          remise_pourcentage REAL NOT NULL DEFAULT 0.0,
          remise_montant REAL NOT NULL DEFAULT 0.0,
          total_ht REAL NOT NULL,
          total_ttc REAL NOT NULL,
          statut TEXT NOT NULL DEFAULT 'En attente',
          date_creation TEXT NOT NULL,
          date_echeance TEXT,
          date_paiement TEXT,
          notes TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          FOREIGN KEY (devis_id) REFERENCES devis (id)
        )
      ''');

      // Create facture_articles table
      await db.execute('''
        CREATE TABLE facture_articles(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          facture_id INTEGER NOT NULL,
          article_id INTEGER,
          designation TEXT NOT NULL,
          description TEXT,
          quantite REAL NOT NULL,
          prix_unitaire REAL NOT NULL,
          remise_pourcentage REAL NOT NULL DEFAULT 0.0,
          unite TEXT NOT NULL DEFAULT 'pièce',
          montant_ht REAL NOT NULL,
          created_at TEXT NOT NULL,
          FOREIGN KEY (facture_id) REFERENCES factures (id) ON DELETE CASCADE
        )
      ''');

      // Create indexes for better performance
      await db.execute(
        'CREATE INDEX idx_factures_user_id ON factures(user_id)',
      );
      await db.execute('CREATE INDEX idx_factures_numero ON factures(numero)');
      await db.execute(
        'CREATE INDEX idx_factures_devis_id ON factures(devis_id)',
      );
      await db.execute(
        'CREATE INDEX idx_facture_articles_facture_id ON facture_articles(facture_id)',
      );

      print('DatabaseHelper: Factures tables created successfully');
    }

    if (oldVersion < 3) {
      // Add RIB column to users table in version 3
      print(
        'DatabaseHelper: Upgrading database from version $oldVersion to $newVersion - Adding RIB field to users table',
      );

      await db.execute(
        'ALTER TABLE users ADD COLUMN rib TEXT NOT NULL DEFAULT ""',
      );

      print('DatabaseHelper: RIB field added to users table successfully');
    }

    if (oldVersion < 4) {
      // Add password reset tokens table in version 4
      print(
        'DatabaseHelper: Upgrading database from version $oldVersion to $newVersion - Adding password reset tokens table',
      );

      await db.execute('''
        CREATE TABLE password_reset_tokens(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          email TEXT NOT NULL,
          token TEXT UNIQUE NOT NULL,
          expires_at TEXT NOT NULL,
          used BOOLEAN NOT NULL DEFAULT 0,
          created_at TEXT NOT NULL,
          FOREIGN KEY (email) REFERENCES users (email)
        )
      ''');

      await db.execute(
        'CREATE INDEX idx_password_reset_tokens_email ON password_reset_tokens(email)',
      );
      await db.execute(
        'CREATE INDEX idx_password_reset_tokens_token ON password_reset_tokens(token)',
      );

      print('DatabaseHelper: Password reset tokens table created successfully');
    }
  }

  // Generic helper methods
  Future<int> insert(String table, Map<String, dynamic> row) async {
    Database db = await instance.database;
    return await db.insert(table, row);
  }

  Future<List<Map<String, dynamic>>> queryAllRows(String table) async {
    Database db = await instance.database;
    return await db.query(table);
  }

  Future<List<Map<String, dynamic>>> queryRows(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
    String? orderBy,
    int? limit,
  }) async {
    Database db = await instance.database;
    return await db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
    );
  }

  Future<Map<String, dynamic>?> queryRow(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    Database db = await instance.database;
    List<Map<String, dynamic>> results = await db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> update(
    String table,
    Map<String, dynamic> row, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    Database db = await instance.database;
    return await db.update(table, row, where: where, whereArgs: whereArgs);
  }

  Future<int> delete(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    Database db = await instance.database;
    return await db.delete(table, where: where, whereArgs: whereArgs);
  }

  // Close database
  Future<void> close() async {
    Database db = await instance.database;
    await db.close();
  }

  // Delete database (for testing purposes)
  Future<void> deleteDatabase() async {
    String path;

    if (kIsWeb) {
      // For web, use simple path
      path = _databaseName;
    } else {
      // For mobile/desktop
      String documentsPath = await getDatabasesPath();
      path = join(documentsPath, _databaseName);
    }

    await databaseFactory.deleteDatabase(path);
    _database = null;
  }

  // Get database info
  Future<Map<String, dynamic>> getDatabaseInfo() async {
    Database db = await instance.database;

    // Get all table names
    List<Map<String, dynamic>> tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
    );

    Map<String, dynamic> info = {
      'database_name': _databaseName,
      'database_version': _databaseVersion,
      'tables': tables.map((table) => table['name']).toList(),
    };

    // Get row counts for each table
    for (String tableName in info['tables']) {
      List<Map<String, dynamic>> count = await db.rawQuery(
        'SELECT COUNT(*) as count FROM $tableName',
      );
      info['${tableName}_count'] = count.first['count'];
    }

    return info;
  }

  // ============ DEVIS OPERATIONS ============

  // Insert a new devis and its articles
  Future<int> insertDevis(
    Map<String, dynamic> devis,
    List<Map<String, dynamic>> articles,
  ) async {
    Database db = await instance.database;

    // Start transaction
    return await db.transaction<int>((txn) async {
      // Insert devis
      int devisId = await txn.insert('devis', devis);

      // Insert articles for this devis
      for (Map<String, dynamic> article in articles) {
        article['devis_id'] = devisId;
        await txn.insert('devis_articles', article);
      }

      return devisId;
    });
  }

  // Get all devis for a user
  Future<List<Map<String, dynamic>>> getDevisByUserId(String userId) async {
    Database db = await instance.database;
    return await db.query(
      'devis',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
  }

  // Get devis with its articles
  Future<Map<String, dynamic>?> getDevisWithArticles(int devisId) async {
    Database db = await instance.database;

    // Get devis
    List<Map<String, dynamic>> devisResult = await db.query(
      'devis',
      where: 'id = ?',
      whereArgs: [devisId],
      limit: 1,
    );

    if (devisResult.isEmpty) return null;

    Map<String, dynamic> devis = Map<String, dynamic>.from(devisResult.first);

    // Get articles for this devis
    List<Map<String, dynamic>> articles = await db.query(
      'devis_articles',
      where: 'devis_id = ?',
      whereArgs: [devisId],
      orderBy: 'id ASC',
    );

    devis['articles'] = articles;
    return devis;
  }

  // Update devis status
  Future<int> updateDevisStatus(int devisId, String status) async {
    Database db = await instance.database;
    return await db.update(
      'devis',
      {'statut': status, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [devisId],
    );
  }

  // Delete devis and its articles
  Future<int> deleteDevis(int devisId) async {
    Database db = await instance.database;

    return await db.transaction<int>((txn) async {
      // Delete articles first (due to foreign key)
      await txn.delete(
        'devis_articles',
        where: 'devis_id = ?',
        whereArgs: [devisId],
      );

      // Delete devis
      return await txn.delete('devis', where: 'id = ?', whereArgs: [devisId]);
    });
  }

  // Get next devis number
  Future<String> getNextDevisNumber(String userId) async {
    Database db = await instance.database;

    List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM devis WHERE user_id = ?',
      [userId],
    );

    int count = result.first['count'] ?? 0;
    return 'DEV-${(count + 1).toString().padLeft(6, '0')}';
  }

  // Search devis by client name or numero
  Future<List<Map<String, dynamic>>> searchDevis(
    String userId,
    String query,
  ) async {
    Database db = await instance.database;

    return await db.query(
      'devis',
      where: 'user_id = ? AND (numero LIKE ? OR client_nom LIKE ?)',
      whereArgs: [userId, '%$query%', '%$query%'],
      orderBy: 'created_at DESC',
    );
  }

  // Get devis by status
  Future<List<Map<String, dynamic>>> getDevisByStatus(
    String userId,
    String status,
  ) async {
    Database db = await instance.database;

    return await db.query(
      'devis',
      where: 'user_id = ? AND statut = ?',
      whereArgs: [userId, status],
      orderBy: 'created_at DESC',
    );
  }

  // ==================== FACTURE METHODS ====================

  // Ensure factures tables exist (for existing databases)
  Future<void> _ensureFacturesTablesExist() async {
    Database db = await instance.database;

    try {
      // Check if factures table exists
      await db.rawQuery('SELECT 1 FROM factures LIMIT 1');
      print('DatabaseHelper: Factures tables already exist');
    } catch (e) {
      print('DatabaseHelper: Factures tables do not exist, creating them...');

      // Create factures table
      await db.execute('''
        CREATE TABLE factures(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id TEXT NOT NULL,
          numero TEXT NOT NULL,
          devis_id INTEGER,
          client_id INTEGER,
          client_nom TEXT NOT NULL,
          client_email TEXT,
          client_telephone TEXT,
          client_adresse TEXT,
          sous_total REAL NOT NULL,
          tva_taux REAL NOT NULL DEFAULT 20.0,
          tva_montant REAL NOT NULL,
          remise_pourcentage REAL NOT NULL DEFAULT 0.0,
          remise_montant REAL NOT NULL DEFAULT 0.0,
          total_ht REAL NOT NULL,
          total_ttc REAL NOT NULL,
          statut TEXT NOT NULL DEFAULT 'En attente',
          date_creation TEXT NOT NULL,
          date_echeance TEXT,
          date_paiement TEXT,
          notes TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          FOREIGN KEY (devis_id) REFERENCES devis (id)
        )
      ''');

      // Create facture_articles table
      await db.execute('''
        CREATE TABLE facture_articles(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          facture_id INTEGER NOT NULL,
          article_id INTEGER,
          designation TEXT NOT NULL,
          description TEXT,
          quantite REAL NOT NULL,
          prix_unitaire REAL NOT NULL,
          remise_pourcentage REAL NOT NULL DEFAULT 0.0,
          unite TEXT NOT NULL DEFAULT 'pièce',
          montant_ht REAL NOT NULL,
          created_at TEXT NOT NULL,
          FOREIGN KEY (facture_id) REFERENCES factures (id) ON DELETE CASCADE
        )
      ''');

      // Create indexes for better performance
      await db.execute(
        'CREATE INDEX idx_factures_user_id ON factures(user_id)',
      );
      await db.execute('CREATE INDEX idx_factures_numero ON factures(numero)');
      await db.execute(
        'CREATE INDEX idx_factures_devis_id ON factures(devis_id)',
      );
      await db.execute(
        'CREATE INDEX idx_facture_articles_facture_id ON facture_articles(facture_id)',
      );

      print('DatabaseHelper: Factures tables created successfully');
    }
  }

  // Get last facture number for user
  Future<int> getLastFactureNumber(String userId) async {
    await _ensureFacturesTablesExist(); // Ensure tables exist before operation
    Database db = await instance.database;

    final result = await db.rawQuery(
      '''
      SELECT MAX(CAST(SUBSTR(numero, 4) AS INTEGER)) as last_number
      FROM factures 
      WHERE user_id = ? AND numero LIKE 'FAC%'
    ''',
      [userId],
    );

    return result.first['last_number'] as int? ?? 0;
  }

  // Insert facture
  Future<int> insertFacture(facture) async {
    await _ensureFacturesTablesExist(); // Ensure tables exist before operation
    Database db = await instance.database;

    final factureData = {
      'user_id': facture.userId,
      'numero': facture.numero,
      'devis_id': int.tryParse(facture.devisId),
      'client_id':
          facture.clientId != null ? int.tryParse(facture.clientId!) : null,
      'client_nom': facture.clientNom,
      'client_email': facture.clientEmail,
      'client_telephone': facture.clientTelephone,
      'client_adresse': facture.clientAdresse,
      'sous_total': facture.sousTotal,
      'tva_taux': facture.tvaTaux,
      'tva_montant': facture.tvaMontant,
      'remise_pourcentage': facture.remisePourcentage,
      'remise_montant': facture.remiseMontant,
      'total_ht': facture.totalHT,
      'total_ttc': facture.totalTTC,
      'statut': facture.statut,
      'date_creation': facture.dateCreation.toIso8601String(),
      'date_echeance': facture.dateEcheance?.toIso8601String(),
      'date_paiement': facture.datePaiement?.toIso8601String(),
      'notes': facture.notes,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    return await db.insert('factures', factureData);
  }

  // Insert facture article
  Future<int> insertFactureArticle(String factureId, article) async {
    Database db = await instance.database;

    final articleData = {
      'facture_id': int.parse(factureId),
      'article_id':
          article.articleId != null ? int.tryParse(article.articleId!) : null,
      'designation': article.designation,
      'description': article.description,
      'quantite': article.quantite,
      'prix_unitaire': article.prixUnitaire,
      'remise_pourcentage': article.remisePourcentage,
      'unite': article.unite,
      'montant_ht': article.montantHT,
      'created_at': DateTime.now().toIso8601String(),
    };

    return await db.insert('facture_articles', articleData);
  }

  // Get factures by user ID
  Future<List<dynamic>> getFacturesByUserId(String userId) async {
    await _ensureFacturesTablesExist(); // Ensure tables exist before operation
    Database db = await instance.database;

    // Get factures
    final facturesData = await db.query(
      'factures',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );

    // Convert to Facture objects with articles
    List<dynamic> factures = [];

    for (final factureData in facturesData) {
      // Get articles for this facture
      final articlesData = await db.query(
        'facture_articles',
        where: 'facture_id = ?',
        whereArgs: [factureData['id']],
        orderBy: 'created_at ASC',
      );

      // Convert articles data to FactureArticle objects
      final articles =
          articlesData.map((articleData) {
            return {
              'id': articleData['id'].toString(),
              'articleId': articleData['article_id']?.toString(),
              'designation': articleData['designation']?.toString() ?? '',
              'description': articleData['description']?.toString(),
              'quantite':
                  double.tryParse(articleData['quantite']?.toString() ?? '0') ??
                  0.0,
              'prixUnitaire':
                  double.tryParse(
                    articleData['prix_unitaire']?.toString() ?? '0',
                  ) ??
                  0.0,
              'remisePourcentage':
                  double.tryParse(
                    articleData['remise_pourcentage']?.toString() ?? '0',
                  ) ??
                  0.0,
              'unite': articleData['unite']?.toString() ?? 'pièce',
              'montantHT':
                  double.tryParse(
                    articleData['montant_ht']?.toString() ?? '0',
                  ) ??
                  0.0,
            };
          }).toList();

      // Create facture with articles
      final facture = {
        'id': factureData['id'].toString(),
        'userId': factureData['user_id']?.toString() ?? '',
        'numero': factureData['numero']?.toString() ?? '',
        'devisId': factureData['devis_id'].toString(),
        'clientId': factureData['client_id']?.toString(),
        'clientNom': factureData['client_nom']?.toString() ?? '',
        'clientEmail': factureData['client_email']?.toString(),
        'clientTelephone': factureData['client_telephone']?.toString(),
        'clientAdresse': factureData['client_adresse']?.toString(),
        'sousTotal':
            double.tryParse(factureData['sous_total']?.toString() ?? '0') ??
            0.0,
        'tvaTaux':
            double.tryParse(factureData['tva_taux']?.toString() ?? '20') ??
            20.0,
        'tvaMontant':
            double.tryParse(factureData['tva_montant']?.toString() ?? '0') ??
            0.0,
        'remisePourcentage':
            double.tryParse(
              factureData['remise_pourcentage']?.toString() ?? '0',
            ) ??
            0.0,
        'remiseMontant':
            double.tryParse(factureData['remise_montant']?.toString() ?? '0') ??
            0.0,
        'totalHT':
            double.tryParse(factureData['total_ht']?.toString() ?? '0') ?? 0.0,
        'totalTTC':
            double.tryParse(factureData['total_ttc']?.toString() ?? '0') ?? 0.0,
        'statut': factureData['statut']?.toString() ?? 'En attente',
        'dateCreation':
            factureData['date_creation']?.toString() ??
            DateTime.now().toIso8601String(),
        'dateEcheance': factureData['date_echeance']?.toString(),
        'datePaiement': factureData['date_paiement']?.toString(),
        'notes': factureData['notes']?.toString(),
        'articles': articles,
      };

      factures.add(facture);
    }

    return factures;
  }

  // Get facture by devis ID
  Future<Map<String, dynamic>?> getFactureByDevisId(String devisId) async {
    await _ensureFacturesTablesExist(); // Ensure tables exist before operation
    Database db = await instance.database;

    final result = await db.query(
      'factures',
      where: 'devis_id = ?',
      whereArgs: [int.tryParse(devisId)],
      limit: 1,
    );

    return result.isNotEmpty ? result.first : null;
  }

  // Update facture status
  Future<void> updateFactureStatus(String factureId, String newStatus) async {
    Database db = await instance.database;

    await db.update(
      'factures',
      {'statut': newStatus, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [int.parse(factureId)],
    );
  }

  // Update facture payment
  Future<void> updateFacturePayment(
    String factureId,
    DateTime paymentDate,
  ) async {
    Database db = await instance.database;

    await db.update(
      'factures',
      {
        'statut': 'Payée',
        'date_paiement': paymentDate.toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [int.parse(factureId)],
    );
  }

  // Delete facture
  Future<void> deleteFacture(String factureId) async {
    Database db = await instance.database;

    // Delete articles first (foreign key constraint)
    await db.delete(
      'facture_articles',
      where: 'facture_id = ?',
      whereArgs: [int.parse(factureId)],
    );

    // Then delete facture
    await db.delete(
      'factures',
      where: 'id = ?',
      whereArgs: [int.parse(factureId)],
    );
  }
}
