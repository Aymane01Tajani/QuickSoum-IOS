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
import '../services/devis_service.dart';
import '../services/database_auth_service.dart';
import '../models/user.dart';

class PdfViewerScreen extends StatefulWidget {
  final Devis devis;
  final User? user;

  const PdfViewerScreen({super.key, required this.devis, this.user});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  // Cache for downloaded images
  Map<String, Uint8List> _imageCache = {};
  bool _isLoadingImages = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Ensure no background color shows through
      appBar: AppBar(
        title: const Text('Aperçu PDF'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: const Color(0xFFC1902A),
        elevation: 0,
        leading: IconButton(
          onPressed: () => _goToHomePage(),
          icon: const Icon(Icons.home, color: Color(0xFFC1902A), size: 24),
          tooltip: 'Accueil',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _shareDevis(),
          ),
          IconButton(
            icon: const Icon(Icons.download, color: Colors.white, size: 24),
            onPressed: () => _downloadPDF(),
          ),
        ],
      ),
      body: Column(
        children: [
          // PDF Viewer Section
          Expanded(
            child: Container(
              color: Colors.white, // Force white background
              child:
                  _isLoadingImages
                      ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFFC1902A),
                              ),
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Chargement des images...',
                              style: TextStyle(
                                fontSize: 16,
                                color: Color(0xFF666666),
                              ),
                            ),
                          ],
                        ),
                      )
                      : PdfPreview(
                        build: (format) => _generatePdf(format),
                        allowPrinting: true,
                        allowSharing: true,
                        canChangeOrientation: false,
                        canChangePageFormat: false,
                        canDebug: false,
                        pdfFileName: 'devis_${widget.devis.numero}.pdf',
                      ),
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
                      'Télécharger le Devis',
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
        _isLoadingImages = true;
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
        _isLoadingImages = false;
      });
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(32),
        header: (pw.Context context) {
          return pw.Column(
            children: [
              // Header Section
              _buildHeader(currentUser, logoImage),
              pw.SizedBox(height: 30),
              // Devis Information
              _buildDevisInfo(),
              pw.SizedBox(height: 20),
            ],
          );
        },
        build: (pw.Context context) {
          return [
            // Client Information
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
              throw TimeoutException(
                'Image download timeout',
                const Duration(seconds: 10),
              );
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
            // Logo Section
            if (logoImage != null) ...[
              pw.Container(
                width: 80,
                height: 80,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(
                    color: const PdfColor.fromInt(0xFFE0E0E0),
                  ),
                ),
                child: pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                ),
              ),
              pw.SizedBox(width: 15),
            ],

            // Company Details
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (user != null) ...[
                  pw.Text(
                    user.nom,
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: const PdfColor.fromInt(0xFFC1902A),
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    user.adresse,
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text(
                    'Tél: ${user.telephone}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text(
                    'Email: ${user.email}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  if (user.numeroRC.isNotEmpty)
                    pw.Text(
                      'RC: ${user.numeroRC}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  if (user.ice.isNotEmpty)
                    pw.Text(
                      'ICE: ${user.ice}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  if (user.identifiantFiscal.isNotEmpty)
                    pw.Text(
                      'IF: ${user.identifiantFiscal}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                ] else ...[
                  pw.Text(
                    'Votre Entreprise',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: const PdfColor.fromInt(0xFFC1902A),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),

        // Devis Title
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'DEVIS',
              style: pw.TextStyle(
                fontSize: 28,
                fontWeight: pw.FontWeight.bold,
                color: const PdfColor.fromInt(0xFFC1902A),
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              'N° ${widget.devis.numero}',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildDevisInfo() {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Date de création:',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(_formatDate(widget.devis.dateCreation)),
          ],
        ),
        if (widget.devis.dateValidite != null)
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Date de validité:',
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(_formatDate(widget.devis.dateValidite!)),
            ],
          ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Statut:',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(widget.devis.statut),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildClientInfo() {
    final client = widget.devis.client;
    if (client == null) return pw.SizedBox();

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
            'FACTURÉ À:',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: const PdfColor.fromInt(0xFFC1902A),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            client.nom,
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 3),
          pw.Text(client.adresse, style: const pw.TextStyle(fontSize: 11)),
          pw.Text(
            'Tél: ${client.telephone}',
            style: const pw.TextStyle(fontSize: 11),
          ),
          pw.Text(
            'Email: ${client.email}',
            style: const pw.TextStyle(fontSize: 11),
          ),
          if (client.numeroRC != null && client.numeroRC!.isNotEmpty)
            pw.Text(
              'RC: ${client.numeroRC}',
              style: const pw.TextStyle(fontSize: 11),
            ),
          if (client.ice != null && client.ice!.isNotEmpty)
            pw.Text(
              'ICE: ${client.ice}',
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
        ...widget.devis.articles.map(
          (article) => pw.TableRow(
            children: [
              _buildTableCell(article.designation),
              _buildTableCell(article.description),
              _buildTableCell(
                '${article.quantite % 1 == 0 ? article.quantite.toInt().toString() : article.quantite.toString()} ${article.unite}',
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
              'Total HT:',
              '${widget.devis.montantHT.toStringAsFixed(2)} DH',
            ),
            // Show remise if client has discount
            if (widget.devis.client?.remise != null &&
                widget.devis.client!.remise > 0) ...[
              _buildTotalRow(
                'Remise (${widget.devis.client!.remise}%):',
                '- ${widget.devis.remiseAmount.toStringAsFixed(2)} DH',
                isDiscount: true,
              ),
              _buildTotalRow(
                'Total HT après remise:',
                '${widget.devis.montantHTAfterRemise.toStringAsFixed(2)} DH',
              ),
              _buildTotalRow(
                'TVA (${((widget.devis.tauxTVA ?? 0.20) * 100).toStringAsFixed(0)}%):',
                '${widget.devis.montantTVAAfterRemise.toStringAsFixed(2)} DH',
              ),
            ] else ...[
              _buildTotalRow(
                'TVA (${((widget.devis.tauxTVA ?? 0.20) * 100).toStringAsFixed(0)}%):',
                '${widget.devis.montantTVA.toStringAsFixed(2)} DH',
              ),
            ],
            pw.Container(
              height: 1,
              color: const PdfColor.fromInt(0xFFE0E0E0),
              margin: const pw.EdgeInsets.symmetric(vertical: 5),
            ),
            _buildTotalRow(
              'Total TTC:',
              '${widget.devis.finalMontantTTC.toStringAsFixed(2)} DH',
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
              color: isDiscount ? const PdfColor.fromInt(0xFFDC3545) : null,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: isTotal ? 12 : 10,
              fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
              color:
                  isDiscount
                      ? const PdfColor.fromInt(0xFFDC3545)
                      : isTotal
                      ? const PdfColor.fromInt(0xFFC1902A)
                      : null,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(User? user, pw.ImageProvider? signatureImage) {
    return pw.Column(
      children: [
        if (widget.devis.notes != null && widget.devis.notes!.isNotEmpty) ...[
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFFF9F9F9),
              border: pw.Border.all(color: const PdfColor.fromInt(0xFFE0E0E0)),
              borderRadius: pw.BorderRadius.circular(5),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'NOTES:',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: const PdfColor.fromInt(0xFFC1902A),
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.Text(
                  widget.devis.notes!,
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 15),
        ],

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
            if (user != null)
              pw.Text(
                'Généré par QuickSoum - ${user.nom}',
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColor.fromInt(0xFF999999),
                ),
              ),
          ],
        ),
      ],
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
  /// On Android: Tries to save to Downloads folder, requires storage permission
  /// On iOS: Saves to app documents directory
  /// Fallback: Uses system share dialog if direct download fails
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
            status = await Permission.storage.status;
            if (!status.isGranted) {
              status = await Permission.storage.request();
            }
          }

          if (status.isGranted) {
            // Target the internal storage Download folder specifically
            Directory downloadsDirectory = Directory(
              '/storage/emulated/0/Download',
            );

            // Ensure the Downloads directory exists
            if (!await downloadsDirectory.exists()) {
              try {
                await downloadsDirectory.create(recursive: true);
                print('Created Downloads directory');
              } catch (e) {
                print('Could not create Downloads directory: $e');
                // Fallback to external storage directory
                final fallbackDir = await getExternalStorageDirectory();
                if (fallbackDir != null) {
                  downloadsDirectory = Directory(
                    '${fallbackDir.path}/Download',
                  );
                  await downloadsDirectory.create(recursive: true);
                }
              }
            }

            // Create filename with timestamp to avoid conflicts
            final timestamp = DateTime.now().millisecondsSinceEpoch;
            final fileName = 'devis_${widget.devis.numero}_$timestamp.pdf';
            final file = File('${downloadsDirectory.path}/$fileName');

            // Write PDF to file
            await file.writeAsBytes(pdf);
            downloadSuccess = true;

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'PDF téléchargé dans: Stockage interne/Download/$fileName',
                  ),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 5),
                  action: SnackBarAction(
                    label: 'Ouvrir',
                    textColor: Colors.white,
                    onPressed: () async {
                      await Printing.layoutPdf(
                        onLayout: (PdfPageFormat format) async => pdf,
                      );
                    },
                  ),
                ),
              );
            }
          } else {
            print('Storage permission denied, will use share dialog instead');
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
            final timestamp = DateTime.now().millisecondsSinceEpoch;
            final fileName = 'devis_${widget.devis.numero}_$timestamp.pdf';
            final file = File('${downloadsDirectory.path}/$fileName');

            await file.writeAsBytes(pdf);
            downloadSuccess = true;

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('PDF téléchargé: $fileName'),
                  backgroundColor: Colors.green,
                  duration: const Duration(seconds: 4),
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
          filename: 'devis_${widget.devis.numero}.pdf',
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PDF prêt à être partagé ou sauvegardé'),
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
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  } // WhatsApp share method

  void _shareWhatsApp() async {
    try {
      // Check if client has a phone number
      String? clientPhone = widget.devis.client?.telephone;
      if (clientPhone == null || clientPhone.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Le client n\'a pas de numéro de téléphone renseigné',
            ),
            backgroundColor: Colors.red,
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
            content: Text('Numéro de téléphone du client invalide'),
            backgroundColor: Colors.red,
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
      final String clientName = (widget.devis.client?.nom ?? 'Client')
          .replaceAll(' ', '_');
      final String fileName = 'Devis_${widget.devis.numero}_$clientName.pdf';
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
            // Launch WhatsApp directly to the client conversation with message pre-filled
            await launchUrl(uri, mode: LaunchMode.externalApplication);

            // Show instruction dialog to help user attach PDF
            if (mounted) {
              showDialog(
                context: context,
                barrierDismissible: true,
                builder: (BuildContext context) {
                  return AlertDialog(
                    title: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 24),
                        SizedBox(width: 8),
                        Text('WhatsApp Ouvert'),
                      ],
                    ),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '✅ Conversation ouverte avec ${widget.devis.client?.nom ?? "le client"}',
                        ),
                        Text('✅ Message professionnel pré-rempli'),
                        SizedBox(height: 16),
                        Container(
                          padding: EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pour joindre le PDF:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade800,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text('📎 Appuyez sur l\'icône de pièce jointe'),
                              Text('📄 Sélectionnez "Document"'),
                              Text('🔍 Cherchez le fichier: $fileName'),
                              SizedBox(height: 8),
                              Text(
                                'Ou appuyez sur "Ouvrir PDF" ci-dessous',
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          // Share the PDF file to make it easily accessible
                          Share.shareXFiles(
                            [xFile],
                            text: 'Sélectionnez ce fichier PDF dans WhatsApp',
                            subject: 'Devis ${widget.devis.numero}',
                          );
                        },
                        icon: Icon(Icons.picture_as_pdf, color: Colors.red),
                        label: Text('Ouvrir PDF'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text('Compris'),
                      ),
                    ],
                  );
                },
              );
            }
          } else {
            // WhatsApp not available, use general share
            await Share.shareXFiles(
              [xFile],
              text: message,
              subject: 'Devis ${widget.devis.numero}',
            );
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

          // Small delay then share PDF
          await Future.delayed(const Duration(milliseconds: 1500));
          await Share.shareXFiles([
            xFile,
          ], text: 'PDF du devis ${widget.devis.numero}');
        } else {
          await Share.shareXFiles(
            [xFile],
            text: message,
            subject: 'Devis ${widget.devis.numero}',
            sharePositionOrigin: Rect.fromLTWH(
              0,
              0,
              MediaQuery.of(context).size.width,
              MediaQuery.of(context).size.height / 2,
            ),
          );
        }
      }

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PDF partagé avec succès!'),
                const SizedBox(height: 4),
                Text(
                  'Fichier: $fileName',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF25D366),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      // Error handling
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
    String clientName = widget.devis.client?.nom ?? 'Client';
    String devisNumber = widget.devis.numero;
    String totalAmount = widget.devis.finalMontantTTC.toStringAsFixed(2);

    String message = '''Bonjour $clientName,

J'espère que vous allez bien.

Je vous envoie le devis $devisNumber d'un montant total de $totalAmount DH.

Vous trouverez ci-joint tous les détails de notre proposition.

N'hésitez pas à me contacter si vous avez des questions.

Cordialement,
$userCompany''';

    return message;
  }

  // Email share method
  void _shareEmail() async {
    // Check if client has an email
    String? clientEmail = widget.devis.client?.email;
    if (clientEmail == null || clientEmail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le client n\'a pas d\'adresse email renseignée'),
          backgroundColor: Colors.red,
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
    final String clientName = (widget.devis.client?.nom ?? 'Client').replaceAll(
      ' ',
      '_',
    );
    final String fileName = 'Devis_${widget.devis.numero}_$clientName.pdf';
    final file = File('${output.path}/$fileName');
    await file.writeAsBytes(pdf);
    final XFile xFile = XFile(file.path);

    // Prepare email subject and body
    String subject = 'Devis ${widget.devis.numero} - $clientName';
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
          barrierDismissible: true,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Row(
                children: [
                  Icon(Icons.email, color: Colors.blue, size: 24),
                  SizedBox(width: 8),
                  Text('Email prêt à envoyer'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('✅ Email ouvert pour: ${clientEmail}'),
                  Text(
                    '✅ Destinataire: ${widget.devis.client?.nom ?? "le client"}',
                  ),
                  Text('✅ Sujet et message professionnel pré-remplis'),
                  SizedBox(height: 16),
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pour joindre le PDF:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade800,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          '📎 Appuyez sur l\'icône de pièce jointe dans votre application email',
                        ),
                        Text('📄 Sélectionnez "Document" ou "Fichier"'),
                        Text('🔍 Cherchez le fichier: $fileName'),
                        SizedBox(height: 8),
                        Text(
                          'Ou appuyez sur "Ouvrir PDF" ci-dessous',
                          style: TextStyle(
                            fontStyle: FontStyle.italic,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    Share.shareXFiles(
                      [xFile],
                      text: 'Sélectionnez ce fichier PDF dans votre email',
                      subject: subject,
                    );
                  },
                  icon: Icon(Icons.picture_as_pdf, color: Colors.red),
                  label: Text('Ouvrir PDF'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Compris'),
                ),
              ],
            );
          },
        );
      }
    } else {
      // Fallback: just share the PDF
      await Share.shareXFiles([xFile], text: body, subject: subject);
    }
  }

  void _shareDevis() async {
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
      final String clientName = (widget.devis.client?.nom ?? 'Client')
          .replaceAll(' ', '_');
      final String fileName = 'Devis_${widget.devis.numero}_$clientName.pdf';
      final file = File('${output.path}/$fileName');
      await file.writeAsBytes(pdf);

      // Share PDF file
      final XFile xFile = XFile(file.path);
      await Share.shareXFiles(
        [xFile],
        text:
            'Devis ${widget.devis.numero} - ${widget.devis.client?.nom ?? "Client"}',
        subject: 'Devis ${widget.devis.numero}',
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
