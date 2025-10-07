import 'dart:async';
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/facture.dart';
import '../services/database_auth_service.dart';
import '../models/user.dart';

class FactureViewerScreen extends StatefulWidget {
  final Facture facture;
  final User? user;

  const FactureViewerScreen({super.key, required this.facture, this.user});

  @override
  State<FactureViewerScreen> createState() => _FactureViewerScreenState();
}

class _FactureViewerScreenState extends State<FactureViewerScreen> {
  // Cache for downloaded images
  Map<String, Uint8List> _imageCache = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Ensure no background color shows through
      appBar: AppBar(
        title: const Text('Aperçu Facture'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: const Color(0xFFC1902A),
        elevation: 0,
        leading: IconButton(
          onPressed: _goToHomePage,
          icon: const Icon(Icons.home, color: Color(0xFFC1902A), size: 24),
          tooltip: 'Accueil',
        ),
        actions: [
          IconButton(
            onPressed: () => _shareFacture(),
            icon: const Icon(Icons.share),
            tooltip: 'Partager',
          ),
          IconButton(
            onPressed: () => _downloadPDF(),
            icon: const Icon(Icons.download),
            tooltip: 'Télécharger',
          ),
        ],
      ),
      body: Column(
        children: [
          // PDF Viewer Section
          Expanded(
            child: PdfPreview(
              build: (format) => _generatePdf(format),
              canChangePageFormat: false,
              canDebug: false,
              initialPageFormat: PdfPageFormat.a4,
              pdfFileName: 'facture_${widget.facture.numero}.pdf',
            ),
          ),

          // Action Buttons Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: Colors.white),
            child: Column(
              children: [
                // Download Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () => _downloadPDF(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: const Color(0xFFC1902A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 2,
                    ),
                    icon: const Icon(
                      Icons.download,
                      size: 24,
                      color: Color(0xFFC1902A),
                    ),
                    label: const Text(
                      'Télécharger la Facture',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFC1902A),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Share Buttons Row
                Row(
                  children: [
                    // WhatsApp Button
                    Expanded(
                      child: SizedBox(
                        height: 45,
                        child: ElevatedButton.icon(
                          onPressed: () => _shareWhatsApp(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 1,
                          ),
                          icon: Image.asset(
                            'assets/Whatsapp.png',
                            width: 20,
                            height: 20,
                          ),
                          label: const Text(
                            'WhatsApp',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    // Email Button
                    Expanded(
                      child: SizedBox(
                        height: 45,
                        child: ElevatedButton.icon(
                          onPressed: () => _shareEmail(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1976D2),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 1,
                          ),
                          icon: Image.asset(
                            'assets/Gmail.png',
                            width: 20,
                            height: 20,
                          ),
                          label: const Text(
                            'Email',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<Uint8List> _generatePdf(PdfPageFormat format) async {
    final pdf = pw.Document();
    final User? currentUser = widget.user ?? DatabaseAuthService.currentUser;

    // Set loading state
    if (mounted) {
      setState(() {
        // Loading images...
      });
    }

    // Download images if available
    pw.ImageProvider? logoImage;
    pw.ImageProvider? signatureImage;

    if (currentUser != null) {
      // Download logo if available
      if (currentUser.logoUrl != null && currentUser.logoUrl!.isNotEmpty) {
        try {
          final logoBytes = await _downloadImage(currentUser.logoUrl!);
          if (logoBytes != null) {
            logoImage = pw.MemoryImage(logoBytes);
          }
        } catch (e) {
          print('Error downloading logo: $e');
        }
      }

      // Download signature if available
      if (currentUser.signatureUrl != null &&
          currentUser.signatureUrl!.isNotEmpty) {
        try {
          final signatureBytes = await _downloadImage(
            currentUser.signatureUrl!,
          );
          if (signatureBytes != null) {
            signatureImage = pw.MemoryImage(signatureBytes);
          }
        } catch (e) {
          print('Error downloading signature: $e');
        }
      }
    }

    // Clear loading state
    if (mounted) {
      setState(() {
        // Images loaded
      });
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(32),
        header: (pw.Context context) {
          return pw.Column(
            children: [
              _buildHeader(currentUser, logoImage),
              pw.SizedBox(height: 20),
              _buildRibSection(currentUser),
              _buildFactureInfo(),
              pw.SizedBox(height: 20),
            ],
          );
        },
        build: (pw.Context context) {
          return [
            // Client info back to its original position
            _buildClientInfo(),
            pw.SizedBox(height: 30),
            // All articles will be displayed across multiple pages if needed
            _buildArticlesTable(),
          ];
        },
        footer: (pw.Context context) {
          return pw.Column(
            children: [
              pw.SizedBox(height: 20),
              // Totals section only on last page
              _buildTotalsSection(),
              pw.SizedBox(height: 20),
              // Company footer
              _buildFooter(currentUser, signatureImage),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  // Method to download image from Cloudinary URL
  Future<Uint8List?> _downloadImage(String url) async {
    try {
      // Check cache first
      if (_imageCache.containsKey(url)) {
        return _imageCache[url];
      }

      final response = await http
          .get(
            Uri.parse(url),
            headers: {'User-Agent': 'QuickSoum-PDF-Generator/1.0'},
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw TimeoutException('Timeout downloading image');
            },
          );

      if (response.statusCode == 200) {
        final imageBytes = response.bodyBytes;
        _imageCache[url] = imageBytes; // Cache the image
        return imageBytes;
      } else {
        print('Failed to download image: HTTP ${response.statusCode}');
      }
    } catch (e) {
      print('Error downloading image from $url: $e');
    }
    return null;
  }

  pw.Widget _buildHeader(User? user, pw.ImageProvider? logoImage) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Company Information with Logo
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (logoImage != null)
              pw.Container(
                width: 60,
                height: 60,
                child: pw.Image(logoImage, fit: pw.BoxFit.contain),
              ),
            pw.SizedBox(width: logoImage != null ? 15 : 0),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  user?.nom ?? 'QuickSoum',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                    color: const PdfColor.fromInt(0xFFC1902A),
                  ),
                ),
                if (user?.adresse != null && user!.adresse.isNotEmpty)
                  pw.Text(
                    user.adresse,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                if (user?.telephone != null && user!.telephone.isNotEmpty)
                  pw.Text(
                    'Tél: ${user.telephone}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                if (user?.email != null && user!.email.isNotEmpty)
                  pw.Text(user.email, style: const pw.TextStyle(fontSize: 10)),
                if (user?.numeroRC != null && user!.numeroRC.isNotEmpty)
                  pw.Text(
                    'RC: ${user.numeroRC}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                if (user?.ice != null && user!.ice.isNotEmpty)
                  pw.Text(
                    'ICE: ${user.ice}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                if (user?.identifiantFiscal != null &&
                    user!.identifiantFiscal.isNotEmpty)
                  pw.Text(
                    'IF: ${user.identifiantFiscal}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
              ],
            ),
          ],
        ),

        // Facture Title
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'FACTURE',
              style: pw.TextStyle(
                fontSize: 28,
                fontWeight: pw.FontWeight.bold,
                color: const PdfColor.fromInt(0xFFC1902A),
              ),
            ),
            pw.Text(
              'N° ${widget.facture.numero}',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildFactureInfo() {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Date de création:',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
            ),
            pw.Text(_formatDate(widget.facture.dateCreation)),
          ],
        ),
        if (widget.facture.dateEcheance != null)
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Date d\'échéance:',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 11,
                ),
              ),
              pw.Text(_formatDate(widget.facture.dateEcheance!)),
            ],
          ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Statut:',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
            ),
            pw.Text(widget.facture.statut),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildRibSection(User? user) {
    if (user?.rib == null || user!.rib.isEmpty) {
      return pw.SizedBox();
    }

    return pw.Column(
      children: [
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(15),
          decoration: pw.BoxDecoration(
            color: const PdfColor.fromInt(0xFFF8F9FA),
            border: pw.Border.all(color: const PdfColor.fromInt(0xFFC1902A)),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Center(
            child: pw.Column(
              children: [
                pw.Text(
                  'RELEVÉ D\'IDENTITÉ BANCAIRE',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: const PdfColor.fromInt(0xFFC1902A),
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.Text(
                  user.rib,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: const PdfColor.fromInt(0xFF121212),
                  ),
                ),
              ],
            ),
          ),
        ),
        pw.SizedBox(height: 20),
      ],
    );
  }

  pw.Widget _buildClientInfo() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: const PdfColor.fromInt(0xFFE0E0E0)),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'FACTURER À',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: const PdfColor.fromInt(0xFFC1902A),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            widget.facture.clientNom,
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 3),
          if (widget.facture.clientAdresse != null)
            pw.Text(
              widget.facture.clientAdresse!,
              style: const pw.TextStyle(fontSize: 11),
            ),
          if (widget.facture.clientEmail != null)
            pw.Text(
              'Email: ${widget.facture.clientEmail}',
              style: const pw.TextStyle(fontSize: 11),
            ),
          if (widget.facture.clientTelephone != null)
            pw.Text(
              'Tél: ${widget.facture.clientTelephone}',
              style: const pw.TextStyle(fontSize: 11),
            ),
        ],
      ),
    );
  }

  pw.Widget _buildArticlesTable() {
    return pw.Table(
      border: pw.TableBorder.all(color: const PdfColor.fromInt(0xFFE0E0E0)),
      columnWidths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FlexColumnWidth(2),
        2: const pw.FlexColumnWidth(1),
        3: const pw.FlexColumnWidth(1.5),
        4: const pw.FlexColumnWidth(1.5),
      },
      children: [
        // Table Header
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            color: PdfColor.fromInt(0xFFF5F5F5),
          ),
          children: [
            _buildTableCell('DÉSIGNATION', isHeader: true),
            _buildTableCell('DESCRIPTION', isHeader: true),
            _buildTableCell('QTÉ', isHeader: true),
            _buildTableCell('PRIX UNIT.', isHeader: true),
            _buildTableCell('TOTAL HT', isHeader: true),
          ],
        ),

        // Articles
        ...widget.facture.articles.map(
          (article) => pw.TableRow(
            children: [
              _buildTableCell(article.designation),
              _buildTableCell(article.description ?? ''),
              _buildTableCell(
                '${article.quantite.toStringAsFixed(0)} ${article.unite}',
              ),
              _buildTableCell('${article.prixUnitaire.toStringAsFixed(2)} DH'),
              _buildTableCell('${article.montantHT.toStringAsFixed(2)} DH'),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _buildTableCell(String text, {bool isHeader = false}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 10 : 9,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  pw.Widget _buildTotalsSection() {
    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        width: 250,
        child: pw.Column(
          children: [
            _buildTotalRow(
              'Sous-total HT:',
              '${widget.facture.sousTotal.toStringAsFixed(2)} DH',
            ),
            if (widget.facture.remisePourcentage > 0) ...[
              _buildTotalRow(
                'Remise (${widget.facture.remisePourcentage.toStringAsFixed(0)}%):',
                '-${widget.facture.remiseMontant.toStringAsFixed(2)} DH',
                isDiscount: true,
              ),
              _buildTotalRow(
                'Total HT:',
                '${widget.facture.totalHT.toStringAsFixed(2)} DH',
              ),
            ],
            _buildTotalRow(
              'TVA (${widget.facture.tvaTaux.toStringAsFixed(0)}%):',
              '${widget.facture.tvaMontant.toStringAsFixed(2)} DH',
            ),
            pw.Container(height: 1, color: const PdfColor.fromInt(0xFFE0E0E0)),
            pw.SizedBox(height: 5),
            _buildTotalRow(
              'TOTAL TTC:',
              '${widget.facture.totalTTC.toStringAsFixed(2)} DH',
              isTotal: true,
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildTotalRow(
    String label,
    String value, {
    bool isTotal = false,
    bool isDiscount = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: isTotal ? 12 : 10,
              fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: isDiscount ? const PdfColor.fromInt(0xFFE74C3C) : null,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: isTotal ? 12 : 10,
              fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: isDiscount ? const PdfColor.fromInt(0xFFE74C3C) : null,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(User? user, pw.ImageProvider? signatureImage) {
    return pw.Container(
      width: double.infinity,
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min, // Take minimum space needed
        children: [
          // Signature section
          if (signatureImage != null) ...[
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      'Signature',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: const PdfColor.fromInt(0xFFC1902A),
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Container(
                      width: 120,
                      height: 60,
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(
                          color: const PdfColor.fromInt(0xFFE0E0E0),
                        ),
                      ),
                      child: pw.Padding(
                        padding: const pw.EdgeInsets.all(4),
                        child: pw.Image(signatureImage, fit: pw.BoxFit.contain),
                      ),
                    ),
                    if (user != null)
                      pw.Text(user.nom, style: const pw.TextStyle(fontSize: 8)),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 15),
          ],

          // Always show footer divider and bottom text
          pw.Container(height: 1, color: const PdfColor.fromInt(0xFFE0E0E0)),
          pw.SizedBox(height: 10),

          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Merci pour votre confiance',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontStyle: pw.FontStyle.italic,
                  color: const PdfColor.fromInt(0xFF666666),
                ),
              ),
              pw.Text(
                user != null
                    ? 'Généré par QuickSoum - ${user.nom}'
                    : 'Généré par QuickSoum',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColor.fromInt(0xFF999999),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  // Navigation method
  void _goToHomePage() {
    // Navigate back to home page (pop all routes until home)
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// Downloads the PDF to device storage
  void _downloadPDF() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Préparation du PDF...'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );

      // Generate the PDF document
      final pdf = await _generatePdf(PdfPageFormat.a4);

      // Try to download to device storage first
      bool downloadSuccess = false;

      try {
        // Request storage permission for Android
        if (Platform.isAndroid) {
          // For Android 11+ (API 30+), try to request manage external storage permission
          var status = await Permission.manageExternalStorage.status;
          if (!status.isGranted) {
            status = await Permission.manageExternalStorage.request();
          }

          // If manage external storage is not granted, fallback to regular storage permission
          if (!status.isGranted) {
            status = await Permission.storage.request();
          }

          if (status.isGranted) {
            final Directory? downloadsDirectory = Directory(
              '/storage/emulated/0/Download',
            );
            if (downloadsDirectory != null && downloadsDirectory.existsSync()) {
              final String fileName = 'facture_${widget.facture.numero}.pdf';
              final File file = File('${downloadsDirectory.path}/$fileName');
              await file.writeAsBytes(pdf);
              downloadSuccess = true;

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('PDF téléchargé: $fileName'),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            }
          } else {
            print('Storage permission denied');
          }
        } else {
          // For iOS and other platforms
          Directory? downloadsDirectory;
          if (Platform.isIOS) {
            downloadsDirectory = await getApplicationDocumentsDirectory();
          } else {
            downloadsDirectory = await getDownloadsDirectory();
          }

          if (downloadsDirectory != null) {
            final String fileName = 'facture_${widget.facture.numero}.pdf';
            final File file = File('${downloadsDirectory.path}/$fileName');
            await file.writeAsBytes(pdf);
            downloadSuccess = true;

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('PDF téléchargé: $fileName'),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          }
        }
      } catch (e) {
        print('Direct download failed: $e');
      }

      // If direct download failed, use the sharing dialog as fallback
      if (!downloadSuccess) {
        await Printing.sharePdf(
          bytes: pdf,
          filename: 'facture_${widget.facture.numero}.pdf',
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PDF partagé via le dialogue système'),
              backgroundColor: Colors.blue,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      print('Download error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du téléchargement: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // WhatsApp share method
  void _shareWhatsApp() async {
    try {
      // Check if client has a phone number
      String? clientPhone = widget.facture.clientTelephone;
      if (clientPhone == null || clientPhone.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aucun numéro de téléphone client trouvé'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
        return;
      }

      // Clean and format client phone number
      String formattedClientPhone = _formatPhoneNumber(clientPhone);
      if (formattedClientPhone.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Numéro de téléphone client invalide'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
        return;
      }

      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Préparation du partage WhatsApp...'),
          backgroundColor: Color(0xFF25D366),
          duration: Duration(seconds: 2),
        ),
      );

      // Generate PDF first
      final pdf = await _generatePdf(PdfPageFormat.a4);

      // Save PDF to temporary directory
      final output = await getTemporaryDirectory();
      final String clientName = widget.facture.clientNom.replaceAll(' ', '_');
      final String fileName =
          'Facture_${widget.facture.numero}_$clientName.pdf';
      final file = File('${output.path}/$fileName');
      await file.writeAsBytes(pdf);

      // Prepare WhatsApp message
      String message = _prepareWhatsAppMessage();

      // Share PDF file directly to WhatsApp with client phone number
      final XFile xFile = XFile(file.path);

      if (Platform.isAndroid) {
        try {
          // First, open WhatsApp directly to the specific client conversation
          final String whatsappUrl =
              'https://wa.me/$formattedClientPhone?text=${Uri.encodeComponent(message)}';
          final Uri uri = Uri.parse(whatsappUrl);

          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
            // Then share the PDF file
            await Share.shareXFiles([
              xFile,
            ], text: 'PDF de la facture ${widget.facture.numero}');
          } else {
            // Fallback to general share
            await Share.shareXFiles([xFile], text: message);
          }
        } catch (e) {
          // Fallback to general share
          await Share.shareXFiles([xFile], text: message);
        }
      } else {
        // For iOS and other platforms
        final String whatsappUrl =
            'https://wa.me/$formattedClientPhone?text=${Uri.encodeComponent(message)}';
        final Uri uri = Uri.parse(whatsappUrl);

        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          await Share.shareXFiles([
            xFile,
          ], text: 'PDF de la facture ${widget.facture.numero}');
        } else {
          await Share.shareXFiles([xFile], text: message);
        }
      }

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Facture partagée via WhatsApp'),
            backgroundColor: Color(0xFF25D366),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      // Error handling
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du partage WhatsApp: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // Helper method to format phone number for WhatsApp
  String _formatPhoneNumber(String phone) {
    // Remove all non-digit characters
    String cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');

    // Handle Moroccan phone numbers
    if (cleanPhone.startsWith('0')) {
      // Remove leading 0 and add Morocco country code
      cleanPhone = '212${cleanPhone.substring(1)}';
    } else if (cleanPhone.startsWith('212')) {
      // Already has country code
      cleanPhone = cleanPhone;
    } else if (cleanPhone.length == 9) {
      // Add Morocco country code to 9-digit numbers
      cleanPhone = '212$cleanPhone';
    }

    // Validate phone number length (should be 12 digits for Morocco: 212 + 9 digits)
    if (cleanPhone.length >= 10 && cleanPhone.length <= 15) {
      return cleanPhone;
    }

    return '';
  }

  // Helper method to prepare WhatsApp message
  String _prepareWhatsAppMessage() {
    String userCompany = widget.user?.nom ?? 'QuickSoum';
    String clientName = widget.facture.clientNom;
    String factureNumber = widget.facture.numero;
    String totalAmount = widget.facture.totalTTC.toStringAsFixed(2);

    String message = '''Bonjour $clientName,

J'espère que vous allez bien.

Je vous envoie la facture $factureNumber d'un montant total de $totalAmount DH.

Vous trouverez ci-joint tous les détails de votre facture.

N'hésitez pas à me contacter si vous avez des questions.

Cordialement,
$userCompany''';

    return message;
  }

  // Email share method
  void _shareEmail() async {
    // Check if client has an email
    String? clientEmail = widget.facture.clientEmail;
    if (clientEmail == null || clientEmail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun email client trouvé'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    // Show loading indicator
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Préparation du partage par email...'),
        backgroundColor: Color(0xFF1976D2),
        duration: Duration(seconds: 2),
      ),
    );

    // Generate PDF first
    final pdf = await _generatePdf(PdfPageFormat.a4);

    // Save PDF to temporary directory
    final output = await getTemporaryDirectory();
    final String clientName = widget.facture.clientNom.replaceAll(' ', '_');
    final String fileName = 'Facture_${widget.facture.numero}_$clientName.pdf';
    final file = File('${output.path}/$fileName');
    await file.writeAsBytes(pdf);
    final XFile xFile = XFile(file.path);

    // Prepare email subject and body
    String subject = 'Facture ${widget.facture.numero} - $clientName';
    String body = _prepareWhatsAppMessage();

    // Create mailto URI with explicit recipient
    final String mailtoUrl =
        'mailto:$clientEmail?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
    final Uri emailUri = Uri.parse(mailtoUrl);

    // Try to launch email client
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri, mode: LaunchMode.externalApplication);

      // Show dialog to guide user to attach PDF
      if (mounted) {
        showDialog(
          context: context,
          builder:
              (context) => AlertDialog(
                title: const Text('Email envoyé'),
                content: const Text(
                  'Votre client de messagerie s\'est ouvert. N\'oubliez pas d\'attacher le fichier PDF de la facture avant d\'envoyer l\'email.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Compris'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Share.shareXFiles([xFile], text: body, subject: subject);
                    },
                    child: const Text('Partager PDF'),
                  ),
                ],
              ),
        );
      }
    } else {
      // Fallback: just share the PDF
      await Share.shareXFiles([xFile], text: body, subject: subject);
    }
  }

  void _shareFacture() async {
    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Préparation du partage...'),
          backgroundColor: Colors.blue,
          duration: Duration(seconds: 2),
        ),
      );

      // Generate PDF
      final pdf = await _generatePdf(PdfPageFormat.a4);

      // Save PDF to temporary directory
      final output = await getTemporaryDirectory();
      final String clientName = widget.facture.clientNom.replaceAll(' ', '_');
      final String fileName =
          'Facture_${widget.facture.numero}_$clientName.pdf';
      final file = File('${output.path}/$fileName');
      await file.writeAsBytes(pdf);

      // Share PDF file
      final XFile xFile = XFile(file.path);
      await Share.shareXFiles(
        [xFile],
        text: 'Facture ${widget.facture.numero} - ${widget.facture.clientNom}',
        subject: 'Facture ${widget.facture.numero}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du partage: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}
