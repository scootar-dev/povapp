import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../core/session_pricing.dart';
import '../core/url_utils.dart';
import '../services/api_service.dart';
import '../state/session_state.dart';
import '../widgets/server_dialog.dart';
import 'welcome_logo_screen.dart';

class QrResultScreen extends ConsumerStatefulWidget {
  const QrResultScreen({super.key});

  @override
  ConsumerState<QrResultScreen> createState() => _QrResultScreenState();
}

class _QrResultScreenState extends ConsumerState<QrResultScreen> {
  static final PdfPageFormat _receiptFormat = PdfPageFormat(
    58 * PdfPageFormat.mm,
    150 * PdfPageFormat.mm,
    marginAll: 3 * PdfPageFormat.mm,
  );

  final _api = ApiService();
  bool _busyPrint = false;
  bool _busyReceipt = false;
  bool _busyShare = false;

  String _storageUrl(String baseUrl, String? path) =>
      path == null || path.isEmpty || baseUrl.isEmpty
      ? ''
      : joinUrl(baseUrl, 'storage/$path');

  bool _isLocalOnlyUrl(String url) {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1' ||
        host == '10.0.2.2';
  }

  Future<void> _finalizePrintLog(int logId, bool success, String? error) async {
    try {
      await _api.updatePrintStatus(
        logId,
        success ? 'completed' : 'failed',
        errorMessage: error,
      );
    } catch (e) {
      _snack('Gagal memperbarui status cetak: $e');
    }
  }

  Future<void> _printReceipt(
    int sid,
    String? sessionCode,
    String downloadUrl,
  ) async {
    if (sid <= 0 || sessionCode == null || sessionCode.isEmpty) {
      _snack('Kode sesi belum siap, struk tidak dicetak.');
      return;
    }
    if (downloadUrl.isEmpty) {
      _snack('Link download belum siap, struk tidak dicetak.');
      return;
    }

    final s = ref.read(mobileSessionProvider);
    int? logId;
    String? failure;
    try {
      try {
        final res = await _api.requestPrint(sid, kind: 'receipt');
        final rawId = res.data['data']?['id'];
        logId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      } catch (e) {
        _snack('Catatan struk gagal: $e');
      }

      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: _receiptFormat,
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                'POV STUDIO',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4 * PdfPageFormat.mm),
              pw.Text('Kode Sesi', style: const pw.TextStyle(fontSize: 9)),
              pw.Text(
                sessionCode,
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 3 * PdfPageFormat.mm),
              pw.Text(
                '${s.durationMinutes} menit • ${formatRupiah(s.price)}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.SizedBox(height: 4 * PdfPageFormat.mm),
              pw.BarcodeWidget(
                data: downloadUrl,
                barcode: pw.Barcode.qrCode(
                  errorCorrectLevel: pw.BarcodeQRCorrectionLevel.medium,
                ),
                width: 44 * PdfPageFormat.mm,
                height: 44 * PdfPageFormat.mm,
              ),
              pw.SizedBox(height: 4 * PdfPageFormat.mm),
              pw.Text(
                'Scan untuk unduh foto',
                style: const pw.TextStyle(fontSize: 10),
              ),
              pw.SizedBox(height: 2 * PdfPageFormat.mm),
              pw.Text(
                downloadUrl,
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 7),
              ),
              pw.SizedBox(height: 5 * PdfPageFormat.mm),
              pw.Text('Terima kasih!', style: const pw.TextStyle(fontSize: 10)),
            ],
          ),
        ),
      );

      final printed = await Printing.layoutPdf(
        onLayout: (_) async => doc.save(),
      );
      if (!printed) failure = 'Cetak struk dibatalkan';
      if (failure == null) _snack('Struk selesai dicetak.');
    } catch (e) {
      failure = 'Gagal mencetak struk: $e';
      _snack(failure);
    }

    if (logId != null) {
      await _finalizePrintLog(logId, failure == null, failure);
    }
  }

  Future<void> _printReceiptOnly(String downloadUrl) async {
    final s = ref.read(mobileSessionProvider);
    if (s.sessionId == null || s.sessionId! <= 0) {
      _snack('Sesi belum siap, struk tidak dicetak.');
      return;
    }

    setState(() => _busyReceipt = true);
    try {
      await _printReceipt(s.sessionId!, s.sessionCode, downloadUrl);
    } finally {
      if (mounted) setState(() => _busyReceipt = false);
    }
  }

  Future<void> _print(String publicBaseUrl, String downloadUrl) async {
    final s = ref.read(mobileSessionProvider);
    final path = s.printPath ?? s.digitalPath;
    if (s.sessionId == null ||
        s.sessionId! <= 0 ||
        path == null ||
        path.isEmpty ||
        publicBaseUrl.isEmpty) {
      _snack('Hasil render belum siap.');
      return;
    }

    setState(() => _busyPrint = true);
    int? logId;
    String? failure;
    var photoPrinted = false;
    try {
      try {
        final res = await _api.requestPrint(
          s.sessionId!,
          outputId: s.printOutputId,
        );
        final rawId = res.data['data']?['id'];
        logId = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
      } catch (e) {
        _snack('Catatan cetak gagal: $e');
      }

      final bytes = await _api.fetchStorageBytes(path, baseUrl: publicBaseUrl);
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) => pw.Center(
            child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.contain),
          ),
        ),
      );

      photoPrinted = await Printing.layoutPdf(
        onLayout: (_) async => doc.save(),
      );
      if (!photoPrinted) failure = 'Cetak foto dibatalkan';
    } catch (e) {
      failure = 'Gagal mencetak foto: $e';
      _snack(failure);
    }

    if (logId != null) {
      await _finalizePrintLog(logId, photoPrinted && failure == null, failure);
    }

    if (photoPrinted && failure == null) {
      await _printReceipt(s.sessionId!, s.sessionCode, downloadUrl);
    }

    if (mounted) setState(() => _busyPrint = false);
  }

  Future<void> _share(String downloadUrl) async {
    final s = ref.read(mobileSessionProvider);
    if (s.sessionId == null || downloadUrl.isEmpty) {
      _snack('Link download belum siap.');
      return;
    }

    setState(() => _busyShare = true);
    try {
      await Share.share(downloadUrl);
      _snack('Link dibagikan.');
    } catch (e) {
      _snack('Gagal membagikan: $e');
    } finally {
      if (mounted) setState(() => _busyShare = false);
    }
    try {
      await _api.recordShare(s.sessionId!, 'link', sharedWith: downloadUrl);
    } catch (_) {}
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(mobileSessionProvider);
    final baseUrl = ref.watch(baseUrlProvider).valueOrNull ?? '';
    final savedPublicBaseUrl =
        ref.watch(publicBaseUrlProvider).valueOrNull ?? '';
    final hasExplicitPublic =
        ref.watch(hasPublicBaseUrlProvider).valueOrNull ?? false;
    final publicBaseUrl = savedPublicBaseUrl.isNotEmpty
        ? savedPublicBaseUrl
        : baseUrl;
    final hasSessionCode = s.sessionCode != null && s.sessionCode!.isNotEmpty;
    final fallbackUrl = hasSessionCode && publicBaseUrl.isNotEmpty
        ? joinUrl(publicBaseUrl, 'download/${s.sessionCode}')
        : '';
    final explicitUrl = hasExplicitPublic && savedPublicBaseUrl.isNotEmpty
        ? fallbackUrl
        : '';
    final serverUrl = s.downloadUrl ?? '';
    final downloadUrl = explicitUrl.isNotEmpty
        ? explicitUrl
        : serverUrl.isNotEmpty
        ? serverUrl
        : fallbackUrl;
    final linkIsLocalOnly = _isLocalOnlyUrl(downloadUrl);
    final imageUrl = _storageUrl(publicBaseUrl, s.digitalPath ?? s.printPath);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cetak & Unduh'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Foto siap!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Kode sesi: ${s.sessionCode ?? '-'}',
              style: const TextStyle(fontSize: 11, color: Colors.black54),
            ),
            const SizedBox(height: 4),
            Text(
              sessionInfoLabel(
                durationMinutes: s.durationMinutes,
                price: s.price,
              ),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: imageUrl.isEmpty
                  ? const Center(child: Text('Hasil render belum tersedia.'))
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(Icons.broken_image, size: 64),
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 8),
                    ],
                  ),
                  child: downloadUrl.isNotEmpty
                      ? QrImageView(
                          data: downloadUrl,
                          size: 140,
                          backgroundColor: Colors.white,
                          errorCorrectionLevel: QrErrorCorrectLevel.M,
                        )
                      : const SizedBox(
                          width: 140,
                          height: 140,
                          child: Center(child: Icon(Icons.qr_code, size: 48)),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Scan QR untuk mengunduh',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        downloadUrl.isEmpty
                            ? 'Kode sesi belum tersedia'
                            : downloadUrl,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Buka link di HP lain atau bagikan ke teman.',
                        style: TextStyle(fontSize: 11, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (linkIsLocalOnly || !hasExplicitPublic)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: Colors.orange.shade800,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        linkIsLocalOnly
                            ? 'QR berisi alamat lokal perangkat ini. Atur URL publik agar QR bisa dibuka dari HP lain.'
                            : 'Pastikan URL publik dapat diakses dari HP lain. Jika tidak, QR tidak bisa dibuka.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.orange.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => showServerSettingsDialog(context, ref),
                icon: const Icon(Icons.settings_ethernet, size: 16),
                label: const Text('Atur Server / URL Publik'),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busyPrint
                    ? null
                    : () => _print(publicBaseUrl, downloadUrl),
                icon: _busyPrint
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.print),
                label: const Text('Cetak Foto + Struk'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _busyReceipt
                    ? null
                    : () => _printReceiptOnly(downloadUrl),
                icon: _busyReceipt
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.receipt_long),
                label: const Text('Cetak Struk Saja'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _busyShare ? null : () => _share(downloadUrl),
                icon: _busyShare
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share),
                label: const Text('Bagikan Link'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () async {
                  await ref.read(mobileSessionProvider.notifier).complete();
                  ref.read(mobileSessionProvider.notifier).reset();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) => const WelcomeLogoScreen(),
                      ),
                      (_) => false,
                    );
                  }
                },
                child: const Text('Selesai — Kembali ke Awal'),
              ),
            ),
            Text(
              'Stiker dipilih: ${s.stickers.map((e) => e.sticker.name).join(", ")}',
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
