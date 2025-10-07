import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/devis_service.dart';
import '../services/database_auth_service.dart';
import '../services/factures_service.dart';
import '../models/user.dart';
import 'pdf_viewer_screen.dart';

class HistoriqueDevisScreen extends StatefulWidget {
  final User? user;

  const HistoriqueDevisScreen({super.key, this.user});

  @override
  State<HistoriqueDevisScreen> createState() => _HistoriqueDevisScreenState();
}

class _HistoriqueDevisScreenState extends State<HistoriqueDevisScreen> {
  List<Devis> _devisList = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedStatus = 'Tous';
  DevisService?
  _devisService; // Store reference to avoid accessing Provider in dispose

  final List<String> _statusOptions = [
    'Tous',
    'En attente',
    'Approuvé',
    'Refusé',
    'Expiré',
  ];

  @override
  void initState() {
    super.initState();
    _loadDevis();

    // Listen for changes in DevisService
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _devisService = Provider.of<DevisService>(context, listen: false);
      _devisService?.addListener(_onDevisServiceChanged);
    });
  }

  @override
  void dispose() {
    // Use stored reference instead of accessing Provider
    _devisService?.removeListener(_onDevisServiceChanged);
    super.dispose();
  }

  void _onDevisServiceChanged() {
    if (mounted) {
      setState(() {
        final devisService = Provider.of<DevisService>(context, listen: false);
        _devisList = devisService.savedDevis;
      });
    }
  }

  Future<void> _loadDevis() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final devisService = Provider.of<DevisService>(context, listen: false);

      // Get current user from auth service
      final currentUser = DatabaseAuthService.currentUser;
      if (currentUser?.id != null) {
        print('Loading devis for user: ${currentUser!.id}'); // Debug
        await devisService.loadDevisFromDatabase(currentUser.id!);
        print(
          'Loaded ${devisService.savedDevis.length} devis from database',
        ); // Debug

        setState(() {
          _devisList = devisService.savedDevis;
          _isLoading = false;
        });
      } else {
        print('No user logged in'); // Debug
        // No user logged in - show empty state
        setState(() {
          _devisList = [];
          _isLoading = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Veuillez vous connecter pour voir vos devis'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      print('Error loading devis: $e'); // Debug
      setState(() {
        _devisList = [];
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildStatisticsCard() {
    final Map<String, int> statusCounts = {};
    double totalAmount = 0;

    for (final devis in _devisList) {
      statusCounts[devis.statut] = (statusCounts[devis.statut] ?? 0) + 1;
      totalAmount += devis.finalMontantTTC;
    }

    return Container(
      margin: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Résumé',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF121212),
                ),
              ),
              Text(
                '${_devisList.length} devis',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Status counts
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                statusCounts.entries.map((entry) {
                  final color = _getStatusColor(entry.key);
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: color.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${entry.key}: ${entry.value}',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
          ),

          const SizedBox(height: 12),

          // Total amount
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFC1902A).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Montant total:',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF121212),
                  ),
                ),
                Text(
                  '${totalAmount.toStringAsFixed(2)} DH',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFC1902A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Devis> get _filteredDevis {
    return _devisList.where((devis) {
      final matchesSearch =
          devis.numero.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (devis.client?.nom ?? '').toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );

      final matchesStatus =
          _selectedStatus == 'Tous' || devis.statut == _selectedStatus;

      return matchesSearch && matchesStatus;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des Devis'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: const Color(0xFFC1902A),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDevis,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: Column(
        children: [
          // Statistics Summary
          if (_devisList.isNotEmpty) _buildStatisticsCard(),

          // Search and Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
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
                // Search Bar
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Rechercher par numéro ou client...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
                const SizedBox(height: 12),

                // Status Filter
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey.shade50,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.filter_list,
                        color: const Color(0xFFC1902A),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Statut: ',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF121212),
                        ),
                      ),
                      Expanded(
                        child: DropdownButton<String>(
                          value: _selectedStatus,
                          isExpanded: true,
                          underline: const SizedBox(),
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Color(0xFFC1902A),
                          ),
                          style: const TextStyle(
                            color: Color(0xFF121212),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          items:
                              _statusOptions.map((status) {
                                return DropdownMenuItem(
                                  value: status,
                                  child: Row(
                                    children: [
                                      if (status != 'Tous') ...[
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: _getStatusColor(status),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ] else ...[
                                        Icon(
                                          Icons.all_inclusive,
                                          size: 16,
                                          color: Colors.grey.shade600,
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      Text(status),
                                    ],
                                  ),
                                );
                              }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedStatus = value ?? 'Tous';
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Devis List
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredDevis.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                      onRefresh: _loadDevis,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredDevis.length,
                        itemBuilder: (context, index) {
                          final devis = _filteredDevis[index];
                          return _buildDevisCard(devis);
                        },
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.description_outlined,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty || _selectedStatus != 'Tous'
                ? 'Aucun devis trouvé pour cette recherche'
                : 'Aucun devis créé',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty || _selectedStatus != 'Tous'
                ? 'Essayez de modifier vos critères de recherche'
                : 'Créez votre premier devis pour commencer',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pushNamed(context, '/devis');
            },
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Nouveau Devis'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC1902A),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDevisCard(Devis devis) {
    Color statusColor = _getStatusColor(devis.statut);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openDevisDetails(devis),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    devis.numero,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF121212),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      devis.statut,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Client Info
              Row(
                children: [
                  const Icon(Icons.person, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      devis.client?.nom ?? 'Client non défini',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),

              // Date Info
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today,
                    size: 16,
                    color: Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Créé le ${_formatDate(devis.dateCreation)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Amount and Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${devis.finalMontantTTC.toStringAsFixed(2)} DH',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFC1902A),
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.visibility, color: Colors.blue),
                        onPressed: () => _openDevisDetails(devis),
                        tooltip: 'Voir le devis',
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.orange),
                        onPressed: () => _changeDevisStatus(devis),
                        tooltip: 'Changer le statut',
                      ),
                      if (devis.statut == 'Approuvé')
                        IconButton(
                          icon: const Icon(
                            Icons.receipt_long,
                            color: Colors.purple,
                          ),
                          onPressed: () => _convertToFacture(devis),
                          tooltip: 'Convertir en facture',
                        ),
                      IconButton(
                        icon: const Icon(Icons.share, color: Colors.green),
                        onPressed: () => _shareDevis(devis),
                        tooltip: 'Partager',
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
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

  void _openDevisDetails(Devis devis) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PdfViewerScreen(devis: devis, user: widget.user),
      ),
    );
  }

  void _changeDevisStatus(Devis devis) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Changer le statut de ${devis.numero}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children:
                _statusOptions
                    .where(
                      (status) => status != 'Tous' && status != devis.statut,
                    )
                    .map(
                      (status) => ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getStatusColor(
                            status,
                          ).withOpacity(0.2),
                          child: Icon(
                            Icons.circle,
                            color: _getStatusColor(status),
                            size: 16,
                          ),
                        ),
                        title: Text(status),
                        onTap: () {
                          Navigator.of(context).pop();
                          _updateDevisStatus(devis, status);
                        },
                      ),
                    )
                    .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _updateDevisStatus(Devis devis, String newStatus) async {
    try {
      final devisService = Provider.of<DevisService>(context, listen: false);
      await devisService.updateDevisStatus(devis.id, newStatus);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Statut mis à jour vers "$newStatus"'),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Reload the list to reflect changes
      _loadDevis();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la mise à jour: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _shareDevis(Devis devis) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PdfViewerScreen(devis: devis, user: widget.user),
      ),
    );
  }

  Future<void> _convertToFacture(Devis devis) async {
    // Get current user from DatabaseAuthService instead of widget.user
    final currentUser = DatabaseAuthService.currentUser;

    if (currentUser?.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Utilisateur non authentifié'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Show date picker dialog for due date
    final DateTime? selectedDueDate = await _showDueDatePicker();

    if (selectedDueDate == null) {
      // User cancelled the date picker
      return;
    }

    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder:
            (context) => const AlertDialog(
              content: Row(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(width: 20),
                  Text('Conversion en cours...'),
                ],
              ),
            ),
      );

      final facturesService = Provider.of<FacturesService>(
        context,
        listen: false,
      );

      // Use the new method with custom due date
      final factureId = await facturesService.createFactureFromDevisWithDueDate(
        devis,
        currentUser!.id!,
        selectedDueDate,
      );

      // Close loading dialog
      if (mounted) Navigator.of(context).pop();

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Facture créée avec succès! ID: $factureId\nDate d\'échéance: ${_formatDate(selectedDueDate)}',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      // Close loading dialog if still open
      if (mounted) Navigator.of(context).pop();

      // Show error message
      if (mounted) {
        final String errorMessage = e.toString();

        // Check if this is the "facture already exists" error
        if (errorMessage.contains('déjà été converti en facture') ||
            errorMessage.contains('facture existe déjà')) {
          // Show a more user-friendly dialog for this specific error
          showDialog(
            context: context,
            builder: (BuildContext context) {
              return AlertDialog(
                title: const Row(
                  children: [
                    Icon(Icons.info, color: Colors.blue),
                    SizedBox(width: 8),
                    Text('Facture existante'),
                  ],
                ),
                content: const Text(
                  'Ce devis a déjà été converti en facture.\n\nVous pouvez consulter la facture existante dans la section "Factures" de l\'application.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('D\'accord'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      // Navigate to factures screen
                      Navigator.pushNamed(context, '/factures');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC1902A),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Voir les factures'),
                  ),
                ],
              );
            },
          );
        } else {
          // Show regular error snackbar for other errors
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Erreur lors de la conversion: ${errorMessage.replaceAll('Exception: ', '')}',
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    }
  }

  // Show date picker for due date selection
  Future<DateTime?> _showDueDatePicker() async {
    final DateTime now = DateTime.now();
    final DateTime defaultDueDate = now.add(const Duration(days: 30));

    return showDialog<DateTime>(
      context: context,
      builder: (BuildContext context) {
        DateTime selectedDate = defaultDueDate;

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.calendar_today, color: Color(0xFFC1902A)),
                  SizedBox(width: 8),
                  Text('Date d\'échéance'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Sélectionnez la date d\'échéance pour cette facture:',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC1902A).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Date sélectionnée:',
                          style: TextStyle(fontWeight: FontWeight.w500),
                        ),
                        Text(
                          _formatDate(selectedDate),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFC1902A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final DateTime? pickedDate = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: now,
                        lastDate: now.add(const Duration(days: 365)),
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: Theme.of(context).colorScheme
                                  .copyWith(primary: const Color(0xFFC1902A)),
                            ),
                            child: child!,
                          );
                        },
                      );

                      if (pickedDate != null) {
                        setState(() {
                          selectedDate = pickedDate;
                        });
                      }
                    },
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('Changer la date'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC1902A),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(null),
                  child: const Text('Annuler'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(selectedDate),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC1902A),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Confirmer'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
