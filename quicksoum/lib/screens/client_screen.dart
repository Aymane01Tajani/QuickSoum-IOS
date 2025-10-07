import 'package:flutter/material.dart';
import '../models/client.dart';
import '../services/client_service.dart';

class ClientScreen extends StatefulWidget {
  const ClientScreen({super.key});

  @override
  State<ClientScreen> createState() => _ClientScreenState();
}

class _ClientScreenState extends State<ClientScreen> {
  final ClientService _clientService = ClientService();
  final _formKey = GlobalKey<FormState>();

  // Form controllers
  final _nomController = TextEditingController();
  final _emailController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _adresseController = TextEditingController();
  final _numeroRCController = TextEditingController();
  final _iceController = TextEditingController();
  final _identifiantFiscalController = TextEditingController();
  final _remiseController = TextEditingController();

  // Search functionality
  final _searchController = TextEditingController();

  List<Client> _clients = [];
  List<Client> _filteredClients = [];
  bool _isLoading = false;
  bool _showAddForm = false;
  Client? _editingClient; // Track the client being edited

  @override
  void initState() {
    super.initState();
    _loadClients();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _adresseController.dispose();
    _numeroRCController.dispose();
    _iceController.dispose();
    _identifiantFiscalController.dispose();
    _remiseController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadClients() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final clients = await _clientService.getAllClients();
      setState(() {
        _clients = clients;
        _filteredClients = clients; // Initialize filtered list
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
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

  // Filter clients based on search input
  void _filterClients(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredClients = _clients;
      } else {
        _filteredClients =
            _clients.where((client) {
              return client.nom.toLowerCase().contains(query.toLowerCase()) ||
                  (client.email?.toLowerCase().contains(query.toLowerCase()) ??
                      false) ||
                  (client.telephone?.contains(query) ?? false) ||
                  (client.adresse?.toLowerCase().contains(
                        query.toLowerCase(),
                      ) ??
                      false);
            }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true, // Allow keyboard to adjust layout
      appBar: AppBar(
        title: const Text('Gestion des Clients'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: const Color(0xFFC1902A),
        actions: [
          IconButton(
            icon: Icon(_showAddForm ? Icons.close : Icons.add),
            onPressed: () {
              setState(() {
                _showAddForm = !_showAddForm;
                if (!_showAddForm) {
                  _clearForm();
                }
              });
            },
          ),
        ],
      ),
      body:
          _showAddForm
              ? SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Container(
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
                  child: _buildAddClientForm(),
                ),
              )
              : Container(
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
                child: Column(
                  children: [
                    // Search Bar
                    _buildSearchBar(),

                    // Clients List
                    Expanded(
                      child:
                          _isLoading
                              ? const Center(
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFFC1902A),
                                  ),
                                ),
                              )
                              : _filteredClients.isEmpty
                              ? _buildEmptyState()
                              : _buildClientsList(),
                    ),
                  ],
                ),
              ),
      floatingActionButton:
          !_showAddForm
              ? FloatingActionButton(
                onPressed: () {
                  setState(() {
                    _editingClient = null; // Reset editing state for new client
                    _showAddForm = true;
                  });
                },
                backgroundColor: const Color(0xFFC1902A),
                foregroundColor: Colors.white,
                child: const Icon(Icons.person_add),
              )
              : null,
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16),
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
      child: TextField(
        controller: _searchController,
        onChanged: _filterClients,
        decoration: InputDecoration(
          hintText: 'Rechercher un client...',
          prefixIcon: const Icon(Icons.search, color: Color(0xFFC1902A)),
          suffixIcon:
              _searchController.text.isNotEmpty
                  ? IconButton(
                    icon: const Icon(Icons.clear, color: Color(0xFF404040)),
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                        _filterClients('');
                      });
                    },
                  )
                  : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildAddClientForm() {
    return Container(
      margin: const EdgeInsets.all(16),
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
      child: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _editingClient != null ? Icons.edit : Icons.person_add,
                    color: Color(0xFFC1902A),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _editingClient != null
                        ? 'Modifier Client'
                        : 'Nouveau Client',
                    style: TextStyle(
                      fontSize: 18, // Reduced from 20 to 18
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF121212),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16), // Reduced from 20 to 16
              // Required Fields
              _buildTextField(
                controller: _nomController,
                label: 'Nom du client *',
                hint: 'Entrez le nom du client',
                icon: Icons.person,
                validator: (value) => _validateRequired(value, 'Nom'),
              ),
              const SizedBox(height: 12), // Reduced from 16 to 12

              _buildTextField(
                controller: _emailController,
                label: 'Email *',
                hint: 'exemple@email.com',
                icon: Icons.email,
                keyboardType: TextInputType.emailAddress,
                validator: _validateEmail,
              ),
              const SizedBox(height: 12),

              _buildTextField(
                controller: _telephoneController,
                label: 'Téléphone *',
                hint: '+212 6XX XXXXXX',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                validator: _validatePhone,
              ),
              const SizedBox(height: 12),

              _buildTextField(
                controller: _adresseController,
                label: 'Adresse *',
                hint: 'Adresse complète',
                icon: Icons.location_on,
                validator: (value) => _validateRequired(value, 'Adresse'),
              ),
              const SizedBox(height: 12),

              _buildTextField(
                controller: _remiseController,
                label: 'Remise (%)',
                hint: 'Pourcentage de remise (ex: 10)',
                icon: Icons.percent,
                keyboardType: TextInputType.number,
                validator: _validateRemise,
              ),
              const SizedBox(height: 12),

              // Optional Fields (in a compact expandable section)
              ExpansionTile(
                title: const Text(
                  'Informations supplémentaires (optionnel)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF404040),
                  ),
                ),
                children: [
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _numeroRCController,
                    label: 'Numéro RC',
                    hint: 'Registre de commerce',
                    icon: Icons.business,
                  ),
                  const SizedBox(height: 12),

                  _buildTextField(
                    controller: _iceController,
                    label: 'ICE',
                    hint: 'Identifiant Commun de l\'Entreprise',
                    icon: Icons.numbers,
                  ),
                  const SizedBox(height: 12),

                  _buildTextField(
                    controller: _identifiantFiscalController,
                    label: 'Identifiant Fiscal',
                    hint: 'IF',
                    icon: Icons.receipt,
                  ),
                ],
              ),
              const SizedBox(height: 16), // Reduced from 24 to 16
              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _showAddForm = false;
                          _clearForm();
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFC1902A),
                        side: const BorderSide(color: Color(0xFFC1902A)),
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ), // Reduced from 16 to 14
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Annuler'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saveClient,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFC1902A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ), // Reduced from 16 to 14
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        _editingClient != null
                            ? 'Mettre à jour'
                            : 'Enregistrer',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClientsList() {
    return RefreshIndicator(
      onRefresh: _loadClients,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _filteredClients.length,
        itemBuilder: (context, index) {
          final client = _filteredClients[index];
          return _buildClientCard(client);
        },
      ),
    );
  }

  Widget _buildClientCard(Client client) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFC1902A).withOpacity(0.1),
          child: const Icon(Icons.person, color: Color(0xFFC1902A)),
        ),
        title: Text(
          client.nom,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              client.email ?? 'Email non renseigné',
              style: const TextStyle(fontSize: 14, color: Color(0xFF404040)),
            ),
            Text(
              client.telephone ?? 'Téléphone non renseigné',
              style: const TextStyle(fontSize: 14, color: Color(0xFF404040)),
            ),
            if (client.adresse != null && client.adresse!.isNotEmpty)
              Text(
                client.adresse!,
                style: const TextStyle(fontSize: 12, color: Color(0xFF666666)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              _editClient(client);
            } else if (value == 'delete') {
              _deleteClient(client);
            }
          },
          itemBuilder:
              (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 8),
                      Text('Modifier'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Supprimer', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
        ),
        onTap: () {
          _showClientDetails(client);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    final bool isSearching = _searchController.text.isNotEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSearching ? Icons.search_off : Icons.people_outline,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            isSearching ? 'Aucun résultat trouvé' : 'Aucun client trouvé',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isSearching
                ? 'Essayez de modifier votre recherche'
                : 'Ajoutez votre premier client pour commencer',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
          ),
          const SizedBox(height: 24),
          if (!isSearching)
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _editingClient = null; // Reset editing state for new client
                  _showAddForm = true;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC1902A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              icon: const Icon(Icons.person_add, color: Colors.white),
              label: const Text('Ajouter un client'),
            )
          else
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _filterClients('');
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC1902A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
              icon: const Icon(Icons.clear),
              label: const Text('Effacer la recherche'),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(fontSize: 14), // Slightly smaller text
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(fontSize: 14), // Smaller label
        hintStyle: const TextStyle(fontSize: 13), // Smaller hint
        prefixIcon: Icon(
          icon,
          color: const Color(0xFF404040),
          size: 20,
        ), // Smaller icon
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ), // Smaller radius
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFC1902A), width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ), // More compact padding
        isDense: true, // Makes the field more compact
      ),
    );
  }

  // Validation methods
  String? _validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName est requis';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email est requis';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Format d\'email invalide';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Numéro de téléphone est requis';
    }
    final phoneRegex = RegExp(r'^[0-9+\-\s]+$');
    if (!phoneRegex.hasMatch(value.trim())) {
      return 'Format de téléphone invalide';
    }
    return null;
  }

  String? _validateRemise(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Remise is optional
    }
    final remiseValue = int.tryParse(value.trim());
    if (remiseValue == null) {
      return 'La remise doit être un nombre entier';
    }
    if (remiseValue < 0 || remiseValue > 100) {
      return 'La remise doit être entre 0 et 100%';
    }
    return null;
  }

  // CRUD Operations
  Future<void> _saveClient() async {
    if (_formKey.currentState!.validate()) {
      try {
        final client = Client(
          id: _editingClient?.id, // Use existing ID if editing
          userId:
              _editingClient?.userId ??
              'default_user', // TODO: Get from authentication context
          nom: _nomController.text.trim(),
          email:
              _emailController.text.trim().isNotEmpty
                  ? _emailController.text.trim()
                  : null,
          telephone:
              _telephoneController.text.trim().isNotEmpty
                  ? _telephoneController.text.trim()
                  : null,
          adresse:
              _adresseController.text.trim().isNotEmpty
                  ? _adresseController.text.trim()
                  : null,
          remise:
              _remiseController.text.trim().isNotEmpty
                  ? int.tryParse(_remiseController.text.trim())
                  : null,
          numeroRC:
              _numeroRCController.text.trim().isNotEmpty
                  ? _numeroRCController.text.trim()
                  : null,
          ice:
              _iceController.text.trim().isNotEmpty
                  ? _iceController.text.trim()
                  : null,
          identifiantFiscal:
              _identifiantFiscalController.text.trim().isNotEmpty
                  ? _identifiantFiscalController.text.trim()
                  : null,
        );

        if (_editingClient != null) {
          // Update existing client
          await _clientService.updateClient(client);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Client modifié avec succès!'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          // Create new client
          await _clientService.saveClient(client);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Client enregistré avec succès!'),
                backgroundColor: Colors.green,
              ),
            );
          }
        }

        _clearForm();
        setState(() {
          _showAddForm = false;
          _editingClient = null; // Reset editing state
        });
        _loadClients();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur lors de l\'enregistrement: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _clearForm() {
    _nomController.clear();
    _emailController.clear();
    _telephoneController.clear();
    _adresseController.clear();
    _remiseController.clear();
    _numeroRCController.clear();
    _iceController.clear();
    _identifiantFiscalController.clear();
    _editingClient = null; // Reset editing state
  }

  void _editClient(Client client) {
    // Pre-fill the form with existing client data
    _nomController.text = client.nom;
    _emailController.text = client.email ?? '';
    _telephoneController.text = client.telephone ?? '';
    _adresseController.text = client.adresse ?? '';
    _remiseController.text = client.remise?.toString() ?? '';
    _numeroRCController.text = client.numeroRC ?? '';
    _iceController.text = client.ice ?? '';
    _identifiantFiscalController.text = client.identifiantFiscal ?? '';

    setState(() {
      _showAddForm = true;
      _editingClient = client; // Store the client being edited
    });
  }

  void _deleteClient(Client client) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Supprimer le client'),
          content: Text('Êtes-vous sûr de vouloir supprimer ${client.nom}?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();
                try {
                  if (client.id != null) {
                    await _clientService.deleteClient(client.id!);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Client supprimé avec succès'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                    _loadClients();
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Erreur lors de la suppression: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );
  }

  void _showClientDetails(Client client) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(client.nom),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Email', client.email ?? 'Non renseigné'),
              _buildDetailRow('Téléphone', client.telephone ?? 'Non renseigné'),
              _buildDetailRow('Adresse', client.adresse ?? 'Non renseignée'),
              if (client.remise != null)
                _buildDetailRow('Remise', '${client.remise}%'),
              if (client.numeroRC != null && client.numeroRC!.isNotEmpty)
                _buildDetailRow('N° RC', client.numeroRC!),
              if (client.ice != null && client.ice!.isNotEmpty)
                _buildDetailRow('ICE', client.ice!),
              if (client.identifiantFiscal != null &&
                  client.identifiantFiscal!.isNotEmpty)
                _buildDetailRow('IF', client.identifiantFiscal!),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Fermer'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF404040),
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
