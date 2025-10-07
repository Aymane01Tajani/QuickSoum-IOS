import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/devis_service.dart';
import '../services/database_auth_service.dart';
import 'devis_screen.dart';
import 'client_screen.dart';
import 'historique_devis_screen.dart';
import 'rapport_screen.dart';
import 'facture_screen.dart';
import 'profile_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Real data from database
  List<Devis> _allDevis = [];
  bool _isLoading = true;
  Map<String, int> _statistics = {
    'total': 0,
    'enAttente': 0,
    'approuves': 0,
    'refuses': 0,
    'expires': 0,
  };

  final List<Map<String, dynamic>> _quickActions = [
    {
      'title': 'Nouveau Devis',
      'icon': Icons.add_circle,
      'color': Colors.blue,
      'description': 'Créer un nouveau devis',
    },
    {
      'title': 'Mes Devis',
      'icon': Icons.description,
      'color': Colors.green,
      'description': 'Voir tous les devis',
    },
    {
      'title': 'Clients',
      'icon': Icons.people,
      'color': Colors.orange,
      'description': 'Gérer les clients',
    },
    {
      'title': 'Factures',
      'icon': Icons.receipt_long,
      'color': Colors.teal,
      'description': 'Gérer les factures',
    },
    {
      'title': 'Rapports',
      'icon': Icons.analytics,
      'color': Colors.purple,
      'description': 'Voir les statistiques',
    },
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );

    _animationController.forward();

    // Load real data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRealData();
    });
  }

  Future<void> _loadRealData() async {
    try {
      final devisService = Provider.of<DevisService>(context, listen: false);
      final currentUser = DatabaseAuthService.currentUser;
      String userId = currentUser?.id ?? 'default_user';

      await devisService.loadDevisFromDatabase(userId);

      setState(() {
        _allDevis = devisService.savedDevis;
        _calculateStatistics();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _calculateStatistics() {
    _statistics = {
      'total': _allDevis.length,
      'enAttente': _allDevis.where((d) => d.statut == 'En attente').length,
      'approuves': _allDevis.where((d) => d.statut == 'Approuvé').length,
      'refuses': _allDevis.where((d) => d.statut == 'Refusé').length,
      'expires': _allDevis.where((d) => d.statut == 'Expiré').length,
    };
  }

  List<Devis> get _recentDevis {
    List<Devis> sorted = List.from(_allDevis);
    sorted.sort((a, b) => b.dateCreation.compareTo(a.dateCreation));
    return sorted.take(3).toList();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QuickSoum'),
        backgroundColor: const Color(0xFF121212), // Deep black
        foregroundColor: const Color(0xFFC1902A), // Luminous gold
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              _showLogoutConfirmation();
            },
          ),
        ],
      ),
      drawer: _buildDrawer(),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(
                0xFF121212,
              ).withOpacity(0.05), // Very light deep black
              const Color(0xFFF5F5F5), // Off-white
            ],
          ),
        ),
        child: RefreshIndicator(
          onRefresh: _refreshData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome Section
                    _buildWelcomeSection(),
                    const SizedBox(height: 24),

                    // Quick Stats
                    _buildQuickStats(),
                    const SizedBox(height: 24),

                    // Quick Actions
                    _buildQuickActions(),
                    const SizedBox(height: 24),

                    // Recent Quotes
                    _buildRecentQuotes(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _createNewQuote();
        },
        backgroundColor: const Color(0xFFC1902A), // Luminous gold
        foregroundColor: const Color(0xFF121212), // Deep black
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildWelcomeSection() {
    final currentUser = DatabaseAuthService.currentUser;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            Colors.white.withOpacity(0.9),
          ], // White gradient
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.3), // Grey shadow
            spreadRadius: 1,
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(22.5),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22.5),
                  child:
                      currentUser?.logoUrl != null &&
                              currentUser!.logoUrl!.isNotEmpty
                          ? Image.network(
                            currentUser.logoUrl!,
                            width: 45,
                            height: 45,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.business,
                                color: Colors.grey,
                                size: 24,
                              );
                            },
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return const Center(
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.grey,
                                  ),
                                ),
                              );
                            },
                          )
                          : const Icon(
                            Icons.business,
                            color: Colors.grey,
                            size: 24,
                          ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bienvenue ${currentUser?.nom ?? 'Utilisateur'}!',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Gérez vos devis & factures facilement et efficacement',
                      style: TextStyle(
                        color: Colors.black.withOpacity(0.7),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Aujourd\'hui: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
            style: TextStyle(
              color: Colors.black.withOpacity(0.6),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    // Get current month name in French
    const List<String> monthNames = [
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Décembre',
    ];
    final String currentMonth = monthNames[DateTime.now().month - 1];

    // Calculate current month devis
    final now = DateTime.now();
    final currentMonthDevis =
        _allDevis
            .where(
              (devis) =>
                  devis.dateCreation.year == now.year &&
                  devis.dateCreation.month == now.month,
            )
            .length;

    if (_isLoading) {
      return const Row(
        children: [Expanded(child: Center(child: CircularProgressIndicator()))],
      );
    }

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Devis $currentMonth',
            '$currentMonthDevis',
            Icons.description,
            Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'En attente',
            '${_statistics['enAttente']}',
            Icons.pending,
            Colors.orange,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Approuvés',
            '${_statistics['approuves']}',
            Icons.check_circle,
            Colors.blue,
          ),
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
      padding: const EdgeInsets.all(16),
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
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Actions rapides',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.3, // Increased from 1.5 to give more height
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: _quickActions.length,
          itemBuilder: (context, index) {
            final action = _quickActions[index];
            return _buildActionCard(action);
          },
        ),
      ],
    );
  }

  Widget _buildActionCard(Map<String, dynamic> action) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          _handleActionTap(action['title']);
        },
        child: Padding(
          padding: const EdgeInsets.all(12), // Reduced from 16 to 12
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min, // Added to prevent overflow
            children: [
              Icon(
                action['icon'],
                size: 32, // Reduced from 36 to 32
                color: action['color'],
              ),
              const SizedBox(height: 6), // Reduced from 8 to 6
              Text(
                action['title'],
                style: const TextStyle(
                  fontSize: 14, // Reduced from 16 to 14
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                maxLines: 2, // Added max lines
                overflow: TextOverflow.ellipsis, // Added overflow handling
              ),
              const SizedBox(height: 2), // Reduced from 4 to 2
              Flexible(
                // Wrapped in Flexible to prevent overflow
                child: Text(
                  action['description'],
                  style: const TextStyle(
                    fontSize: 11, // Reduced from 12 to 11
                    color: Colors.grey,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2, // Added max lines
                  overflow: TextOverflow.ellipsis, // Added overflow handling
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentQuotes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Devis récents',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            TextButton(
              onPressed: () {
                _showAllQuotes();
              },
              child: const Text('Voir tout'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else if (_recentDevis.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.description_outlined,
                  size: 48,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'Aucun devis créé',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Créez votre premier devis pour commencer',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _createNewQuote,
                  icon: const Icon(Icons.add),
                  label: const Text('Nouveau Devis'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC1902A),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _recentDevis.length,
            itemBuilder: (context, index) {
              final devis = _recentDevis[index];
              return _buildDevisCard(devis);
            },
          ),
      ],
    );
  }

  Widget _buildDevisCard(Devis devis) {
    Color statusColor = _getStatusColor(devis.statut);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withOpacity(0.1),
          child: Icon(Icons.description, color: statusColor),
        ),
        title: Text(devis.client?.nom ?? 'Client non défini'),
        subtitle: Text('${devis.numero} • ${_formatDate(devis.dateCreation)}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${devis.finalMontantTTC.toStringAsFixed(0)} DH',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                devis.statut,
                style: TextStyle(color: statusColor, fontSize: 12),
              ),
            ),
          ],
        ),
        onTap: () {
          _openDevisDetails(devis);
        },
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Approuvé':
        return Colors.green;
      case 'En attente':
        return Colors.orange;
      case 'Refusé':
        return Colors.red;
      case 'Expiré':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF121212),
                  const Color(0xFF404040),
                ], // Deep black to soft gray
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC1902A), // Luminous gold
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: Image.asset(
                      'assets/logo.png',
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.business,
                          color: Color(0xFF121212), // Deep black
                          size: 30,
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'QuickSoum',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Accueil'),
            onTap: () {
              Navigator.pop(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.add_circle),
            title: const Text('Nouveau Devis'),
            onTap: () {
              Navigator.pop(context);
              _createNewQuote();
            },
          ),
          ListTile(
            leading: const Icon(Icons.description),
            title: const Text('Mes Devis'),
            onTap: () {
              Navigator.pop(context);
              _showAllQuotes();
            },
          ),
          ListTile(
            leading: const Icon(Icons.receipt_long),
            title: const Text('Factures'),
            onTap: () {
              Navigator.pop(context);
              _showFactures();
            },
          ),
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('Clients'),
            onTap: () {
              Navigator.pop(context);
              _showClients();
            },
          ),
          ListTile(
            leading: const Icon(Icons.analytics),
            title: const Text('Rapports'),
            onTap: () {
              Navigator.pop(context);
              _showReports();
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Paramètres'),
            onTap: () {
              Navigator.pop(context);
              _showSettings();
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Déconnexion'),
            onTap: () {
              Navigator.pop(context);
              _showLogoutConfirmation();
            },
          ),
        ],
      ),
    );
  }

  // Action handlers
  void _handleActionTap(String actionTitle) {
    if (actionTitle == 'Nouveau Devis') {
      _createNewQuote();
    } else if (actionTitle == 'Clients') {
      _showClients();
    } else if (actionTitle == 'Mes Devis') {
      _showAllQuotes();
    } else if (actionTitle == 'Factures') {
      _showFactures();
    } else if (actionTitle == 'Rapports') {
      _showReports();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Action: $actionTitle'),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  void _createNewQuote() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const DevisScreen()),
    );
  }

  void _openDevisDetails(Devis devis) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HistoriqueDevisScreen(user: null),
      ),
    );
  }

  void _showAllQuotes() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const HistoriqueDevisScreen()),
    );
  }

  void _showClients() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ClientScreen()),
    );
  }

  void _showFactures() {
    final currentUser = DatabaseAuthService.currentUser;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => FactureScreen(user: currentUser)),
    );
  }

  void _showReports() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RapportScreen()),
    );
  }

  void _showSettings() {
    final currentUser = DatabaseAuthService.currentUser;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ProfileScreen(user: currentUser)),
    );
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Déconnexion'),
          content: const Text('Êtes-vous sûr de vouloir vous déconnecter?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog first
                _performLogout();
              },
              child: const Text('Déconnexion'),
            ),
          ],
        );
      },
    );
  }

  void _performLogout() async {
    try {
      // Clear current user session using the auth service
      await DatabaseAuthService.logout();

      // The AuthWrapper will automatically handle navigation to LoginScreen
      // when it detects the auth state change
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la déconnexion: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _refreshData() async {
    await _loadRealData();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Données actualisées')));
    }
  }
}
