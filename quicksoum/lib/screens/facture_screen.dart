import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/factures_service.dart';
import '../models/facture.dart';
import '../models/user.dart';
import 'facture_viewer_scren.dart';

class FactureScreen extends StatefulWidget {
  final User? user;

  const FactureScreen({super.key, this.user});

  @override
  State<FactureScreen> createState() => _FactureScreenState();
}

class _FactureScreenState extends State<FactureScreen> {
  List<Facture> _facturesList = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedStatus = 'Tous';

  final List<String> _statusOptions = [
    'Tous',
    'En attente',
    'Payée',
    'En retard',
    'Annulée',
  ];

  @override
  void initState() {
    super.initState();
    _loadFactures();

    // Listen for changes in FacturesService
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final facturesService = Provider.of<FacturesService>(
        context,
        listen: false,
      );
      facturesService.addListener(_onFacturesServiceChanged);
    });
  }

  @override
  void dispose() {
    final facturesService = Provider.of<FacturesService>(
      context,
      listen: false,
    );
    facturesService.removeListener(_onFacturesServiceChanged);
    super.dispose();
  }

  void _onFacturesServiceChanged() {
    if (mounted) {
      setState(() {
        _facturesList =
            Provider.of<FacturesService>(context, listen: false).factures;
      });
    }
  }

  Future<void> _loadFactures() async {
    if (widget.user?.id == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final facturesService = Provider.of<FacturesService>(
        context,
        listen: false,
      );
      await facturesService.loadFacturesFromDatabase(widget.user!.id!);

      if (mounted) {
        setState(() {
          _facturesList = facturesService.factures;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<Facture> _getFilteredFactures() {
    List<Facture> filtered = _facturesList;

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      final facturesService = Provider.of<FacturesService>(
        context,
        listen: false,
      );
      filtered = facturesService.searchFactures(_searchQuery);
    }

    // Filter by status
    if (_selectedStatus != 'Tous') {
      if (_selectedStatus == 'En retard') {
        filtered =
            filtered
                .where(
                  (facture) =>
                      facture.statut == 'En attente' &&
                      facture.dateEcheance != null &&
                      facture.dateEcheance!.isBefore(DateTime.now()),
                )
                .toList();
      } else {
        filtered =
            filtered
                .where((facture) => facture.statut == _selectedStatus)
                .toList();
      }
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Factures',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: const Color(0xFFC1902A),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Statistics Card (similar to HistoriqueDevisScreen)
          _buildStatisticsCard(),

          // Search and Filter Section
          Padding(
            padding: const EdgeInsets.all(12), // Reduced from 16 to 12
            child: Column(
              children: [
                // Search Bar
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Rechercher une facture...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ), // Reduced padding
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
                const SizedBox(height: 8), // Reduced from 12 to 8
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
                              _selectedStatus = value!;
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

          // Factures List
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildFacturesList(),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsCard() {
    final facturesService = Provider.of<FacturesService>(
      context,
      listen: false,
    );
    final stats = facturesService.getFactureStatistics();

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
                'Résumé des Factures',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF121212),
                ),
              ),
              Text(
                '${stats['total']} factures',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Status counts in a wrap layout
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildStatusChip(
                'En attente',
                stats['enAttente'].toString(),
                Colors.orange,
              ),
              _buildStatusChip(
                'Payées',
                stats['payees'].toString(),
                Colors.green,
              ),
              _buildStatusChip(
                'En retard',
                stats['enRetard'].toString(),
                Colors.red,
              ),
            ],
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
                  '${stats['totalAmount'].toStringAsFixed(2)} DH',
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

  Widget _buildStatusChip(String label, String count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            '$label: $count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFacturesList() {
    final filteredFactures = _getFilteredFactures();

    if (filteredFactures.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty || _selectedStatus != 'Tous'
                  ? 'Aucune facture trouvée avec ces critères'
                  : 'Aucune facture disponible',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
            if (_searchQuery.isEmpty && _selectedStatus == 'Tous')
              const SizedBox(height: 8),
            if (_searchQuery.isEmpty && _selectedStatus == 'Tous')
              Text(
                'Les factures apparaîtront ici une fois créées à partir des devis approuvés',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFactures,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: filteredFactures.length,
        itemBuilder: (context, index) {
          final facture = filteredFactures[index];
          return _buildFactureCard(facture);
        },
      ),
    );
  }

  Widget _buildFactureCard(Facture facture) {
    Color statusColor = _getStatusColor(facture.statut);
    final isOverdue =
        facture.statut == 'En attente' &&
        facture.dateEcheance != null &&
        facture.dateEcheance!.isBefore(DateTime.now());

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openFactureDetails(facture),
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
                    facture.numero,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF121212),
                    ),
                  ),
                  Row(
                    children: [
                      if (isOverdue)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.red.withOpacity(0.3),
                            ),
                          ),
                          child: const Text(
                            'En retard',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      if (isOverdue) const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: statusColor.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          facture.statut,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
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
                      facture.clientNom,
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
                    'Créée le ${_formatDate(facture.dateCreation)}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  if (facture.dateEcheance != null) ...[
                    const SizedBox(width: 16),
                    const Icon(Icons.schedule, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      'Échéance: ${_formatDate(facture.dateEcheance!)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isOverdue ? Colors.red : Colors.grey.shade600,
                        fontWeight:
                            isOverdue ? FontWeight.w500 : FontWeight.normal,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),

              // Amount and Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${facture.totalTTC.toStringAsFixed(2)} DH',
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
                        onPressed: () => _openFactureDetails(facture),
                        tooltip: 'Voir la facture',
                      ),
                      if (facture.statut == 'En attente')
                        IconButton(
                          icon: const Icon(Icons.payment, color: Colors.green),
                          onPressed: () => _markAsPaid(facture),
                          tooltip: 'Marquer comme payée',
                        ),
                      IconButton(
                        icon: const Icon(Icons.more_vert, color: Colors.grey),
                        onPressed: () => _showFactureMenu(facture),
                        tooltip: 'Plus d\'options',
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
      case 'Payée':
        return Colors.green;
      case 'En attente':
        return Colors.orange;
      case 'En retard':
        return Colors.red;
      case 'Annulée':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _openFactureDetails(Facture facture) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (context) =>
                FactureViewerScreen(facture: facture, user: widget.user),
      ),
    );
  }

  Future<void> _markAsPaid(Facture facture) async {
    try {
      final facturesService = Provider.of<FacturesService>(
        context,
        listen: false,
      );
      await facturesService.markAsPaid(facture.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Facture marquée comme payée'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showFactureMenu(Facture facture) {
    showModalBottomSheet(
      context: context,
      builder:
          (context) => Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: const Text('Modifier le statut'),
                  onTap: () {
                    Navigator.pop(context);
                    _changeFactureStatus(facture);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.share),
                  title: const Text('Partager'),
                  onTap: () {
                    Navigator.pop(context);
                    _shareFacture(facture);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text(
                    'Supprimer',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteFacture(facture);
                  },
                ),
              ],
            ),
          ),
    );
  }

  void _changeFactureStatus(Facture facture) {
    showDialog(
      context: context,
      builder: (context) {
        String selectedStatus = facture.statut;
        final availableStatuses = ['En attente', 'Payée', 'Annulée'];

        return AlertDialog(
          title: const Text('Modifier le statut'),
          content: DropdownButtonFormField<String>(
            value: selectedStatus,
            items:
                availableStatuses.map((status) {
                  return DropdownMenuItem(value: status, child: Text(status));
                }).toList(),
            onChanged: (value) {
              selectedStatus = value!;
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  final facturesService = Provider.of<FacturesService>(
                    context,
                    listen: false,
                  );
                  await facturesService.updateFactureStatus(
                    facture.id,
                    selectedStatus,
                  );
                  Navigator.pop(context);

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Statut mis à jour'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  Navigator.pop(context);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Erreur: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: const Text('Confirmer'),
            ),
          ],
        );
      },
    );
  }

  void _shareFacture(Facture facture) {
    // TODO: Implement PDF generation and sharing for factures
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Fonctionnalité de partage à venir'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _deleteFacture(Facture facture) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Supprimer la facture'),
            content: Text(
              'Êtes-vous sûr de vouloir supprimer la facture ${facture.numero} ?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () async {
                  try {
                    final facturesService = Provider.of<FacturesService>(
                      context,
                      listen: false,
                    );
                    await facturesService.deleteFacture(facture.id);
                    Navigator.pop(context);

                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Facture supprimée'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    Navigator.pop(context);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Erreur: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                child: const Text('Supprimer'),
              ),
            ],
          ),
    );
  }
}
