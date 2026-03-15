import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

class ReceiptWidget {
  static Future<void> printReceipt(
    Map<String, dynamic> orderData, {
    String? printerUrl,
  }) async {
    final pdf = pw.Document();
    final date = DateTime.now();
    final formatter = NumberFormat("#,###");

    // Load font dengan Unicode coverage lengkap (support ↳)
    final font = await PdfGoogleFonts.notoSansRegular();
    final fontBold = await PdfGoogleFonts.notoSansBold();
    final fontItalic = await PdfGoogleFonts.notoSansItalic();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        theme: pw.ThemeData.withFont(
          base: font,
          bold: fontBold,
          italic: fontItalic,
        ),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                'PURE.cf',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text('Jl. Jend. Sudirman No. 1'),
              pw.Text('Telp: 08123456789'),
              pw.Divider(),
              pw.Text('Date: ${DateFormat('yyyy-MM-dd HH:mm').format(date)}'),
              pw.Text('Order ID: #${orderData['id']}'),
              // pw.Text('Table: ${orderData['table']}'), // Removed
              pw.Divider(),
              pw.ListView.builder(
                itemCount: orderData['items'].length,
                itemBuilder: (context, index) {
                  final item = orderData['items'][index];
                  final note = item['note'] as String?;
                  return pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        children: [
                          // Nama item — mengambil sisa ruang
                          pw.Expanded(
                            child: pw.Text(
                              item['name'],
                              style: const pw.TextStyle(fontSize: 8),
                            ),
                          ),
                          pw.SizedBox(width: 4),
                          // qty x harga satuan — lebar tetap
                          pw.SizedBox(
                            width: 72,
                            child: pw.Text(
                              '${item['qty']} x ${formatter.format(item['price'])}',
                              style: const pw.TextStyle(fontSize: 8),
                              textAlign: pw.TextAlign.right,
                            ),
                          ),
                          pw.SizedBox(width: 4),
                          // subtotal — lebar tetap
                          pw.SizedBox(
                            width: 56,
                            child: pw.Text(
                              formatter.format(item['price'] * item['qty']),
                              style: const pw.TextStyle(fontSize: 8),
                              textAlign: pw.TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                      // Note per item (jika ada)
                      if (note != null && note.isNotEmpty)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 2),
                          child: pw.Text(
                            '> $note',
                            style: pw.TextStyle(
                              fontSize: 7,
                              fontStyle: pw.FontStyle.italic,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'TOTAL',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    'Rp ${formatter.format(orderData['total'])}',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              if (orderData['nominal'] != null) ...[
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Tunai'),
                    pw.Text('Rp ${formatter.format(orderData['nominal'])}'),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Kembalian',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      'Rp ${formatter.format(orderData['kembalian'])}',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
              ],
              pw.Divider(),
              if (orderData['paymentMethod'] != null)
                pw.Text(
                  'Payment: ${orderData['paymentMethod']}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              pw.SizedBox(height: 20),
              pw.Text(
                'Thank you for your visit!',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          );
        },
      ),
    );

    final pdfBytes = await pdf.save();

    if (printerUrl != null) {
      // Direct print — tanpa dialog
      final printers = await Printing.listPrinters();
      final printer = printers.where((p) => p.url == printerUrl).firstOrNull;
      if (printer != null) {
        await Printing.directPrintPdf(
          printer: printer,
          onLayout: (_) async => pdfBytes,
          name: 'Receipt_${orderData['id']}',
        );
        return;
      }
    }
    // Fallback: tampilkan dialog print
    await Printing.layoutPdf(
      onLayout: (_) async => pdfBytes,
      name: 'Receipt_${orderData['id']}',
    );
  }
}
