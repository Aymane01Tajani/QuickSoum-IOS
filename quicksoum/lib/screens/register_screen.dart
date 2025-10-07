import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // For kIsWeb
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:typed_data'; // For Uint8List
import '../services/database_auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _imagePicker = ImagePicker();

  // Controllers for form fields
  final _idController = TextEditingController();
  final _nomController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _adresseController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _numeroRCController = TextEditingController();
  final _iceController = TextEditingController();
  final _identifiantFiscalController = TextEditingController();
  final _ribController = TextEditingController();

  // State variables
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  File? _logoImage;
  File? _signatureImage;
  Uint8List? _logoImageBytes; // For web compatibility
  Uint8List? _signatureImageBytes; // For web compatibility
  String? _logoImageName;
  String? _signatureImageName;
  bool _isLoading = false;

  @override
  void dispose() {
    _idController.dispose();
    _nomController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _adresseController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
    _numeroRCController.dispose();
    _iceController.dispose();
    _identifiantFiscalController.dispose();
    _ribController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Validation functions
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

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Mot de passe est requis';
    }
    if (value.length < 6) {
      return 'Le mot de passe doit contenir au moins 6 caractères';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Confirmation du mot de passe est requise';
    }
    if (value != _passwordController.text) {
      return 'Les mots de passe ne correspondent pas';
    }
    return null;
  }

  // Handle logo selection
  Future<void> _selectLogo() async {
    try {
      // Show bottom sheet to choose between camera and gallery
      final ImageSource? source = await _showImageSourceBottomSheet();
      if (source == null) return;

      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        if (kIsWeb) {
          // For web, read as bytes
          final bytes = await pickedFile.readAsBytes();
          setState(() {
            _logoImageBytes = bytes;
            _logoImageName = pickedFile.name;
            _logoImage = null; // Clear file reference on web
          });
        } else {
          // For mobile/desktop, use file
          setState(() {
            _logoImage = File(pickedFile.path);
            _logoImageBytes = null; // Clear bytes on mobile
            _logoImageName = null;
          });
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Logo sélectionné avec succès'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la sélection du logo: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  } // Handle signature selection

  Future<void> _selectSignature() async {
    try {
      // Show bottom sheet to choose between camera and gallery
      final ImageSource? source = await _showImageSourceBottomSheet();
      if (source == null) return;

      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        if (kIsWeb) {
          // For web, read as bytes
          final bytes = await pickedFile.readAsBytes();
          setState(() {
            _signatureImageBytes = bytes;
            _signatureImageName = pickedFile.name;
            _signatureImage = null; // Clear file reference on web
          });
        } else {
          // For mobile/desktop, use file
          setState(() {
            _signatureImage = File(pickedFile.path);
            _signatureImageBytes = null; // Clear bytes on mobile
            _signatureImageName = null;
          });
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Signature sélectionnée avec succès'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la sélection de la signature: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Show bottom sheet to choose image source
  Future<ImageSource?> _showImageSourceBottomSheet() async {
    return await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: SafeArea(
            child: Wrap(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Sélectionner une image',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFC1902A), // Luminous gold
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildImageSourceOption(
                            icon: Icons.camera_alt,
                            label: 'Caméra',
                            onTap:
                                () =>
                                    Navigator.pop(context, ImageSource.camera),
                          ),
                          _buildImageSourceOption(
                            icon: Icons.photo_library,
                            label: 'Galerie',
                            onTap:
                                () =>
                                    Navigator.pop(context, ImageSource.gallery),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Annuler',
                          style: TextStyle(
                            color: Color(0xFF404040), // Soft gray
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Helper method to build image source option
  Widget _buildImageSourceOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5), // Off-white
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 40,
              color: const Color(0xFFC1902A), // Luminous gold
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF404040), // Soft gray
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Handle form submission
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Create registration request
      final registerRequest = RegisterRequest(
        userId: _idController.text.trim(),
        nom: _nomController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        adresse: _adresseController.text.trim(),
        telephone: _telephoneController.text.trim(),
        numeroRC: _numeroRCController.text.trim(),
        ice: _iceController.text.trim(),
        identifiantFiscal: _identifiantFiscalController.text.trim(),
        rib: _ribController.text.trim(),
        logoFile: kIsWeb ? null : _logoImage,
        signatureFile: kIsWeb ? null : _signatureImage,
        logoBytes: kIsWeb ? _logoImageBytes : null,
        signatureBytes: kIsWeb ? _signatureImageBytes : null,
        logoFileName: kIsWeb ? _logoImageName : null,
        signatureFileName: kIsWeb ? _signatureImageName : null,
      );

      // Register user
      final result = await DatabaseAuthService.register(registerRequest);

      if (mounted) {
        if (result.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );

          // Pop back to login screen - user will be automatically logged in
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'inscription: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Inscription',
          style: TextStyle(
            color: Color(0xFFC1902A), // Gold text
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.black, // Black background
        iconTheme: const IconThemeData(
          color: Color(0xFFC1902A), // Gold back button
        ),
        elevation: 0,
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
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: Scrollbar(
              controller: _scrollController,
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    const Icon(
                      Icons.person_add,
                      size: 70,
                      color: Color(0xFFC1902A), // Luminous gold
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Créer un compte',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFC1902A), // Luminous gold
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 30),

                    // ID Field
                    _buildTextField(
                      controller: _idController,
                      label: 'ID *',
                      hint: 'Entrez votre ID',
                      icon: Icons.badge,
                      validator: (value) => _validateRequired(value, 'ID'),
                    ),
                    const SizedBox(height: 16),

                    // Nom Field
                    _buildTextField(
                      controller: _nomController,
                      label: 'Nom *',
                      hint: 'Entrez votre nom complet',
                      icon: Icons.person,
                      validator: (value) => _validateRequired(value, 'Nom'),
                    ),
                    const SizedBox(height: 16),

                    // Email Field
                    _buildTextField(
                      controller: _emailController,
                      label: 'Email *',
                      hint: 'exemple@email.com',
                      icon: Icons.email,
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                    ),
                    const SizedBox(height: 16),

                    // Password Field
                    _buildTextField(
                      controller: _passwordController,
                      label: 'Mot de passe *',
                      hint: 'Entrez votre mot de passe',
                      icon: Icons.lock,
                      obscureText: _obscurePassword,
                      validator: _validatePassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: const Color(0xFF404040), // Soft gray
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Confirm Password Field
                    _buildTextField(
                      controller: _confirmPasswordController,
                      label: 'Confirmer mot de passe *',
                      hint: 'Confirmez votre mot de passe',
                      icon: Icons.lock_outline,
                      obscureText: _obscureConfirmPassword,
                      validator: _validateConfirmPassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: const Color(0xFF404040), // Soft gray
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureConfirmPassword = !_obscureConfirmPassword;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Adresse Field
                    _buildTextField(
                      controller: _adresseController,
                      label: 'Adresse *',
                      hint: 'Entrez votre adresse complète',
                      icon: Icons.location_on,
                      maxLines: 2,
                      validator: (value) => _validateRequired(value, 'Adresse'),
                    ),
                    const SizedBox(height: 16),

                    // Telephone Field
                    _buildTextField(
                      controller: _telephoneController,
                      label: 'Numéro de téléphone *',
                      hint: '+212 6XX XXXXXX',
                      icon: Icons.phone,
                      keyboardType: TextInputType.phone,
                      validator: _validatePhone,
                    ),
                    const SizedBox(height: 16),

                    // Numero RC Field
                    _buildTextField(
                      controller: _numeroRCController,
                      label: 'Numéro RC *',
                      hint: 'Numéro de Registre de Commerce',
                      icon: Icons.business,
                      validator:
                          (value) => _validateRequired(value, 'Numéro RC'),
                    ),
                    const SizedBox(height: 16),

                    // ICE Field
                    _buildTextField(
                      controller: _iceController,
                      label: 'ICE *',
                      hint: 'Identifiant Commun de l\'Entreprise',
                      icon: Icons.corporate_fare,
                      validator: (value) => _validateRequired(value, 'ICE'),
                    ),
                    const SizedBox(height: 16),

                    // Identifiant Fiscal Field
                    _buildTextField(
                      controller: _identifiantFiscalController,
                      label: 'Identifiant Fiscal *',
                      hint: 'Numéro d\'identification fiscale',
                      icon: Icons.receipt_long,
                      validator:
                          (value) =>
                              _validateRequired(value, 'Identifiant Fiscal'),
                    ),
                    const SizedBox(height: 16),

                    // RIB Field
                    _buildTextField(
                      controller: _ribController,
                      label: 'RIB *',
                      hint: 'Relevé d\'Identité Bancaire',
                      icon: Icons.account_balance,
                      validator: (value) => _validateRequired(value, 'RIB'),
                    ),
                    const SizedBox(height: 20),

                    // Logo and Signature Selection Row
                    Row(
                      children: [
                        // Logo Selection (Left)
                        Expanded(
                          flex: 1,
                          child: _buildSquareSelector(
                            title: 'Logo',
                            subtitle: 'Insérer logo',
                            icon: Icons.image,
                            image: _logoImage,
                            imageBytes: _logoImageBytes,
                            imageName: _logoImageName,
                            onTap: _selectLogo,
                            onClear: () {
                              setState(() {
                                _logoImage = null;
                                _logoImageBytes = null;
                                _logoImageName = null;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Signature Selection (Right)
                        Expanded(
                          flex: 1,
                          child: _buildSquareSelector(
                            title: 'Signature',
                            subtitle: 'Signature électronique ou cachet',
                            icon: Icons.draw,
                            image: _signatureImage,
                            imageBytes: _signatureImageBytes,
                            imageName: _signatureImageName,
                            onTap: _selectSignature,
                            onClear: () {
                              setState(() {
                                _signatureImage = null;
                                _signatureImageBytes = null;
                                _signatureImageName = null;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),

                    // Submit Button
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submitForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(
                          0xFFC1902A,
                        ), // Luminous gold
                        foregroundColor: const Color(0xFF121212), // Deep black
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 2,
                      ),
                      child:
                          _isLoading
                              ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        const Color(0xFF121212),
                                      ), // Deep black
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Text('Inscription en cours...'),
                                ],
                              )
                              : const Text(
                                'S\'inscrire',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                    ),
                    const SizedBox(height: 20),

                    // Login Link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Déjà un compte? '),
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text(
                            'Se connecter',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFC1902A), // Luminous gold
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    int maxLines = 1,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF404040)), // Soft gray
        suffixIcon: suffixIcon,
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

  Widget _buildSquareSelector({
    required String title,
    required String subtitle,
    required IconData icon,
    File? image,
    Uint8List? imageBytes,
    String? imageName,
    required VoidCallback onTap,
    required VoidCallback onClear,
  }) {
    final bool hasImage = image != null || imageBytes != null;

    return Container(
      height: 120,
      decoration: BoxDecoration(
        border: Border.all(
          color: hasImage ? const Color(0xFFC1902A) : Colors.grey.shade300,
          width: hasImage ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(10),
        color: Colors.grey.shade50,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child:
            hasImage
                ? Stack(
                  children: [
                    // Image preview
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: double.infinity,
                        height: double.infinity,
                        child:
                            kIsWeb && imageBytes != null
                                ? Image.memory(imageBytes, fit: BoxFit.cover)
                                : image != null
                                ? Image.file(image, fit: BoxFit.cover)
                                : Container(
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.image, size: 40),
                                ),
                      ),
                    ),
                    // Overlay with title and clear button
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.7),
                            Colors.transparent,
                            Colors.black.withOpacity(0.7),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: InkWell(
                        onTap: onClear,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.clear,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
                : Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        color: const Color(0xFF404040), // Soft gray
                        size: 24,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 11,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
      ),
    );
  }
}
