import 'dart:typed_data';
import 'package:get/get.dart';
import 'package:kasirku/helpers/currency_formatter.dart';
import 'package:kasirku/helpers/date_formatter.dart';
import 'package:kasirku/models/transaction_model.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Generates offline-capable thermal POS receipt PDFs and handles
/// native sharing (WhatsApp / share sheet) and printing preview.
class ReceiptService extends GetxService {
  /// Builds an 80mm thermal-style receipt PDF document as raw bytes.
  /// Uses built-in PDF fonts so receipt generation succeeds even when offline.
  Future<Uint8List> buildReceiptPdf(
    TransactionModel trx, {
    String shopName = 'WARUNG KASIRKU',
    String shopAddress = '',
    String cashierName = 'Pemilik',
  }) async {
    final doc = pw.Document(
      title: 'Struk ${trx.invoiceCode}',
      author: shopName,
    );

    final regular = pw.Font.helvetica();
    final bold = pw.Font.helveticaBold();
    final mono = pw.Font.courier();
    final monoBold = pw.Font.courierBold();

    final cleanShop =
        shopName.trim().isEmpty ? 'WARUNG KASIRKU' : shopName.trim();
    final cleanAddress = shopAddress.trim();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Shop Header
              pw.Center(
                child: pw.Text(
                  cleanShop.toUpperCase(),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: bold, fontSize: 13),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Center(
                child: pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#F7C325'),
                    borderRadius: pw.BorderRadius.circular(10),
                    border: pw.Border.all(
                      color: PdfColor.fromHex('#1A1A1A'),
                      width: 1,
                    ),
                  ),
                  child: pw.Text(
                    'KASIRKU',
                    style: pw.TextStyle(font: bold, fontSize: 8),
                  ),
                ),
              ),
              if (cleanAddress.isNotEmpty) ...[
                pw.SizedBox(height: 4),
                pw.Center(
                  child: pw.Text(
                    cleanAddress,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      font: regular,
                      fontSize: 8,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
              ],
              _pdfDashedDivider(),

              // Transaction Metadata
              _metaRow(
                'No. Struk',
                trx.invoiceCode,
                regular: regular,
                valueFont: monoBold,
              ),
              pw.SizedBox(height: 2),
              _metaRow(
                'Tanggal',
                DateFormatter.formatDateTime(trx.tanggal),
                regular: regular,
                valueFont: mono,
              ),
              pw.SizedBox(height: 2),
              _metaRow(
                'Kasir',
                cashierName,
                regular: regular,
                valueFont: bold,
              ),
              pw.SizedBox(height: 2),
              _metaRow(
                'Status',
                trx.isSynced ? 'Tersimpan Cloud' : 'Tersimpan Lokal',
                regular: regular,
                valueFont: bold,
              ),
              _pdfDashedDivider(),

              // Itemized List
              ...trx.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 5),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              item.product.nama,
                              style: pw.TextStyle(font: bold, fontSize: 9),
                            ),
                            pw.Text(
                              '${item.qty} x ${CurrencyFormatter.format(item.product.harga)}',
                              style: pw.TextStyle(
                                font: mono,
                                fontSize: 8,
                                color: PdfColors.grey700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      pw.SizedBox(width: 6),
                      pw.Text(
                        CurrencyFormatter.format(item.subtotal),
                        style: pw.TextStyle(font: monoBold, fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ),
              _pdfDashedDivider(),

              // Totals Breakdown
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Total (${trx.totalItems} Item)',
                    style: pw.TextStyle(font: bold, fontSize: 10),
                  ),
                  pw.Text(
                    CurrencyFormatter.format(trx.total),
                    style: pw.TextStyle(font: monoBold, fontSize: 11),
                  ),
                ],
              ),
              pw.SizedBox(height: 3),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Tunai',
                    style: pw.TextStyle(
                      font: regular,
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    CurrencyFormatter.format(trx.bayar),
                    style: pw.TextStyle(font: mono, fontSize: 9),
                  ),
                ],
              ),
              pw.SizedBox(height: 5),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#FFDF94'),
                  borderRadius: pw.BorderRadius.circular(4),
                  border: pw.Border.all(
                    color: PdfColor.fromHex('#1A1A1A'),
                    width: 0.8,
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Kembalian',
                      style: pw.TextStyle(font: bold, fontSize: 9.5),
                    ),
                    pw.Text(
                      CurrencyFormatter.format(trx.kembalian),
                      style: pw.TextStyle(font: monoBold, fontSize: 10),
                    ),
                  ],
                ),
              ),
              _pdfDashedDivider(),

              // Footer
              pw.Center(
                child: pw.Text(
                  'Terima kasih sudah berbelanja!',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(font: bold, fontSize: 9),
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Center(
                child: pw.Text(
                  'Dicetak via Aplikasi KASIRKU',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    font: regular,
                    fontSize: 8,
                    color: PdfColors.grey700,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  /// Generates the receipt PDF and opens the native share sheet (WhatsApp, etc.).
  Future<void> shareReceiptPdf(
    TransactionModel trx, {
    String shopName = 'WARUNG KASIRKU',
    String shopAddress = '',
    String cashierName = 'Pemilik',
  }) async {
    final bytes = await buildReceiptPdf(
      trx,
      shopName: shopName,
      shopAddress: shopAddress,
      cashierName: cashierName,
    );

    final sanitizedCode =
        trx.invoiceCode.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
    final fileName =
        'struk_${sanitizedCode.isEmpty ? trx.id : sanitizedCode}.pdf';

    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            name: fileName,
            mimeType: 'application/pdf',
          ),
        ],
        subject: 'Struk ${trx.invoiceCode} — $shopName',
        text:
            'Struk transaksi ${trx.invoiceCode} dari $shopName sebesar ${CurrencyFormatter.format(trx.total)}. Terima kasih sudah berbelanja!',
      ),
    );
  }

  /// Opens the native print / PDF preview dialog via `printing`.
  Future<void> printReceipt(
    TransactionModel trx, {
    String shopName = 'WARUNG KASIRKU',
    String shopAddress = '',
    String cashierName = 'Pemilik',
  }) async {
    await Printing.layoutPdf(
      name: 'Struk ${trx.invoiceCode}',
      format: PdfPageFormat.roll80,
      onLayout: (_) => buildReceiptPdf(
        trx,
        shopName: shopName,
        shopAddress: shopAddress,
        cashierName: cashierName,
      ),
    );
  }

  pw.Widget _metaRow(
    String label,
    String value, {
    required pw.Font regular,
    required pw.Font valueFont,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            font: regular,
            fontSize: 8,
            color: PdfColors.grey700,
          ),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(font: valueFont, fontSize: 8.5),
        ),
      ],
    );
  }

  pw.Widget _pdfDashedDivider() {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 7),
      child: pw.LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints?.maxWidth ?? 180;
          final dashCount = (width / 6).floor().clamp(10, 80);
          return pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: List.generate(
              dashCount,
              (_) => pw.Container(
                width: 3,
                height: 0.8,
                color: PdfColor.fromHex('#1A1A1A'),
              ),
            ),
          );
        },
      ),
    );
  }
}
