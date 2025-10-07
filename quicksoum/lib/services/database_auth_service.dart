import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../models/user.dart';
import '../services/database_helper.dart';
import '../services/image_service.dart';
import '../services/email_service.dart';

class AuthResult {
  final bool success;
  final String message;
  final User? user;

  AuthResult({required this.success, required this.message, this.user});
}

class RegisterRequest {
  final String userId;
  final String nom;
  final String email;
  final String password;
  final String adresse;
  final String telephone;
  final String numeroRC;
  final String ice;
  final String identifiantFiscal;
  final String rib;
  final File? logoFile;
  final File? signatureFile;
  final Uint8List? logoBytes;
  final Uint8List? signatureBytes;
  final String? logoFileName;
  final String? signatureFileName;

  RegisterRequest({
    required this.userId,
    required this.nom,
    required this.email,
    required this.password,
    required this.adresse,
    required this.telephone,
    required this.numeroRC,
    required this.ice,
    required this.identifiantFiscal,
    required this.rib,
    this.logoFile,
    this.signatureFile,
    this.logoBytes,
    this.signatureBytes,
    this.logoFileName,
    this.signatureFileName,
  });
}

class DatabaseAuthService {
  // Current user data
  static User? _currentUser;
  static bool _isLoggedIn = false;

  // Stream controller for authentication state changes
  static final StreamController<bool> _authStateController =
      StreamController<bool>.broadcast();

  // Getter for authentication state stream
  static Stream<bool> get authStateChanges => _authStateController.stream;

  // Getter for current user
  static User? get currentUser => _currentUser;

  // Getter for login status
  static bool get isLoggedIn => _isLoggedIn;

  /// Hash password using SHA-256
  static String _hashPassword(String password) {
    var bytes = utf8.encode(password);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Register new user
  static Future<AuthResult> register(RegisterRequest request) async {
    try {
      final dbHelper = DatabaseHelper.instance;

      // Check if user ID already exists
      final existingUserById = await dbHelper.queryRow(
        'users',
        where: 'user_id = ?',
        whereArgs: [request.userId],
      );

      if (existingUserById != null) {
        return AuthResult(
          success: false,
          message: 'Cet ID utilisateur existe déjà',
        );
      }

      // Check if email already exists
      final existingUserByEmail = await dbHelper.queryRow(
        'users',
        where: 'email = ?',
        whereArgs: [request.email],
      );

      if (existingUserByEmail != null) {
        return AuthResult(
          success: false,
          message: 'Cet email est déjà utilisé',
        );
      }

      // Upload images to Cloudinary if provided
      String? logoUrl;
      String? signatureUrl;

      if (request.logoFile != null) {
        try {
          final response = await ImageService.instance.uploadUserLogo(
            request.logoFile!,
            request.userId,
          );
          if (response.isSuccessful) {
            logoUrl = response.secureUrl;
          }
        } catch (e) {
          print('Warning: Logo upload failed: $e');
          // Continue registration without logo
        }
      }

      if (request.signatureFile != null) {
        try {
          final response = await ImageService.instance.uploadUserSignature(
            request.signatureFile!,
            request.userId,
          );
          if (response.isSuccessful) {
            signatureUrl = response.secureUrl;
          }
        } catch (e) {
          print('Warning: Signature upload failed: $e');
          // Continue registration without signature
        }
      }

      // Create user object
      final now = DateTime.now();
      final user = User(
        userId: request.userId,
        nom: request.nom,
        email: request.email,
        passwordHash: _hashPassword(request.password),
        adresse: request.adresse,
        telephone: request.telephone,
        numeroRC: request.numeroRC,
        ice: request.ice,
        identifiantFiscal: request.identifiantFiscal,
        rib: request.rib,
        logoUrl: logoUrl,
        signatureUrl: signatureUrl,
        createdAt: now,
        updatedAt: now,
      );

      // Insert user into database
      final userId = await dbHelper.insert('users', user.toMap());

      if (userId > 0) {
        // Set current user (auto-login after registration)
        _currentUser = user.copyWith(id: userId.toString());
        _isLoggedIn = true;
        _authStateController.add(true);

        return AuthResult(
          success: true,
          message: 'Inscription réussie! Vous êtes maintenant connecté.',
          user: _currentUser,
        );
      } else {
        return AuthResult(
          success: false,
          message: 'Erreur lors de l\'inscription',
        );
      }
    } catch (e) {
      print('Registration error: $e');
      return AuthResult(
        success: false,
        message: 'Erreur lors de l\'inscription: ${e.toString()}',
      );
    }
  }

  /// Login with user credentials
  static Future<AuthResult> login(String userIdOrEmail, String password) async {
    try {
      final dbHelper = DatabaseHelper.instance;
      final hashedPassword = _hashPassword(password);

      // Try to find user by user_id or email
      Map<String, dynamic>? userData = await dbHelper.queryRow(
        'users',
        where: 'user_id = ? AND password_hash = ?',
        whereArgs: [userIdOrEmail, hashedPassword],
      );

      // If not found by user_id, try email
      if (userData == null) {
        userData = await dbHelper.queryRow(
          'users',
          where: 'email = ? AND password_hash = ?',
          whereArgs: [userIdOrEmail, hashedPassword],
        );
      }

      if (userData != null) {
        _currentUser = User.fromMap(userData);
        _isLoggedIn = true;
        _authStateController.add(true);

        return AuthResult(
          success: true,
          message: 'Connexion réussie',
          user: _currentUser,
        );
      } else {
        return AuthResult(success: false, message: 'Identifiants incorrects');
      }
    } catch (e) {
      print('Login error: $e');
      return AuthResult(
        success: false,
        message: 'Erreur de connexion: ${e.toString()}',
      );
    }
  }

  /// Logout current user
  static Future<void> logout() async {
    _currentUser = null;
    _isLoggedIn = false;
    _authStateController.add(false);
  }

  /// Check if user is authenticated (for app startup)
  static Future<bool> checkAuthStatus() async {
    // For now, we'll implement this as false
    // In a real app, you might store session tokens or user preferences
    return false;
  }

  /// Update user profile
  static Future<AuthResult> updateProfile({
    String? nom,
    String? email,
    String? adresse,
    String? telephone,
    String? numeroRC,
    String? ice,
    String? identifiantFiscal,
    File? logoFile,
    File? signatureFile,
  }) async {
    if (_currentUser == null) {
      return AuthResult(success: false, message: 'Utilisateur non connecté');
    }

    try {
      final dbHelper = DatabaseHelper.instance;

      // Check if email is being changed and if it's already taken
      if (email != null && email != _currentUser!.email) {
        final existingUser = await dbHelper.queryRow(
          'users',
          where: 'email = ? AND user_id != ?',
          whereArgs: [email, _currentUser!.userId],
        );

        if (existingUser != null) {
          return AuthResult(
            success: false,
            message: 'Cet email est déjà utilisé',
          );
        }
      }

      // Handle image uploads
      String? logoUrl = _currentUser!.logoUrl;
      String? signatureUrl = _currentUser!.signatureUrl;

      if (logoFile != null) {
        try {
          final response = await ImageService.instance.uploadUserLogo(
            logoFile,
            _currentUser!.userId,
          );
          if (response.isSuccessful) {
            logoUrl = response.secureUrl;
          }
        } catch (e) {
          print('Warning: Logo upload failed: $e');
        }
      }

      if (signatureFile != null) {
        try {
          final response = await ImageService.instance.uploadUserSignature(
            signatureFile,
            _currentUser!.userId,
          );
          if (response.isSuccessful) {
            signatureUrl = response.secureUrl;
          }
        } catch (e) {
          print('Warning: Signature upload failed: $e');
        }
      }

      // Update user data
      final updatedUser = _currentUser!.copyWith(
        nom: nom,
        email: email,
        adresse: adresse,
        telephone: telephone,
        numeroRC: numeroRC,
        ice: ice,
        identifiantFiscal: identifiantFiscal,
        logoUrl: logoUrl,
        signatureUrl: signatureUrl,
        updatedAt: DateTime.now(),
      );

      // Update in database
      final updateCount = await dbHelper.update(
        'users',
        updatedUser.toMap(),
        where: 'user_id = ?',
        whereArgs: [_currentUser!.userId],
      );

      if (updateCount > 0) {
        _currentUser = updatedUser;
        return AuthResult(
          success: true,
          message: 'Profil mis à jour avec succès',
          user: _currentUser,
        );
      } else {
        return AuthResult(
          success: false,
          message: 'Erreur lors de la mise à jour',
        );
      }
    } catch (e) {
      print('Update profile error: $e');
      return AuthResult(
        success: false,
        message: 'Erreur lors de la mise à jour: ${e.toString()}',
      );
    }
  }

  /// Change password
  static Future<AuthResult> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    if (_currentUser == null) {
      return AuthResult(success: false, message: 'Utilisateur non connecté');
    }

    try {
      final dbHelper = DatabaseHelper.instance;
      final currentHashedPassword = _hashPassword(currentPassword);

      // Verify current password
      if (_currentUser!.passwordHash != currentHashedPassword) {
        return AuthResult(
          success: false,
          message: 'Mot de passe actuel incorrect',
        );
      }

      // Update password
      final newHashedPassword = _hashPassword(newPassword);
      final updateCount = await dbHelper.update(
        'users',
        {
          'password_hash': newHashedPassword,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'user_id = ?',
        whereArgs: [_currentUser!.userId],
      );

      if (updateCount > 0) {
        _currentUser = _currentUser!.copyWith(
          passwordHash: newHashedPassword,
          updatedAt: DateTime.now(),
        );

        return AuthResult(
          success: true,
          message: 'Mot de passe modifié avec succès',
          user: _currentUser,
        );
      } else {
        return AuthResult(
          success: false,
          message: 'Erreur lors du changement de mot de passe',
        );
      }
    } catch (e) {
      print('Change password error: $e');
      return AuthResult(success: false, message: 'Erreur: ${e.toString()}');
    }
  }

  /// Delete user account
  static Future<AuthResult> deleteAccount(String password) async {
    if (_currentUser == null) {
      return AuthResult(success: false, message: 'Utilisateur non connecté');
    }

    try {
      final hashedPassword = _hashPassword(password);

      // Verify password
      if (_currentUser!.passwordHash != hashedPassword) {
        return AuthResult(success: false, message: 'Mot de passe incorrect');
      }

      final dbHelper = DatabaseHelper.instance;

      // Delete user data (cascade will handle related data)
      final deleteCount = await dbHelper.delete(
        'users',
        where: 'user_id = ?',
        whereArgs: [_currentUser!.userId],
      );

      if (deleteCount > 0) {
        // Clean up Cloudinary images
        try {
          if (_currentUser!.logoUrl != null) {
            await ImageService.instance.deleteImage(
              'logo_${_currentUser!.userId}',
            );
          }
          if (_currentUser!.signatureUrl != null) {
            await ImageService.instance.deleteImage(
              'signature_${_currentUser!.userId}',
            );
          }
        } catch (e) {
          print('Warning: Image cleanup failed: $e');
        }

        // Logout user
        await logout();

        return AuthResult(
          success: true,
          message: 'Compte supprimé avec succès',
        );
      } else {
        return AuthResult(
          success: false,
          message: 'Erreur lors de la suppression du compte',
        );
      }
    } catch (e) {
      print('Delete account error: $e');
      return AuthResult(success: false, message: 'Erreur: ${e.toString()}');
    }
  }

  /// Forgot Password - Send reset email
  static Future<AuthResult> forgotPassword(String email) async {
    try {
      final dbHelper = DatabaseHelper.instance;

      // Check if user exists with this email
      final existingUser = await dbHelper.queryRow(
        'users',
        where: 'email = ?',
        whereArgs: [email],
      );

      if (existingUser == null) {
        return AuthResult(
          success: false,
          message: 'Aucun compte trouvé avec cette adresse email',
        );
      }

      // Clean up expired tokens for this email
      await _cleanupExpiredTokens(email);

      // Generate a secure reset token
      final resetToken = _generateResetToken();
      final expiresAt = DateTime.now().add(const Duration(hours: 24));
      final createdAt = DateTime.now().toIso8601String();

      // Store token in database
      await dbHelper.insert('password_reset_tokens', {
        'email': email,
        'token': resetToken,
        'expires_at': expiresAt.toIso8601String(),
        'used': 0,
        'created_at': createdAt,
      });

      // Get user name for email
      final userName = existingUser['nom'] ?? 'Utilisateur';

      print('Password reset requested for: $email');
      print('Reset token: $resetToken');

      // Send email with reset token
      try {
        final emailSent = await EmailService.sendPasswordResetEmail(
          toEmail: email,
          resetToken: resetToken,
          userName: userName,
        );

        if (!emailSent) {
          // If email fails, remove the token from database
          await dbHelper.delete(
            'password_reset_tokens',
            where: 'token = ?',
            whereArgs: [resetToken],
          );

          return AuthResult(
            success: false,
            message:
                'Erreur lors de l\'envoi de l\'email. Veuillez vérifier votre adresse email et réessayer.',
          );
        }

        print('Password reset email sent successfully to: $email');

        return AuthResult(
          success: true,
          message:
              'Un email avec votre code de réinitialisation a été envoyé à $email. Vérifiez votre boîte de réception.',
        );
      } catch (emailError) {
        print('Email sending error: $emailError');

        // Remove token if email fails
        await dbHelper.delete(
          'password_reset_tokens',
          where: 'token = ?',
          whereArgs: [resetToken],
        );

        // For demo purposes, if email fails, still show success with token
        return AuthResult(
          success: true,
          message:
              'Code de réinitialisation généré: $resetToken\n\n(L\'email n\'a pas pu être envoyé automatiquement, mais ce code peut être utilisé pour réinitialiser votre mot de passe)',
        );
      }
    } catch (e) {
      print('Forgot password error: $e');
      return AuthResult(
        success: false,
        message: 'Erreur lors de la génération du code: ${e.toString()}',
      );
    }
  }

  /// Reset Password with token (for when user clicks email link)
  static Future<AuthResult> resetPassword(
    String token,
    String newPassword,
  ) async {
    try {
      // TODO: In a real implementation:
      // 1. Verify token exists and hasn't expired
      // 2. Get user ID from token
      // 3. Update user's password
      // 4. Delete/invalidate the token

      // For now, this is a placeholder
      return AuthResult(
        success: true,
        message: 'Mot de passe réinitialisé avec succès',
      );
    } catch (e) {
      print('Reset password error: $e');
      return AuthResult(
        success: false,
        message: 'Erreur lors de la réinitialisation: ${e.toString()}',
      );
    }
  }

  /// Reset Password with token - actual implementation
  static Future<AuthResult> resetPasswordWithToken(
    String token,
    String newPassword,
  ) async {
    try {
      final dbHelper = DatabaseHelper.instance;
      final now = DateTime.now().toIso8601String();

      // Find valid, non-expired, unused token
      final tokenData = await dbHelper.queryRow(
        'password_reset_tokens',
        where: 'token = ? AND expires_at > ? AND used = 0',
        whereArgs: [token, now],
      );

      if (tokenData == null) {
        return AuthResult(
          success: false,
          message: 'Code de réinitialisation invalide ou expiré',
        );
      }

      final email = tokenData['email'] as String;

      // Hash the new password
      final hashedPassword = _hashPassword(newPassword);

      // Update user's password
      final updateResult = await dbHelper.update(
        'users',
        {'password_hash': hashedPassword, 'updated_at': now},
        where: 'email = ?',
        whereArgs: [email],
      );

      if (updateResult > 0) {
        // Mark token as used
        await dbHelper.update(
          'password_reset_tokens',
          {'used': 1},
          where: 'token = ?',
          whereArgs: [token],
        );

        // Clean up all tokens for this email
        await _cleanupExpiredTokens(email);

        print('Password reset successful for: $email');

        return AuthResult(
          success: true,
          message: 'Mot de passe réinitialisé avec succès',
        );
      } else {
        return AuthResult(
          success: false,
          message: 'Erreur lors de la mise à jour du mot de passe',
        );
      }
    } catch (e) {
      print('Reset password with token error: $e');
      return AuthResult(
        success: false,
        message: 'Erreur lors de la réinitialisation: ${e.toString()}',
      );
    }
  }

  /// Get all users (admin function)
  static Future<List<User>> getAllUsers() async {
    try {
      final dbHelper = DatabaseHelper.instance;
      final List<Map<String, dynamic>> usersData = await dbHelper.queryAllRows(
        'users',
      );

      return usersData.map((userData) => User.fromMap(userData)).toList();
    } catch (e) {
      print('Get all users error: $e');
      return [];
    }
  }

  /// Initialize database (call this at app startup)
  static Future<void> initializeDatabase() async {
    try {
      final dbHelper = DatabaseHelper.instance;
      await dbHelper
          .database; // This will create the database if it doesn't exist
      print('Database initialized successfully');
    } catch (e) {
      print('Database initialization error: $e');
    }
  }

  /// Dispose resources
  static void dispose() {
    _authStateController.close();
  }

  /// Generate a secure reset token
  static String _generateResetToken() {
    final random = Random.secure();
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';

    // Generate a unique token using secure random + timestamp
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomSeed = random.nextInt(1000000);
    final combinedSeed = (timestamp + randomSeed).toString();

    // Create 8-character token from secure random
    String token = '';
    for (int i = 0; i < 8; i++) {
      final randomIndex = random.nextInt(chars.length);
      token += chars[randomIndex];
    }

    print('Generated unique token: $token (seed: $combinedSeed)');
    return token;
  }

  /// Clean up expired tokens for an email
  static Future<void> _cleanupExpiredTokens(String email) async {
    try {
      final dbHelper = DatabaseHelper.instance;
      final now = DateTime.now().toIso8601String();

      await dbHelper.delete(
        'password_reset_tokens',
        where: 'email = ? AND (expires_at < ? OR used = 1)',
        whereArgs: [email, now],
      );
    } catch (e) {
      print('Error cleaning up expired tokens: $e');
    }
  }
}
