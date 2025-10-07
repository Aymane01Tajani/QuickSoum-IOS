import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/database_helper.dart';
import '../services/database_auth_service.dart';
import '../services/devis_service.dart';

class RapportScreen extends StatefulWidget {
  const RapportScreen({super.key});

  @override
  State<RapportScreen> createState() => _RapportScreenState();
}

class _RapportScreenState extends State<RapportScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _statistics = {};

  @override
  void initState() {
    super.initState();

    // Listen for changes in DevisService to refresh statistics
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final devisService = Provider.of<DevisService>(context, listen: false);
      devisService.addListener(_onDevisServiceChanged);

      // Ensure DevisService has loaded data
      final currentUser = DatabaseAuthService.currentUser;
      String userId = currentUser?.id ?? 'default_user';

      devisService
          .loadDevisFromDatabase(userId)
          .then((_) {
            _loadStatistics();
          })
          .catchError((e) {
            _loadStatistics(); // Fallback to direct database query
          });
    });
  }

  @override
  void dispose() {
    final devisService = Provider.of<DevisService>(context, listen: false);
    devisService.removeListener(_onDevisServiceChanged);
    super.dispose();
  }

  void _onDevisServiceChanged() {
    // Refresh statistics when devis data changes
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Try to get data from DevisService first (same source as HistoriqueDevisScreen)
      final devisService = Provider.of<DevisService>(context, listen: false);
      List<Map<String, dynamic>> devisList;

      // Check if DevisService has loaded data
      if (devisService.savedDevis.isNotEmpty) {
        // Convert Devis objects to Map format for compatibility
        devisList =
            devisService.savedDevis
                .map(
                  (devis) => {
                    'id': devis.id,
                    'numero_devis': devis.numero,
                    'total_ttc': devis.finalMontantTTC,
                    'status': devis.statut,
                    'date_creation': devis.dateCreation.toIso8601String(),
                    'client_nom': devis.client?.nom ?? 'Client non défini',
                  },
                )
                .toList();
      } else {
        // Fallback to database if DevisService is empty
        final currentUser = DatabaseAuthService.currentUser;

        String userId;
        if (currentUser != null) {
          userId = currentUser.id!;
        } else {
          // Fallback to default user like other screens
          userId = 'default_user';
        }

        devisList = await DatabaseHelper.instance.getDevisByUserId(userId);
      }

      // Calculate statistics
      final stats = _calculateStatistics(devisList);

      setState(() {
        _statistics = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statistics = _getEmptyStatistics();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des statistiques: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Map<String, dynamic> _getEmptyStatistics() {
    return {
      'totalDevis': 0,
      'totalMontant': 0.0,
      'enAttente': 0,
      'approuves': 0,
      'refuses': 0,
      'expires': 0,
      'montantApprouves': 0.0,
      'tauxApprobation': 0.0,
      'recentDevis': <Map<String, dynamic>>[],
    };
  }

  Map<String, dynamic> _calculateStatistics(
    List<Map<String, dynamic>> devisList,
  ) {
    if (devisList.isEmpty) {
      return _getEmptyStatistics();
    }

    int totalDevis = devisList.length;
    double totalMontant = 0.0;
    int enAttente = 0;
    int approuves = 0;
    int refuses = 0;
    int expires = 0;
    double montantApprouves = 0.0;

    for (var devis in devisList) {
      double totalTTC = devis['total_ttc']?.toDouble() ?? 0.0;
      totalMontant += totalTTC;

      // Count by status
      String status = devis['status'] ?? 'En attente';

      switch (status) {
        case 'En attente':
          enAttente++;
          break;
        case 'Approuvé':
          approuves++;
          montantApprouves += totalTTC;
          break;
        case 'Refusé':
          refuses++;
          break;
        case 'Expiré':
          expires++;
          break;
      }
    }

    double tauxApprobation =
        totalDevis > 0 ? (approuves / totalDevis) * 100 : 0.0;

    // Get recent devis (last 5) - create a mutable copy before sorting
    List<Map<String, dynamic>> mutableDevisList = List.from(devisList);
    mutableDevisList.sort(
      (a, b) => DateTime.parse(
        b['date_creation'],
      ).compareTo(DateTime.parse(a['date_creation'])),
    );
    List<Map<String, dynamic>> recentDevis = mutableDevisList.take(5).toList();

    return {
      'totalDevis': totalDevis,
      'totalMontant': totalMontant,
      'enAttente': enAttente,
      'approuves': approuves,
      'refuses': refuses,
      'expires': expires,
      'montantApprouves': montantApprouves,
      'tauxApprobation': tauxApprobation,
      'recentDevis': recentDevis,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapports et Statistiques'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: const Color(0xFFC1902A),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStatistics,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF121212).withOpacity(0.05),
              const Color(0xFFF5F5F5),
            ],
          ),
        ),
        child:
            _isLoading
                ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Color(0xFFC1902A),
                    ),
                  ),
                )
                : RefreshIndicator(
                  onRefresh: _loadStatistics,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Overview Cards
                        _buildOverviewCards(),
                        const SizedBox(height: 24),

                        // Status Distribution
                        _buildStatusDistribution(),
                        const SizedBox(height: 24),

                        // Financial Summary
                        _buildFinancialSummary(),
                        const SizedBox(height: 24),

                        // Performance Metrics
                        _buildPerformanceMetrics(),
                        const SizedBox(height: 24),

                        // Recent Activity
                        _buildRecentActivity(),
                      ],
                    ),
                  ),
                ),
      ),
    );
  }

  Widget _buildOverviewCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Vue d\'ensemble',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF121212),
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.6, // Balanced ratio for proper height
          children: [
            _buildStatCard(
              'Total Devis',
              '${_statistics['totalDevis'] ?? 0}',
              Icons.description,
              const Color(0xFF2196F3),
            ),
            _buildStatCard(
              'Total DH',
              '${(_statistics['totalMontant'] ?? 0.0).toStringAsFixed(0)}',
              Icons.attach_money,
              const Color(0xFF4CAF50),
            ),
            _buildStatCard(
              'En Attente',
              '${_statistics['enAttente'] ?? 0}',
              Icons.pending,
              const Color(0xFFFF9800),
            ),
            _buildStatCard(
              'Approuvés',
              '${_statistics['approuves'] ?? 0}',
              Icons.check_circle,
              const Color(0xFF8BC34A),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusDistribution() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Répartition par Statut',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF121212),
            ),
          ),
          const SizedBox(height: 16),
          _buildStatusBar(
            'En attente',
            _statistics['enAttente'] ?? 0,
            Colors.orange,
          ),
          const SizedBox(height: 8),
          _buildStatusBar(
            'Approuvés',
            _statistics['approuves'] ?? 0,
            Colors.green,
          ),
          const SizedBox(height: 8),
          _buildStatusBar('Refusés', _statistics['refuses'] ?? 0, Colors.red),
          const SizedBox(height: 8),
          _buildStatusBar('Expirés', _statistics['expires'] ?? 0, Colors.grey),
        ],
      ),
    );
  }

  Widget _buildStatusBar(String label, int count, Color color) {
    int total = _statistics['totalDevis'] ?? 0;
    double percentage = total > 0 ? (count / total) : 0.0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
            Text('$count (${(percentage * 100).toStringAsFixed(1)}%)'),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: percentage,
          backgroundColor: Colors.grey.shade200,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ],
    );
  }

  Widget _buildFinancialSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Résumé Financier',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF121212),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Montant Total',
                    style: TextStyle(color: Colors.grey),
                  ),
                  Text(
                    '${(_statistics['totalMontant'] ?? 0.0).toStringAsFixed(2)} DH',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Montant Approuvé',
                    style: TextStyle(color: Colors.grey),
                  ),
                  Text(
                    '${(_statistics['montantApprouves'] ?? 0.0).toStringAsFixed(2)} DH',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Indicateurs de Performance',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF121212),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${(_statistics['tauxApprobation'] ?? 0.0).toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const Text(
                      'Taux d\'Approbation',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${(_statistics['totalDevis'] ?? 0) > 0 ? ((_statistics['totalMontant'] ?? 0.0) / (_statistics['totalDevis'] ?? 1)).toStringAsFixed(0) : 0} DH',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple,
                      ),
                    ),
                    const Text('Montant Moyen', textAlign: TextAlign.center),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    List<Map<String, dynamic>> recentDevis = List<Map<String, dynamic>>.from(
      _statistics['recentDevis'] ?? [],
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Activité Récente',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF121212),
            ),
          ),
          const SizedBox(height: 16),
          if (recentDevis.isEmpty)
            const Center(
              child: Text(
                'Aucun devis récent',
                style: TextStyle(color: Colors.grey),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recentDevis.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final devis = recentDevis[index];
                String status = devis['status'] ?? 'En attente';
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: _getStatusColor(status).withOpacity(0.1),
                    child: Icon(
                      Icons.description,
                      color: _getStatusColor(status),
                    ),
                  ),
                  title: Text('Devis #${devis['numero_devis'] ?? 'N/A'}'),
                  subtitle: Text(devis['client_nom'] ?? 'Client non défini'),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${(devis['total_ttc']?.toDouble() ?? 0.0).toStringAsFixed(0)} DH',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _getStatusColor(status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            color: _getStatusColor(status),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'En attente':
        return Colors.orange;
      case 'Approuvé':
        return Colors.green;
      case 'Refusé':
        return Colors.red;
      case 'Expiré':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }
}
