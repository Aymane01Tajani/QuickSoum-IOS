import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/devis_service.dart';
import '../services/database_auth_service.dart';
import '../services/client_service.dart';
import '../models/client.dart' as ClientModel;
import 'pdf_viewer_screen.dart';

class DevisScreen extends StatefulWidget {
  const DevisScreen({super.key});

  @override
  State<DevisScreen> createState() => _DevisScreenState();
}

class _DevisScreenState extends State<DevisScreen> {
  final ClientService _clientService = ClientService();
  late DevisService _devisService;

  // Client selection
  List<ClientModel.Client> _clients = [];
  List<ClientModel.Client> _filteredClients = [];
  ClientModel.Client? _selectedClient;
  bool _isLoadingClients = false;

  // Client search functionality
  final _clientSearchController = TextEditingController();
  final _clientSearchFocusNode = FocusNode();
  bool _showClientDropdown = false;

  // Form controllers for articles form
  final _articleFormKey = GlobalKey<FormState>();
  final _articleController = TextEditingController();
  final _prixUnitaireController = TextEditingController();
  final _quantiteController = TextEditingController();

  // Form controllers for settings form
  final _settingsFormKey = GlobalKey<FormState>();
  final _tauxTVAController = TextEditingController();
  DateTime? _selectedValidityDate;

  @override
  void initState() {
    super.initState();
    // Log theme information on initialization
    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('==== 🔧 Theme Debug Info ====');
      debugPrint('Material 3: ${Theme.of(context).useMaterial3}');
      debugPrint('Primary Color: ${Theme.of(context).primaryColor}');
      debugPrint(
        'Color Scheme Surface: ${Theme.of(context).colorScheme.surface}',
      );
      debugPrint('App Bar Theme: ${Theme.of(context).appBarTheme}');
      debugPrint('Color Scheme: ${Theme.of(context).colorScheme}');
      debugPrint('===============================');
    });

    // Get the DevisService from Provider
    _devisService = Provider.of<DevisService>(context, listen: false);
    _devisService.addListener(_onDevisServiceChanged);

    // Initialize settings controllers
    _tauxTVAController.text = '20'; // Default 20%

    // Defer the initialization to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Initialize new devis when screen opens
      _devisService.startNewDevis();
      _loadClients();
    });
  }

  // Load clients from database
  Future<void> _loadClients() async {
    print('🔄 Loading clients from database...');
    setState(() {
      _isLoadingClients = true;
    });

    try {
      final clients = await _clientService.getAllClients();
      print('✅ Successfully loaded ${clients.length} clients');
      setState(() {
        _clients = clients;
        _filteredClients = clients; // Initialize filtered list
        _isLoadingClients = false;
      });
    } catch (e) {
      print('❌ Error loading clients: $e');
      setState(() {
        _isLoadingClients = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du chargement des clients: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Select client and move to next step
  void _selectClient() {
    if (_selectedClient != null) {
      print(
        '👤 Selecting client: ${_selectedClient!.nom} (ID: ${_selectedClient!.id})',
      );
      // Convert ClientModel.Client to the old Client format for DevisService
      final client = Client(
        id: _selectedClient!.id.toString(),
        nom: _selectedClient!.nom,
        email: _selectedClient!.email ?? '',
        telephone: _selectedClient!.telephone ?? '',
        adresse: _selectedClient!.adresse ?? '',
        numeroRC: _selectedClient!.numeroRC,
        ice: _selectedClient!.ice,
        identifiantFiscal: _selectedClient!.identifiantFiscal,
        remise: _selectedClient!.remise ?? 0,
      );

      // Set client in DevisService and move to next step
      _devisService.setClient(client);
      _devisService.nextStep();
      print('✅ Client set and moved to next step');
    } else {
      print('⚠️ No client selected when trying to proceed');
    }
  }

  // Filter clients based on search input
  void _filterClients(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredClients = _clients;
        _showClientDropdown = false;
      } else {
        _filteredClients =
            _clients.where((client) {
              return client.nom.toLowerCase().contains(query.toLowerCase()) ||
                  (client.email?.toLowerCase().contains(query.toLowerCase()) ??
                      false) ||
                  (client.telephone?.contains(query) ?? false);
            }).toList();
        _showClientDropdown = true;
      }
    });
  }

  // Select client from dropdown
  void _selectClientFromDropdown(ClientModel.Client client) {
    setState(() {
      _selectedClient = client;
      _clientSearchController.text = client.nom;
      _showClientDropdown = false;
    });

    // Unfocus the search field to dismiss keyboard
    _clientSearchFocusNode.unfocus();

    // Show a brief confirmation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Client "${client.nom}" sélectionné'),
        duration: const Duration(seconds: 1),
        backgroundColor: const Color(0xFFC1902A),
      ),
    );
  }

  @override
  void dispose() {
    _articleController.dispose();
    _prixUnitaireController.dispose();
    _quantiteController.dispose();
    _clientSearchController.dispose();
    _clientSearchFocusNode.dispose();
    _tauxTVAController.dispose();
    _devisService.removeListener(_onDevisServiceChanged);
    super.dispose();
  }

  void _onDevisServiceChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Log app bar color configuration using debugPrint for better visibility
    debugPrint('==== 🎨 AppBar Color Debug ====');
    debugPrint(
      'Using global theme app bar color: Color(0xFF121212) - Deep Black',
    );
    debugPrint('foregroundColor: Color(0xFFC1902A) - Gold');
    debugPrint('elevation: 0');
    debugPrint(
      'Material version: ${Theme.of(context).useMaterial3 ? "Material 3" : "Material 2"}',
    );
    debugPrint('AppBar Theme: ${Theme.of(context).appBarTheme}');
    debugPrint('==============================');

    return Scaffold(
      resizeToAvoidBottomInset: false, // Keep buttons fixed at bottom
      appBar: AppBar(
        title: const Text(
          'Nouveau Devis',
          style: TextStyle(
            color: Color(0xFFC1902A), // Gold color
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.black, // Pure black
        iconTheme: const IconThemeData(color: Color(0xFFC1902A)), // Gold icons
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            color: const Color(0xFFC1902A), // Explicit gold color for save icon
            onPressed:
                _devisService.canSaveDevis ? () => _saveDevis(context) : null,
            tooltip: 'Sauvegarder le devis',
          ),
        ],
      ),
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
        child: Stack(
          children: [
            // Main content area
            SafeArea(
              bottom:
                  false, // Don't add safe area at bottom (we'll handle it in buttons)
              child: Column(
                children: [
                  // Progress Card
                  _buildProgressCard(),

                  // Step Content - with bottom padding for buttons
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(
                        bottom: 80,
                      ), // Space for buttons
                      child: _buildStepContent(_devisService.currentStep),
                    ),
                  ),
                ],
              ),
            ),

            // Fixed navigation buttons at bottom
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(top: false, child: _buildNavigationButtons()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard() {
    return Container(
      margin: const EdgeInsets.all(12), // Reduced from 16
      padding: const EdgeInsets.all(16), // Reduced from 20
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 40, // Reduced from 50
                height: 40, // Reduced from 50
                decoration: BoxDecoration(
                  color: const Color(
                    0xFFC1902A,
                  ).withOpacity(0.1), // Luminous gold
                  borderRadius: BorderRadius.circular(20), // Reduced from 25
                ),
                child: const Icon(
                  Icons.description,
                  color: Color(0xFFC1902A), // Luminous gold
                  size: 20, // Reduced from 24
                ),
              ),
              const SizedBox(width: 12), // Reduced from 16
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Création de Devis',
                      style: TextStyle(
                        fontSize: 16, // Reduced from 18
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF121212), // Deep black
                      ),
                    ),
                    const SizedBox(height: 2), // Reduced from 4
                    Text(
                      _devisService.progressText,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF404040), // Soft gray
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 35, // Set smaller size
                height: 35,
                child: CircularProgressIndicator(
                  value: _devisService.progress,
                  backgroundColor: Colors.grey.shade300,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFFC1902A),
                  ), // Luminous gold
                  strokeWidth: 2, // Reduced from 3
                ),
              ),
            ],
          ),

          const SizedBox(height: 16), // Reduced from 20
          // Progress Steps
          Row(
            children: [
              _buildStepIndicator(
                step: DevisStep.client,
                currentStep: _devisService.currentStep,
                isCompleted: _devisService.currentClient != null,
                title: 'Client',
              ),
              Expanded(
                child: Container(
                  height: 2,
                  color:
                      _devisService.currentClient != null
                          ? const Color(0xFFC1902A)
                          : Colors.grey.shade300,
                ),
              ),
              _buildStepIndicator(
                step: DevisStep.articles,
                currentStep: _devisService.currentStep,
                isCompleted: _devisService.currentArticles.isNotEmpty,
                title: 'Articles',
              ),
              Expanded(
                child: Container(
                  height: 2,
                  color:
                      _devisService.currentArticles.isNotEmpty
                          ? const Color(0xFFC1902A)
                          : Colors.grey.shade300,
                ),
              ),
              _buildStepIndicator(
                step: DevisStep.settings,
                currentStep: _devisService.currentStep,
                isCompleted:
                    _devisService.currentStep == DevisStep.review ||
                    (_devisService.currentStep == DevisStep.settings &&
                        _devisService.currentArticles.isNotEmpty),
                title: 'Config',
              ),
              Expanded(
                child: Container(
                  height: 2,
                  color:
                      _devisService.currentStep == DevisStep.review ||
                              (_devisService.currentStep ==
                                      DevisStep.settings &&
                                  _devisService.currentArticles.isNotEmpty)
                          ? const Color(0xFFC1902A)
                          : Colors.grey.shade300,
                ),
              ),
              _buildStepIndicator(
                step: DevisStep.review,
                currentStep: _devisService.currentStep,
                isCompleted: _devisService.canSaveDevis,
                title: 'Révision',
              ),
            ],
          ),

          const SizedBox(height: 12), // Reduced from 16
          // Summary
          if (_devisService.currentArticles.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(10), // Reduced from 12
              decoration: BoxDecoration(
                color: const Color(0xFFF5F5F5), // Off-white
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_devisService.currentArticles.length} article(s)',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _devisService.currentClient?.remise != null &&
                            _devisService.currentClient!.remise > 0
                        ? '${_devisService.calculateMontantTTCAfterRemise().toStringAsFixed(2)} DH'
                        : '${_devisService.calculateMontantTTC().toStringAsFixed(2)} DH',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFC1902A), // Luminous gold
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator({
    required DevisStep step,
    required DevisStep currentStep,
    required bool isCompleted,
    required String title,
  }) {
    bool isActive = step == currentStep;
    Color color =
        isCompleted
            ? const Color(0xFFC1902A) // Luminous gold
            : isActive
            ? const Color(0xFFC1902A) // Luminous gold
            : Colors.grey.shade400;

    return Column(
      children: [
        Container(
          width: 24, // Reduced from 30
          height: 24, // Reduced from 30
          decoration: BoxDecoration(
            color: isCompleted || isActive ? color : Colors.white,
            border: Border.all(color: color, width: 2),
            borderRadius: BorderRadius.circular(12), // Reduced from 15
          ),
          child: Icon(
            isCompleted ? Icons.check : Icons.circle,
            color: isCompleted || isActive ? Colors.white : color,
            size: 12, // Reduced from 16
          ),
        ),
        const SizedBox(height: 3), // Reduced from 4
        Text(
          title,
          style: TextStyle(
            fontSize: 10, // Reduced from 12
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildStepContent(DevisStep currentStep) {
    switch (currentStep) {
      case DevisStep.client:
        return _buildClientForm();
      case DevisStep.articles:
        return _buildArticlesForm();
      case DevisStep.settings:
        return _buildSettingsForm();
      case DevisStep.review:
        return _buildReviewForm();
    }
  }

  Widget _buildClientForm() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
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
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom:
                MediaQuery.of(context).viewInsets.bottom > 0
                    ? MediaQuery.of(context).viewInsets.bottom + 20
                    : 20, // Normal padding when keyboard is hidden
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sélection du Client',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF121212),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Choisissez un client existant pour ce devis.',
                style: TextStyle(fontSize: 14, color: Color(0xFF404040)),
              ),
              const SizedBox(height: 24),

              // Client Dropdown
              if (_isLoadingClients)
                const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Color(0xFFC1902A),
                    ),
                  ),
                )
              else if (_clients.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange.shade700),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Aucun client trouvé. Ajoutez des clients dans la section "Gestion des Clients".',
                          style: TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                )
              else
                // Searchable Client Dropdown
                GestureDetector(
                  onTap: () {
                    // Dismiss dropdown when tapping outside
                    if (_showClientDropdown) {
                      setState(() {
                        _showClientDropdown = false;
                      });
                      _clientSearchFocusNode.unfocus();
                    }
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: TextFormField(
                          controller: _clientSearchController,
                          focusNode: _clientSearchFocusNode,
                          decoration: const InputDecoration(
                            labelText: 'Rechercher un client *',
                            prefixIcon: Icon(Icons.person_search),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onChanged: _filterClients,
                          onTap: () {
                            // Show dropdown when field is tapped
                            if (_clientSearchController.text.isNotEmpty) {
                              _filterClients(_clientSearchController.text);
                            }
                          },
                          validator: (value) {
                            if (_selectedClient == null) {
                              return 'Veuillez sélectionner un client';
                            }
                            return null;
                          },
                        ),
                      ),

                      // Dropdown list of filtered clients
                      if (_showClientDropdown && _filteredClients.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          // Responsive height based on available space and keyboard
                          constraints: BoxConstraints(
                            maxHeight:
                                MediaQuery.of(context).viewInsets.bottom > 0
                                    ? 100 // Even smaller when keyboard is visible
                                    : 200, // Normal size when keyboard is hidden
                          ),
                          child: Scrollbar(
                            child: ListView.builder(
                              shrinkWrap: true,
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: _filteredClients.length,
                              itemBuilder: (context, index) {
                                final client = _filteredClients[index];
                                return InkWell(
                                  onTap:
                                      () => _selectClientFromDropdown(client),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                          color: Colors.grey.shade200,
                                          width: 0.5,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          client.nom,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 16,
                                          ),
                                        ),
                                        if (client.email?.isNotEmpty == true ||
                                            client.telephone?.isNotEmpty ==
                                                true)
                                          const SizedBox(height: 4),
                                        if (client.email?.isNotEmpty == true ||
                                            client.telephone?.isNotEmpty ==
                                                true)
                                          Text(
                                            [
                                              if (client.email?.isNotEmpty ==
                                                  true)
                                                client.email!,
                                              if (client
                                                      .telephone
                                                      ?.isNotEmpty ==
                                                  true)
                                                client.telephone!,
                                            ].join(' • '),
                                            style: TextStyle(
                                              color: Colors.grey.shade600,
                                              fontSize: 12,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

              // Show selected client details
              if (_selectedClient != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Client sélectionné:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (_selectedClient!.email != null &&
                          _selectedClient!.email!.isNotEmpty)
                        Text(
                          'Email: ${_selectedClient!.email}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      if (_selectedClient!.telephone != null &&
                          _selectedClient!.telephone!.isNotEmpty)
                        Text(
                          'Téléphone: ${_selectedClient!.telephone}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      if (_selectedClient!.remise != null &&
                          _selectedClient!.remise! > 0)
                        Text(
                          'Remise: ${_selectedClient!.remise}%',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildArticlesForm() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Scrollable content area
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom:
                    MediaQuery.of(context).viewInsets.bottom > 0
                        ? MediaQuery.of(context).viewInsets.bottom + 20
                        : 20, // Normal padding when keyboard is hidden
              ),
              child: Column(
                children: [
                  // Articles Input Form
                  Container(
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
                    child: Form(
                      key: _articleFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header with title and add button
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Ajouter un Article',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF121212), // Deep black
                                  ),
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed: _addArticle,
                                icon: const Icon(
                                  Icons.add,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                label: const Text(
                                  'Ajouter',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFC1902A),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Ajoutez les articles et services pour ce devis.',
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF404040), // Soft gray
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Article Field
                          _buildTextField(
                            controller: _articleController,
                            label: 'Article *',
                            hint: 'Ex: Consultation technique',
                            icon: Icons.inventory_2,
                            validator:
                                (value) => _validateRequired(value, 'Article'),
                          ),
                          const SizedBox(height: 16),

                          // Quantité Field
                          _buildTextField(
                            controller: _quantiteController,
                            label: 'Quantité *',
                            hint: 'Ex: 1',
                            icon: Icons.numbers,
                            keyboardType: TextInputType.number,
                            validator: _validateQuantite,
                          ),
                          const SizedBox(height: 16),

                          // Prix Unitaire Field
                          _buildTextField(
                            controller: _prixUnitaireController,
                            label: 'Prix unitaire (DH) *',
                            hint: 'Ex: 1000',
                            icon: Icons.monetization_on,
                            keyboardType: TextInputType.number,
                            validator: _validatePrixUnitaire,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Articles List
                  if (_devisService.currentArticles.isNotEmpty) ...[
                    Container(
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
                          Row(
                            children: [
                              const Icon(
                                Icons.list_alt,
                                color: Color(0xFFC1902A),
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Articles Ajoutés (${_devisService.currentArticles.length})',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF121212), // Deep black
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Articles Cards
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _devisService.currentArticles.length,
                            separatorBuilder:
                                (context, index) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final article =
                                  _devisService.currentArticles[index];
                              return _buildArticleCard(article, index);
                            },
                          ),

                          const SizedBox(height: 16),

                          // Total Summary
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F5F5), // Off-white
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total HT:',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF121212),
                                  ),
                                ),
                                Text(
                                  '${_devisService.calculateMontantHT().toStringAsFixed(2)} DH',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFC1902A), // Luminous gold
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    // Empty State
                    Container(
                      padding: const EdgeInsets.all(40),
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
                      child: const Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 64,
                              color: Color(0xFF404040),
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Aucun article ajouté',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF404040),
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Ajoutez des articles pour continuer',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF404040),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsForm() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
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
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom:
                MediaQuery.of(context).viewInsets.bottom > 0
                    ? MediaQuery.of(context).viewInsets.bottom + 20
                    : 20, // Normal padding when keyboard is hidden
          ),
          child: Form(
            key: _settingsFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Configuration du Devis',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF121212),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Configurez le taux de TVA et la date de validité pour ce devis.',
                  style: TextStyle(fontSize: 14, color: Color(0xFF404040)),
                ),
                const SizedBox(height: 24),

                // TVA Rate Field
                _buildTextField(
                  controller: _tauxTVAController,
                  label: 'Taux de TVA (%)',
                  hint: 'Ex: 20 pour 20%',
                  icon: Icons.percent,
                  keyboardType: TextInputType.number,
                  validator: _validateTVARate,
                ),
                const SizedBox(height: 16),

                // Validity Date Field
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ListTile(
                    leading: Icon(
                      Icons.calendar_today,
                      color: const Color(0xFF404040),
                    ),
                    title: Text(
                      _selectedValidityDate != null
                          ? 'Date de validité: ${_selectedValidityDate!.day.toString().padLeft(2, '0')}/${_selectedValidityDate!.month.toString().padLeft(2, '0')}/${_selectedValidityDate!.year}'
                          : 'Sélectionner la date de validité (optionnel)',
                      style: TextStyle(
                        color:
                            _selectedValidityDate != null
                                ? Colors.black
                                : Colors.grey.shade600,
                        fontSize: 16,
                      ),
                    ),
                    trailing:
                        _selectedValidityDate != null
                            ? IconButton(
                              icon: Icon(
                                Icons.clear,
                                color: Colors.grey.shade600,
                              ),
                              onPressed: () {
                                setState(() {
                                  _selectedValidityDate = null;
                                  _devisService.setDateValidite(null);
                                });
                              },
                            )
                            : null,
                    onTap: _selectValidityDate,
                  ),
                ),
                const SizedBox(height: 24),

                // Info boxes
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue.shade700),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Information:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.blue.shade800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '• Laissez le taux de TVA vide si aucune TVA ne s\'applique\n• Si aucune date n\'est sélectionnée, la validité sera de 30 jours',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReviewForm() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          bottom:
              MediaQuery.of(context).viewInsets.bottom > 0
                  ? MediaQuery.of(context).viewInsets.bottom + 20
                  : 20, // Normal padding when keyboard is hidden
        ),
        child: Column(
          children: [
            // Client Information Card
            Container(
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
                  Row(
                    children: [
                      Icon(
                        Icons.person,
                        color: const Color(0xFFC1902A),
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Informations Client',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF121212),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (_devisService.currentClient != null) ...[
                    _buildInfoRow('Nom', _devisService.currentClient!.nom),
                    _buildInfoRow(
                      'Téléphone',
                      _devisService.currentClient!.telephone,
                    ),
                    _buildInfoRow('Email', _devisService.currentClient!.email),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Articles Information Card
            Container(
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
                  Row(
                    children: [
                      Icon(
                        Icons.inventory_2,
                        color: const Color(0xFFC1902A),
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Articles (${_devisService.currentArticles.length})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF121212),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (_devisService.currentArticles.isNotEmpty) ...[
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _devisService.currentArticles.length,
                      separatorBuilder: (context, index) => const Divider(),
                      itemBuilder: (context, index) {
                        final article = _devisService.currentArticles[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Text(
                                  article.designation,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  'Qté: ${article.quantite % 1 == 0 ? article.quantite.toInt().toString() : article.quantite.toString()}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  '${article.prixUnitaire.toStringAsFixed(2)} DH',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  '${article.montantHT.toStringAsFixed(2)} DH',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFC1902A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Total Summary Card
            Container(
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
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calculate,
                        color: const Color(0xFFC1902A),
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Récapitulatif',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF121212),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _buildTotalRow(
                    'Total HT',
                    '${_devisService.calculateMontantHT().toStringAsFixed(2)} DH',
                  ),
                  // Show remise if client has discount
                  if (_devisService.currentClient?.remise != null &&
                      _devisService.currentClient!.remise > 0) ...[
                    _buildTotalRow(
                      'Remise (${_devisService.currentClient!.remise}%)',
                      '- ${_devisService.calculateRemiseAmount().toStringAsFixed(2)} DH',
                      isDiscount: true,
                    ),
                    _buildTotalRow(
                      'Total HT après remise',
                      '${_devisService.calculateMontantHTAfterRemise().toStringAsFixed(2)} DH',
                    ),
                    _buildTotalRow(
                      'TVA (${(_devisService.tauxTVA != null ? (_devisService.tauxTVA! * 100).toStringAsFixed(0) : '0')}%)',
                      '${_devisService.calculateMontantTVAAfterRemise().toStringAsFixed(2)} DH',
                    ),
                  ] else ...[
                    _buildTotalRow(
                      'TVA (${(_devisService.tauxTVA != null ? (_devisService.tauxTVA! * 100).toStringAsFixed(0) : '0')}%)',
                      '${_devisService.calculateMontantTVA().toStringAsFixed(2)} DH',
                    ),
                  ],
                  const Divider(thickness: 2),
                  _buildTotalRow(
                    'Total TTC',
                    _devisService.currentClient?.remise != null &&
                            _devisService.currentClient!.remise > 0
                        ? '${_devisService.calculateMontantTTCAfterRemise().toStringAsFixed(2)} DH'
                        : '${_devisService.calculateMontantTTC().toStringAsFixed(2)} DH',
                    isTotal: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey, width: 0.2)),
      ),
      child: Row(
        children: [
          // Previous Button
          if (_devisService.currentStep != DevisStep.client)
            Expanded(
              child: OutlinedButton(
                onPressed: () => _devisService.previousStep(),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(
                    color: Color(0xFFC1902A),
                  ), // Luminous gold
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Précédent',
                  style: TextStyle(
                    color: Color(0xFFC1902A), // Luminous gold
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

          if (_devisService.currentStep != DevisStep.client)
            const SizedBox(width: 16),

          // Next Button
          Expanded(
            child: ElevatedButton(
              onPressed:
                  _canProceed(_devisService)
                      ? () => _handleNextStep(_devisService)
                      : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: const Color(0xFFC1902A), // Luminous gold
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                _getNextButtonText(_devisService.currentStep),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFC1902A), // Luminous gold
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _canProceed(DevisService devisService) {
    switch (devisService.currentStep) {
      case DevisStep.client:
        return _selectedClient !=
            null; // Check local selection instead of service
      case DevisStep.articles:
        return devisService.canProceedFromArticles;
      case DevisStep.settings:
        return true; // Settings are optional, always can proceed
      case DevisStep.review:
        return devisService.canSaveDevis;
    }
  }

  String _getNextButtonText(DevisStep currentStep) {
    switch (currentStep) {
      case DevisStep.client:
        return 'Suivant';
      case DevisStep.articles:
        return 'Configuration';
      case DevisStep.settings:
        return 'Réviser';
      case DevisStep.review:
        return 'Générer PDF';
    }
  }

  void _handleNextStep(DevisService devisService) {
    if (devisService.currentStep == DevisStep.review) {
      _generatePDFPreview();
    } else if (devisService.currentStep == DevisStep.settings) {
      _saveSettingsAndProceed();
    } else if (devisService.currentStep == DevisStep.client) {
      // Call the client selection method
      _selectClient();
    } else {
      // For demo purposes, add dummy data to proceed
      if (devisService.currentStep == DevisStep.articles &&
          devisService.currentArticles.isEmpty) {
        _addDummyArticle(devisService);
      }
      devisService.nextStep();
    }
  }

  void _addDummyArticle(DevisService devisService) {
    final article = Article(
      id: 'A001',
      designation: 'Service de consultation',
      description: 'Consultation technique et analyse',
      quantite: 1,
      prixUnitaire: 1000,
      unite: 'service',
    );
    devisService.addArticle(article);
  }

  void _saveDevis(BuildContext context) async {
    try {
      final currentUser = DatabaseAuthService.currentUser;
      if (currentUser?.id == null) {
        throw Exception('Utilisateur non connecté');
      }

      final devisId = await _devisService.saveDevis(userId: currentUser!.id!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Devis sauvegardé avec l\'ID: $devisId'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la sauvegarde: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Form helper methods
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
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF404040)), // Soft gray
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Color(0xFFC1902A),
            width: 2,
          ), // Luminous gold
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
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

  String? _validatePrixUnitaire(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Prix unitaire est requis';
    }
    final prix = double.tryParse(value.trim());
    if (prix == null) {
      return 'Prix doit être un nombre valide';
    }
    if (prix <= 0) {
      return 'Prix doit être supérieur à 0';
    }
    return null;
  }

  String? _validateQuantite(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Quantité est requise';
    }
    final quantite = double.tryParse(value.trim());
    if (quantite == null) {
      return 'Quantité doit être un nombre valide';
    }
    if (quantite <= 0) {
      return 'Quantité doit être supérieure à 0';
    }
    return null;
  }

  String? _validateTVARate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // TVA rate is optional
    }
    final taux = double.tryParse(value.trim());
    if (taux == null) {
      return 'Le taux doit être un nombre valide';
    }
    if (taux < 0 || taux > 100) {
      return 'Le taux doit être entre 0 et 100';
    }
    return null;
  }

  // Date picker for validity date
  Future<void> _selectValidityDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _selectedValidityDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: const Color(0xFFC1902A), // Gold color
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedValidityDate) {
      setState(() {
        _selectedValidityDate = picked;
        _devisService.setDateValidite(picked);
      });
    }
  }

  // Save settings when moving to review
  void _saveSettingsAndProceed() {
    if (_settingsFormKey.currentState!.validate()) {
      // Update TVA rate
      final tauxText = _tauxTVAController.text.trim();
      print('🔧 Settings Debug: TVA input text = "$tauxText"');

      if (tauxText.isNotEmpty) {
        final taux = double.tryParse(tauxText);
        if (taux != null) {
          final tauxDecimal = taux / 100; // Convert percentage to decimal
          print('🔧 Settings Debug: Setting TVA to $tauxDecimal (${taux}%)');
          _devisService.setTauxTVA(tauxDecimal);
        }
      } else {
        print('🔧 Settings Debug: Setting TVA to null (no TVA)');
        _devisService.setTauxTVA(null); // No TVA
      }

      print(
        '🔧 Settings Debug: Current service TVA = ${_devisService.tauxTVA}',
      );

      // Date is already set via the date picker
      _devisService.nextStep();
    }
  } // Add article method

  void _addArticle() {
    if (_articleFormKey.currentState!.validate()) {
      final article = Article(
        id: 'A${DateTime.now().millisecondsSinceEpoch}',
        designation: _articleController.text.trim(),
        description: _articleController.text.trim(),
        quantite: double.parse(_quantiteController.text.trim()),
        prixUnitaire: double.parse(_prixUnitaireController.text.trim()),
        unite: 'unité', // Default unit
      );

      _devisService.addArticle(article);

      // Clear form
      _articleController.clear();
      _quantiteController.clear();
      _prixUnitaireController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Article ajouté avec succès!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  // Build article card
  Widget _buildArticleCard(Article article, int index) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          // Article Icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFC1902A).withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.inventory_2,
              color: Color(0xFFC1902A),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          // Article Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.designation,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF121212),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Quantité: ${article.quantite % 1 == 0 ? article.quantite.toInt().toString() : article.quantite.toString()}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF404040),
                  ),
                ),
              ],
            ),
          ),

          // Price and Actions
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${article.prixUnitaire.toStringAsFixed(2)} DH',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFC1902A),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Edit Button
                  GestureDetector(
                    onTap: () => _editArticle(index, article),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Icon(
                        Icons.edit,
                        size: 16,
                        color: Colors.blue.shade600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Delete Button
                  GestureDetector(
                    onTap: () => _removeArticle(index),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.red.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Icon(
                        Icons.delete,
                        size: 16,
                        color: Colors.red.shade600,
                      ),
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

  // Edit article method
  void _editArticle(int index, Article article) {
    _articleController.text = article.designation;
    _quantiteController.text =
        article.quantite % 1 == 0
            ? article.quantite.toInt().toString()
            : article.quantite.toString();
    _prixUnitaireController.text = article.prixUnitaire.toString();

    // Remove the article and let the user add it again with new values
    _devisService.removeArticle(index);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Article prêt pour modification'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  // Remove article method
  void _removeArticle(int index) {
    _devisService.removeArticle(index);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Article supprimé'),
        backgroundColor: Colors.red,
      ),
    );
  }

  // Helper methods for review form
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF404040),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, color: Color(0xFF121212)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalRow(
    String label,
    String value, {
    bool isTotal = false,
    bool isDiscount = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
              color:
                  isDiscount
                      ? Colors.red.shade700
                      : isTotal
                      ? const Color(0xFF121212)
                      : const Color(0xFF404040),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 18 : 14,
              fontWeight: FontWeight.bold,
              color:
                  isDiscount
                      ? Colors.red.shade700
                      : isTotal
                      ? const Color(0xFFC1902A)
                      : const Color(0xFF121212),
            ),
          ),
        ],
      ),
    );
  }

  // PDF generation methods
  void _generatePDFPreview() async {
    try {
      print('🔧 PDF Debug: Starting PDF generation');
      print('🔧 PDF Debug: Current service TVA = ${_devisService.tauxTVA}');

      // First save the devis if not already saved
      if (_devisService.currentDevis == null) {
        final currentUser = DatabaseAuthService.currentUser;
        if (currentUser?.id == null) {
          throw Exception('Utilisateur non connecté');
        }

        print('🔧 PDF Debug: Saving devis with TVA = ${_devisService.tauxTVA}');
        final devisId = await _devisService.saveDevis(
          userId: currentUser!.id!,
          notes: 'Devis généré automatiquement',
        );
        print('Devis saved with ID: $devisId');
      }

      final currentDevis = _devisService.currentDevis;
      if (currentDevis != null) {
        // Navigate to PDF viewer screen
        Navigator.of(context).push(
          MaterialPageRoute(
            builder:
                (context) => PdfViewerScreen(
                  devis: currentDevis,
                  user: DatabaseAuthService.currentUser,
                ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur: Impossible de créer le devis'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la génération: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
