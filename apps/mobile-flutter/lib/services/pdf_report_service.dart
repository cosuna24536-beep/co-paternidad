import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfReportService {
  static final PdfReportService _instance = PdfReportService._internal();
  factory PdfReportService() => _instance;
  PdfReportService._internal();

  /// Genera y comparte el estado de cuenta formal de gastos en formato PDF nativo
  Future<void> generateAndShareExpensesReport({
    required String familyName,
    required List<Map<String, dynamic>> expenses,
    required Map<String, dynamic>? balance,
    required String childName,
  }) async {
    final pdf = pw.Document();

    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} hrs';
    final folio =
        'CPMX-${now.year}${(now.month).toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(7)}';

    final theyOwe = (balance?['theyOwe'] as num?)?.toDouble() ?? 0.0;
    final iOwe = (balance?['iOwe'] as num?)?.toDouble() ?? 0.0;
    final totalSpent = expenses.fold<double>(
      0.0,
      (acc, e) => acc + ((e['amountMXN'] as num?)?.toDouble() ?? 0.0),
    );

    // Cargar fuente legible
    final fontData = await rootBundle.load('assets/fonts/Inter-Regular.ttf').catchError((_) {
      return rootBundle.load('assets/fonts/Roboto-Regular.ttf');
    }).catchError((_) {
      return ByteData(0);
    });
    
    final ttf = fontData.lengthInBytes > 0 ? pw.Font.ttf(fontData) : pw.Font.helvetica();
    final ttfBold = pw.Font.helveticaBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(base: ttf, bold: ttfBold),
        header: (context) => _buildHeader(folio, dateStr, ttfBold),
        footer: (context) => _buildFooter(context, ttf),
        build: (context) => [
          pw.SizedBox(height: 12),
          _buildFamilyInfo(familyName, childName, ttfBold),
          pw.SizedBox(height: 16),
          _buildSummaryCards(totalSpent, theyOwe, iOwe, ttfBold),
          pw.SizedBox(height: 20),
          _buildExpensesTable(expenses, ttfBold),
          pw.SizedBox(height: 24),
          _buildLegalCertification(ttfBold),
        ],
      ),
    );

    // Abrir menú nativo de compartir / imprimir PDF
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'Estado_Cuenta_Gastos_$folio.pdf',
    );
  }

  pw.Widget _buildHeader(String folio, String dateStr, pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.blue900, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'COPARENTING MX',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
              pw.Text(
                'Plataforma de Mediación y Transparencia Familiar',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'FOLIO: $folio',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
              pw.Text(
                'Emisión: $dateStr',
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFamilyInfo(String familyName, String childName, pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Espacio Familiar:',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
              ),
              pw.Text(
                familyName,
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Hijo(s) Representado(s):',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
              ),
              pw.Text(
                childName.isNotEmpty ? childName : 'Menores del núcleo familiar',
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSummaryCards(double total, double theyOwe, double iOwe, pw.Font bold) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: _buildMetricBox(
            'TOTAL REGISTRADO',
            '\$${total.toStringAsFixed(2)} MXN',
            PdfColors.blue900,
            bold,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildMetricBox(
            'TE DEBEN (A FAVOR)',
            '\$${theyOwe.toStringAsFixed(2)} MXN',
            PdfColors.green800,
            bold,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildMetricBox(
            'DEBES (PENDIENTE)',
            '\$${iOwe.toStringAsFixed(2)} MXN',
            iOwe > 0 ? PdfColors.deepOrange800 : PdfColors.grey800,
            bold,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildMetricBox(String title, String value, PdfColor color, pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            title,
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: color,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  pw.Widget _buildExpensesTable(List<Map<String, dynamic>> expenses, pw.Font bold) {
    if (expenses.isEmpty) {
      return pw.Center(
        child: pw.Padding(
          padding: const pw.EdgeInsets.all(20),
          child: pw.Text(
            'No hay gastos registrados en el periodo seleccionado.',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
        ),
      );
    }

    final headers = ['CONCEPTO', 'HIJO', 'PAGADO POR', 'MONTO MXN', 'ESTADO'];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: expenses.map((e) {
        final amount = (e['amountMXN'] as num?)?.toDouble() ?? 0.0;
        final isSettled = e['status'] == 'settled';
        return [
          e['description'] ?? 'Gasto escolar/general',
          e['childName'] ?? 'Hijo',
          e['paidByName'] ?? 'Padre/Madre',
          '\$${amount.toStringAsFixed(2)}',
          isSettled ? 'LIQUIDADO' : 'PENDIENTE',
        ];
      }).toList(),
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: PdfColors.grey200, width: 0.5),
        bottom: pw.BorderSide(color: PdfColors.grey300, width: 1),
      ),
      headerStyle: pw.TextStyle(
        fontSize: 8,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
      cellStyle: const pw.TextStyle(fontSize: 8.5),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerLeft,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.center,
      },
    );
  }

  pw.Widget _buildLegalCertification(pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
        borderRadius: pw.BorderRadius.circular(6),
        color: PdfColors.grey50,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'CERTIFICACIÓN DE INMUTABILIDAD Y VALIDEZ PROBATORIA',
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Este documento es emitido automáticamente por la plataforma CoParenting MX y refleja la totalidad de las aportaciones y balances asentados por las partes bajo estricto principio de buena fe y rendición de cuentas compartida. Cada registro cuenta con marca temporal inmutable, firma digital del emisor y respaldos cotejables para su exhibición ante instancias judiciales o centros de mediación familiar.',
            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey800, lineSpacing: 1.3),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              pw.Column(
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 4),
                  pw.Text('Firma Progenitor 1', style: const pw.TextStyle(fontSize: 7.5)),
                ],
              ),
              pw.Column(
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 4),
                  pw.Text('Firma Progenitor 2', style: const pw.TextStyle(fontSize: 7.5)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Genera y comparte la bitácora legal certificada de mensajes de chat en formato PDF nativo
  Future<void> generateAndShareChatReport({
    required String familyName,
    required List<dynamic> messages,
    String? childName,
  }) async {
    final pdf = pw.Document();

    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} hrs';
    final folio =
        'CPMX-CHAT-${now.year}${(now.month).toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(7)}';

    // Cargar fuente legible
    final fontData = await rootBundle.load('assets/fonts/Inter-Regular.ttf').catchError((_) {
      return rootBundle.load('assets/fonts/Roboto-Regular.ttf');
    }).catchError((_) {
      return ByteData(0);
    });

    final ttf = fontData.lengthInBytes > 0 ? pw.Font.ttf(fontData) : pw.Font.helvetica();
    final ttfBold = pw.Font.helveticaBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(base: ttf, bold: ttfBold),
        header: (context) => _buildHeader(folio, dateStr, ttfBold),
        footer: (context) => _buildFooter(context, ttf),
        build: (context) => [
          pw.SizedBox(height: 12),
          _buildFamilyInfo(familyName, childName ?? '', ttfBold),
          pw.SizedBox(height: 16),
          _buildChatSummaryCards(messages.length, ttfBold),
          pw.SizedBox(height: 18),
          _buildChatMessagesList(messages, ttf, ttfBold),
          pw.SizedBox(height: 24),
          _buildLegalChatCertification(ttfBold),
        ],
      ),
    );

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'Expediente_Comunicaciones_$folio.pdf',
    );
  }

  pw.Widget _buildChatSummaryCards(int totalMessages, pw.Font bold) {
    return pw.Row(
      children: [
        pw.Expanded(
          child: _buildMetricBox(
            'TOTAL DE MENSAJES',
            '$totalMessages registros',
            PdfColors.blue900,
            bold,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildMetricBox(
            'INTEGRIDAD',
            'Inalterable',
            PdfColors.green800,
            bold,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: _buildMetricBox(
            'FIN LEGAL',
            'Probatorio',
            PdfColors.blueGrey800,
            bold,
          ),
        ),
      ],
    );
  }

  pw.Widget _buildChatMessagesList(List<dynamic> messages, pw.Font font, pw.Font bold) {
    if (messages.isEmpty) {
      return pw.Center(
        child: pw.Padding(
          padding: const pw.EdgeInsets.all(20),
          child: pw.Text(
            'No hay comunicaciones registradas en este espacio familiar.',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
        ),
      );
    }

    final headers = ['FECHA / HORA', 'REMITENTE', 'COMUNICACIÓN CERTIFICADA'];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: messages.map((m) {
        final sender = m['sender_name']?.toString() ?? 'Progenitor';
        final text = m['content']?.toString() ?? '';
        final rawDate = m['created_at'] ?? m['createdAt'];
        String timeStr = 'N/D';
        if (rawDate != null) {
          try {
            final dt = DateTime.parse(rawDate.toString()).toLocal();
            timeStr =
                '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}\n${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} hrs';
          } catch (_) {
            timeStr = rawDate.toString();
          }
        }
        return [timeStr, sender, text];
      }).toList(),
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: PdfColors.grey200, width: 0.5),
        bottom: pw.BorderSide(color: PdfColors.grey300, width: 1),
      ),
      headerStyle: pw.TextStyle(
        fontSize: 8,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
      cellStyle: const pw.TextStyle(fontSize: 8),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      cellAlignments: {
        0: pw.Alignment.topLeft,
        1: pw.Alignment.topLeft,
        2: pw.Alignment.topLeft,
      },
    );
  }

  pw.Widget _buildLegalChatCertification(pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
        borderRadius: pw.BorderRadius.circular(6),
        color: PdfColors.grey50,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'CERTIFICACIÓN DE INMUTABILIDAD DE MENSAJES Y VALIDEZ PROBATORIA',
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Se certifica que la relación de mensajes expuesta en el presente instrumento constituye una transcripción fidedigna de las comunicaciones intercambiadas por las partes a través del canal cifrado de CoParenting MX. La plataforma impide técnicamente la edición o borrado unilateral posterior de mensajes enviados, conservando los registros cronológicos y firmas del remitente para su plena validez en audiencias familiares, convenios de coparentalidad y mediación.',
            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey800, lineSpacing: 1.3),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              pw.Column(
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 4),
                  pw.Text('Firma Solicitante', style: const pw.TextStyle(fontSize: 7.5)),
                ],
              ),
              pw.Column(
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 4),
                  pw.Text('Firma de Notificación / Mediador', style: const pw.TextStyle(fontSize: 7.5)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context, pw.Font font) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 10),
      child: pw.Text(
        'Página ${context.pageNumber} de ${context.pagesCount} - Generado por CoParenting MX',
        style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey500),
      ),
    );
  }
}

final pdfReportService = PdfReportService();
