import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/user.dart';
import '../services/database_auth_service.dart';
import '../services/database_helper.dart';
import '../services/image_service.dart';

class ProfileScreen extends StatefulWidget {
  final User? user;

  const ProfileScreen({super.key, this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers for form fields
  late TextEditingController _nomController;
  late TextEditingController _emailController;
  late TextEditingController _telephoneController;
  late TextEditingController _adresseController;
  late TextEditingController _numeroRCController;
  late TextEditingController _iceController;
  late TextEditingController _ribController;

  bool _isLoading = false;
  bool _isEditing = false;
  File? _logoFile;
  File? _signatureFile;
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _initializeUser();
  }

  void _initializeUser() {
    _currentUser = widget.user ?? DatabaseAuthService.currentUser;

    // Initialize controllers with current user data
    _nomController = TextEditingController(text: _currentUser?.nom ?? '');
    _emailController = TextEditingController(text: _currentUser?.email ?? '');
    _telephoneController = TextEditingController(
      text: _currentUser?.telephone ?? '',
    );
    _adresseController = TextEditingController(
      text: _currentUser?.adresse ?? '',
    );
    _numeroRCController = TextEditingController(
      text: _currentUser?.numeroRC ?? '',
    );
    _iceController = TextEditingController(text: _currentUser?.ice ?? '');
    _ribController = TextEditingController(text: _currentUser?.rib ?? '');
  }

  @override
  void dispose() {
    _nomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _adresseController.dispose();
    _numeroRCController.dispose();
    _iceController.dispose();
    _ribController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: const Color(0xFFC1902A),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _isEditing = !_isEditing;
              });
            },
            icon: Icon(_isEditing ? Icons.cancel : Icons.edit),
            tooltip: _isEditing ? 'Annuler' : 'Modifier',
          ),
          if (_isEditing)
            IconButton(
              onPressed: _isLoading ? null : _saveProfile,
              icon: const Icon(Icons.save),
              tooltip: 'Sauvegarder',
            ),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Profile Header with Avatar
                      _buildProfileHeader(),
                      const SizedBox(height: 30),

                      // Company Information Section
                      _buildSectionTitle('Informations de l\'entreprise'),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _nomController,
                        label: 'Nom de l\'entreprise',
                        icon: Icons.business,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Le nom de l\'entreprise est requis';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _adresseController,
                        label: 'Adresse',
                        icon: Icons.location_on,
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _numeroRCController,
                        label: 'Numéro RC',
                        icon: Icons.assignment,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _iceController,
                        label: 'ICE',
                        icon: Icons.badge,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _ribController,
                        label: 'RIB',
                        icon: Icons.account_balance,
                      ),
                      const SizedBox(height: 30),

                      // Contact Information Section
                      _buildSectionTitle('Informations de contact'),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _emailController,
                        label: 'Email',
                        icon: Icons.email,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'L\'email est requis';
                          }
                          if (!RegExp(
                            r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                          ).hasMatch(value)) {
                            return 'Format d\'email invalide';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _telephoneController,
                        label: 'Téléphone',
                        icon: Icons.phone,
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 30),

                      // Images Section
                      _buildSectionTitle('Images'),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildImageSection(
                              'Logo',
                              _currentUser?.logoUrl,
                              _logoFile,
                              _pickLogo,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildImageSection(
                              'Signature',
                              _currentUser?.signatureUrl,
                              _signatureFile,
                              _pickSignature,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),

                      // Save Button (only shown when editing)
                      if (_isEditing)
                        ElevatedButton(
                          onPressed: _isLoading ? null : _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFC1902A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Sauvegarder les modifications',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF121212),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: const Color(0xFFC1902A).withOpacity(0.2),
            backgroundImage:
                _currentUser?.logoUrl != null &&
                        _currentUser!.logoUrl!.isNotEmpty
                    ? NetworkImage(_currentUser!.logoUrl!)
                    : null,
            child:
                _currentUser?.logoUrl == null || _currentUser!.logoUrl!.isEmpty
                    ? Icon(
                      Icons.business,
                      size: 50,
                      color: const Color(0xFFC1902A),
                    )
                    : null,
          ),
          const SizedBox(height: 16),
          Text(
            _currentUser?.nom ?? 'Nom de l\'entreprise',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Color(0xFFC1902A),
            ),
          ),
          if (_currentUser?.email != null)
            Text(
              _currentUser!.email,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade300),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFFC1902A),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      enabled: _isEditing,
      validator: validator,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFFC1902A)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFC1902A), width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        filled: true,
        fillColor: _isEditing ? Colors.white : Colors.grey.shade50,
      ),
    );
  }

  Widget _buildImageSection(
    String title,
    String? currentImageUrl,
    File? newImageFile,
    VoidCallback onTap,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFFC1902A),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _isEditing ? onTap : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
              color: Colors.grey.shade50,
            ),
            child:
                newImageFile != null
                    ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(newImageFile, fit: BoxFit.cover),
                    )
                    : currentImageUrl != null && currentImageUrl.isNotEmpty
                    ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        currentImageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildImagePlaceholder(title);
                        },
                      ),
                    )
                    : _buildImagePlaceholder(title),
          ),
        ),
        if (_isEditing)
          TextButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.camera_alt, size: 16),
            label: Text('Changer $title'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFC1902A),
            ),
          ),
      ],
    );
  }

  Widget _buildImagePlaceholder(String title) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          title == 'Logo' ? Icons.business : Icons.edit,
          size: 40,
          color: Colors.grey.shade400,
        ),
        const SizedBox(height: 8),
        Text(
          _isEditing ? 'Ajouter $title' : 'Aucun $title',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
      ],
    );
  }

  Future<void> _pickLogo() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        _logoFile = File(image.path);
      });
    }
  }

  Future<void> _pickSignature() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        _signatureFile = File(image.path);
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      String? logoUrl = _currentUser?.logoUrl;
      String? signatureUrl = _currentUser?.signatureUrl;

      // Upload logo if changed
      if (_logoFile != null) {
        final logoResponse = await ImageService.instance.uploadImage(
          _logoFile!,
          folder: 'quicksoum/logos',
        );
        if (logoResponse.isSuccessful) {
          logoUrl = logoResponse.secureUrl;
        }
      }

      // Upload signature if changed
      if (_signatureFile != null) {
        final signatureResponse = await ImageService.instance.uploadImage(
          _signatureFile!,
          folder: 'quicksoum/signatures',
        );
        if (signatureResponse.isSuccessful) {
          signatureUrl = signatureResponse.secureUrl;
        }
      }

      // Create updated user object
      final updatedUser = User(
        id: _currentUser?.id,
        userId: _currentUser?.userId ?? '',
        nom: _nomController.text,
        email: _emailController.text,
        passwordHash: _currentUser?.passwordHash ?? '',
        adresse: _adresseController.text,
        telephone: _telephoneController.text,
        numeroRC: _numeroRCController.text,
        ice: _iceController.text,
        identifiantFiscal: _currentUser?.identifiantFiscal ?? '',
        rib: _ribController.text,
        logoUrl: logoUrl,
        signatureUrl: signatureUrl,
        createdAt: _currentUser?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Update user in database
      final dbHelper = DatabaseHelper.instance;
      final db = await dbHelper.database;

      await db.update(
        'users',
        updatedUser.toMap(),
        where: 'id = ?',
        whereArgs: [_currentUser?.id],
      );

      setState(() {
        _currentUser = updatedUser;
        _isEditing = false;
        _logoFile = null;
        _signatureFile = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil mis à jour avec succès'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la mise à jour: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
