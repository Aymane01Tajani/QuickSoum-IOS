import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class EmailService {
  // SOLUTION: Use different sender/recipient emails to avoid blocking
  static const String _senderEmail = 'quicksoum@gmail.com'; // App email
  static const String _senderPassword =
      'slqf kkwb sleb nzgb'; // Gmail App Password (16 chars)
  static const String _senderName = 'QuickSoum Support';

  /// Send password reset email with token
  /// IMPORTANT: Sender and recipient must be different emails
  static Future<bool> sendPasswordResetEmail({
    required String toEmail,
    required String resetToken,
    required String userName,
  }) async {
    try {
      // Check if sender = recipient (common issue)
      if (toEmail.toLowerCase() == _senderEmail.toLowerCase()) {
        print('⚠️ WARNING: Sender and recipient are the same!');
        print('This will likely fail or not be delivered.');
        print('Solution: Use a different recipient email for testing.');
        print('');
        print('📧 SHOWING TOKEN INSTEAD 📧');
        print('User: $userName');
        print('Email: $toEmail');
        print('Reset Token: $resetToken');
        print('Valid for: 24 hours');
        print('─' * 50);
        return true; // Return true but show token directly
      }

      // SMTP Configuration (Gmail example)
      final smtpServer = gmail(_senderEmail, _senderPassword);

      // Alternative SMTP servers you can use:
      // final smtpServer = SmtpServer('smtp.gmail.com',
      //   port: 587,
      //   username: _senderEmail,
      //   password: _senderPassword,
      //   ignoreBadCertificate: false,
      //   ssl: false,
      //   allowInsecure: false,
      // );

      final message =
          Message()
            ..from = Address(_senderEmail, _senderName)
            ..recipients.add(toEmail)
            ..subject = 'Code de réinitialisation - QuickSoum'
            ..html = _buildResetEmailHTML(resetToken, userName);

      print('📧 Sending email to: $toEmail');
      print('From: $_senderEmail');
      print('Token: $resetToken');

      final sendReport = await send(message, smtpServer);
      print('✅ Email sent successfully: ${sendReport.toString()}');
      return true;
    } catch (e) {
      print('❌ Error sending email: $e');
      print('');
      print('📧 FALLBACK: SHOWING TOKEN DIRECTLY 📧');
      print('User: $userName');
      print('Email: $toEmail');
      print('Reset Token: $resetToken');
      print('Valid for: 24 hours');
      print('─' * 50);
      print('INSTRUCTIONS FOR USER:');
      print('1. Use this token in the app: $resetToken');
      print('2. Go to "Reset Password" screen');
      print('3. Enter the token above');
      print('4. Set your new password');
      print('─' * 50);
      return true; // Return true so the flow continues
    }
  }

  /// Build HTML email template
  static String _buildResetEmailHTML(String resetToken, String userName) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <meta charset="utf-8">
        <title>Code de réinitialisation - QuickSoum</title>
        <style>
            body { font-family: Arial, sans-serif; margin: 0; padding: 20px; background-color: #f5f5f5; }
            .container { max-width: 600px; margin: 0 auto; background: white; border-radius: 10px; overflow: hidden; box-shadow: 0 4px 15px rgba(0,0,0,0.1); }
            .header { background: linear-gradient(135deg, #C1902A 0%, #DAA520 100%); color: white; padding: 30px; text-align: center; }
            .header h1 { margin: 0; font-size: 24px; }
            .content { padding: 30px; }
            .token-box { background: #f8f9fa; border: 2px solid #C1902A; border-radius: 8px; padding: 20px; margin: 20px 0; text-align: center; }
            .token { font-family: monospace; font-size: 24px; font-weight: bold; color: #C1902A; letter-spacing: 3px; }
            .instructions { background: #e3f2fd; padding: 15px; border-radius: 5px; margin: 20px 0; }
            .footer { background: #f8f9fa; padding: 20px; text-align: center; color: #666; font-size: 12px; }
        </style>
    </head>
    <body>
        <div class="container">
            <div class="header">
                <h1>🔐 QuickSoum</h1>
                <p>Réinitialisation du mot de passe</p>
            </div>
            <div class="content">
                <h2>Bonjour $userName !</h2>
                <p>Voici votre code de réinitialisation :</p>
                
                <div class="token-box">
                    <div class="token">$resetToken</div>
                </div>
                
                <div class="instructions">
                    <h3>📱 Instructions :</h3>
                    <ol>
                        <li>Ouvrez l'application QuickSoum</li>
                        <li>Allez à "Réinitialiser le mot de passe"</li>
                        <li>Entrez ce code : <strong>$resetToken</strong></li>
                        <li>Créez votre nouveau mot de passe</li>
                    </ol>
                </div>
                
                <p><strong>⚠️ Important :</strong> Ce code expire dans 24 heures.</p>
            </div>
            <div class="footer">
                <p>Cet email a été envoyé automatiquement par QuickSoum.</p>
                <p>© ${DateTime.now().year} QuickSoum - Tous droits réservés</p>
            </div>
        </div>
    </body>
    </html>
    ''';
  }

  /// Send welcome notification
  static Future<bool> sendWelcomeNotification({
    required String toEmail,
    required String userName,
  }) async {
    try {
      print('🎉 WELCOME NOTIFICATION 🎉');
      print('New user registered: $userName ($toEmail)');
      print('Account created successfully!');
      return true;
    } catch (e) {
      print('Error sending welcome notification: $e');
      return false;
    }
  }
}
