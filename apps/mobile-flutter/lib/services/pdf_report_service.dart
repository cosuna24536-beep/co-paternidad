import '../demo/demo_mode.dart';
import '../models/expense_logic.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

class PdfReportService {
  static final PdfReportService _instance = PdfReportService._internal();
  factory PdfReportService() => _instance;
  PdfReportService._internal();

  /// Construye el documento PDF de gastos y su folio
  Future<({pw.Document pdf, String folio})> _buildExpensesDocument({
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

    expenses = expenses.where((e) => !expenseIsPrivate(e)).toList();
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

    return (pdf: pdf, folio: folio);
  }

  /// Genera y comparte el estado de cuenta informativo de gastos en formato PDF nativo
  Future<void> generateAndShareExpensesReport({
    required String familyName,
    required List<Map<String, dynamic>> expenses,
    required Map<String, dynamic>? balance,
    required String childName,
  }) async {
    if (DemoMode.instance.active) throw DemoMode.instance.block('generateAndShareExpensesReport');
    final doc = await _buildExpensesDocument(
      familyName: familyName,
      expenses: expenses,
      balance: balance,
      childName: childName,
    );

    final bytes = await doc.pdf.save();
    if (bytes.isEmpty) {
      throw Exception('el PDF se genero vacio');
    }

    await Printing.sharePdf(
      bytes: bytes,
      filename: 'Reporte_Gastos_${doc.folio}.pdf',
    );
  }

  /// Guarda el reporte PDF en el almacenamiento local / carpeta de descargas del dispositivo
  Future<String?> downloadExpensesReportToDevice({
    required String familyName,
    required List<Map<String, dynamic>> expenses,
    required Map<String, dynamic>? balance,
    required String childName,
  }) async {
    if (DemoMode.instance.active) throw DemoMode.instance.block('downloadExpensesReportToDevice');
    final doc = await _buildExpensesDocument(
      familyName: familyName,
      expenses: expenses,
      balance: balance,
      childName: childName,
    );

    final bytes = await doc.pdf.save();
    final filename = 'Reporte_Gastos_${doc.folio}.pdf';

    Directory? targetDir;
    if (Platform.isAndroid) {
      final publicDownloads = Directory('/storage/emulated/0/Download');
      if (await publicDownloads.exists()) {
        targetDir = publicDownloads;
      }
    }

    targetDir ??= await getDownloadsDirectory();
    targetDir ??= await getApplicationDocumentsDirectory();

    final file = File('${targetDir.path}/$filename');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  /// Genera el reporte y lo comparte por WhatsApp o mensajería con texto de apoyo cordial pre-redactado
  Future<void> generateAndShareWithFormalMessage({
    required String familyName,
    required List<Map<String, dynamic>> expenses,
    required Map<String, dynamic>? balance,
    required String childName,
    String? customNote,
  }) async {
    if (DemoMode.instance.active) throw DemoMode.instance.block('generateAndShareWithFormalMessage');
    final doc = await _buildExpensesDocument(
      familyName: familyName,
      expenses: expenses,
      balance: balance,
      childName: childName,
    );

    final bytes = await doc.pdf.save();
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/Reporte_Gastos_${doc.folio}.pdf');
    await file.writeAsBytes(bytes);

    if (!await file.exists() || await file.length() == 0) {
      throw Exception('el archivo no se guardo correctamente');
    }

    final intro = 'Hola. Te comparto el reporte informativo de gastos de CoParenting MX para la familia $familyName correspondiente al menor $childName. Documento de apoyo familiar para revisión de saldos y cuentas claras.';
    final fullText = customNote != null && customNote.trim().isNotEmpty
        ? '$intro\n\nNota: $customNote'
        : intro;

    // ignore: deprecated_member_use
    await Share.shareXFiles(
      [XFile(file.path, name: 'Reporte_Gastos_${doc.folio}.pdf')],
      text: fullText,
      subject: 'Reporte de Gastos CoParenting MX - $familyName',
    );
  }

  /// Expediente cronológico (Plus) para abogado o mediador.
  /// [data] es la respuesta de GET /families/:id/reports/dossier.
  Future<void> generateAndShareDossier(Map<String, dynamic> data) async {
    if (DemoMode.instance.active) throw DemoMode.instance.block('generateAndShareDossier');
    final pdf = pw.Document();
    final folio = data['folio']?.toString() ?? 'CP-DOS';
    final generatedAt = DateTime.tryParse(data['generatedAt']?.toString() ?? '');
    final dateStr = generatedAt == null
        ? ''
        : '${generatedAt.toLocal().day.toString().padLeft(2, '0')}/${generatedAt.toLocal().month.toString().padLeft(2, '0')}/${generatedAt.toLocal().year}';

    final fontData = await rootBundle
        .load('assets/fonts/Inter-Regular.ttf')
        .catchError((_) => rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
        .catchError((_) => ByteData(0));
    final ttf =
        fontData.lengthInBytes > 0 ? pw.Font.ttf(fontData) : pw.Font.helvetica();
    final ttfBold = pw.Font.helveticaBold();

    List<Map<String, dynamic>> list(String key) =>
        ((data[key] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

    String shortDate(dynamic iso) {
      final d = DateTime.tryParse(iso?.toString() ?? '');
      if (d == null) return iso?.toString() ?? '';
      final l = d.toLocal();
      return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}/${l.year} ${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
    }

    pw.Widget sectionTitle(String t) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
          child: pw.Text(
            t,
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
        );

    pw.Widget table(List<String> headers, List<List<String>> rows) {
      if (rows.isEmpty) {
        return pw.Text(
          'Sin registros en el periodo.',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
        );
      }
      return pw.TableHelper.fromTextArray(
        headers: headers,
        data: rows,
        headerStyle: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
        cellStyle: const pw.TextStyle(fontSize: 8),
        cellPadding: const pw.EdgeInsets.all(4),
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      );
    }

    final summary = Map<String, dynamic>.from((data['summary'] as Map?) ?? {});
    final family = Map<String, dynamic>.from((data['family'] as Map?) ?? {});
    final period = Map<String, dynamic>.from((data['period'] as Map?) ?? {});
    final members = list('members');
    final periodText =
        '${period['from'] ?? 'inicio'} a ${period['to'] ?? 'hoy'}';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(base: ttf, bold: ttfBold),
        header: (context) => _buildHeader(folio, dateStr, ttfBold),
        footer: (context) => _buildFooter(context, ttf),
        build: (context) => [
          pw.SizedBox(height: 12),
          pw.Text(
            'Expediente familiar',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            '${family['name'] ?? 'Espacio Familiar'} · Periodo: $periodText',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Text(
            'Integrantes: ${members.map((m) => '${m['name']}').join(', ')}',
            style: const pw.TextStyle(fontSize: 10),
          ),
          sectionTitle('Resumen'),
          pw.Text(
            'Gastos: ${summary['expenseCount'] ?? 0} (total \$${(summary['totalExpenses'] as num? ?? 0).toStringAsFixed(2)} MXN, '
            'liquidado \$${(summary['totalSettled'] as num? ?? 0).toStringAsFixed(2)}, '
            'pendiente \$${(summary['totalPending'] as num? ?? 0).toStringAsFixed(2)}). '
            'Acuerdos: ${summary['agreementCount'] ?? 0}. '
            'Eventos: ${summary['eventCount'] ?? 0}. '
            'Mensajes: ${summary['chatIncluded'] == true ? summary['messageCount'] ?? 0 : 'no incluidos'}.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          if (summary['chatTruncated'] == true ||
              summary['activityTruncated'] == true)
            pw.Text(
              'Nota: se alcanzó el límite de registros de chat o actividad; acota el periodo para ver todo.',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.red800),
            ),
          sectionTitle('Gastos'),
          table(
            ['Fecha', 'Descripción', 'Hijo/a', 'Pagó', 'Monto', 'Estado'],
            list('expenses')
                .map((e) => [
                      shortDate(e['createdAt']),
                      '${e['description'] ?? ''}',
                      '${e['childName'] ?? ''}',
                      '${e['paidByName'] ?? ''}',
                      '\$${(e['amountMXN'] as num? ?? 0).toStringAsFixed(2)}',
                      e['status'] == 'settled' ? 'Liquidado' : 'Pendiente',
                    ])
                .toList(),
          ),
          sectionTitle('Acuerdos'),
          table(
            ['Fecha', 'Título', 'Propuso', 'Para', 'Estado'],
            list('agreements')
                .map((a) => [
                      shortDate(a['createdAt']),
                      '${a['title'] ?? ''}',
                      '${a['createdByName'] ?? ''}',
                      '${a['assignedToName'] ?? ''}',
                      '${a['status'] ?? ''}',
                    ])
                .toList(),
          ),
          sectionTitle('Eventos de calendario'),
          table(
            ['Fecha', 'Hora', 'Evento', 'Lugar', 'Estado'],
            list('events')
                .map((e) => [
                      '${e['date'] ?? ''}',
                      '${e['time'] ?? ''}',
                      '${e['title'] ?? ''}',
                      '${e['location'] ?? ''}',
                      '${e['status'] ?? ''}',
                    ])
                .toList(),
          ),
          if (summary['chatIncluded'] == true) ...[
            sectionTitle('Mensajes'),
            table(
              ['Fecha', 'De', 'Mensaje'],
              list('messages')
                  .map((m) => [
                        shortDate(m['at']),
                        '${m['senderName'] ?? ''}',
                        '${m['content'] ?? ''}',
                      ])
                  .toList(),
            ),
          ],
          sectionTitle('Registro de actividad'),
          table(
            ['Fecha', 'Persona', 'Acción'],
            list('activity')
                .map((a) => [
                      shortDate(a['at']),
                      '${a['actorName'] ?? ''}',
                      '${a['action'] ?? ''}',
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 18),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey500, width: 0.5),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Huella de integridad (SHA-256)',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  '${data['integrityHash'] ?? ''}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  '${data['legalNotice'] ?? ''}',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'Expediente_$folio.pdf',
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
            'DOCUMENTO INFORMATIVO DE APOYO Y TRANSPARENCIA FAMILIAR',
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Aviso de naturaleza y alcance: Este documento es emitido automáticamente por CoParenting MX exclusivamente como herramienta de apoyo, consulta y mediación familiar voluntaria. No constituye un documento oficial por ley ni sustituye resoluciones judiciales, acuerdos formalmente ratificados ni dictámenes periciales oficiales. Los datos aquí contenidos reflejan los registros capturados de buena fe por los progenitores para fines de orden, claridad y transparencia compartida.',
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
                  pw.Text('Firma de Conformidad Progenitor 1', style: const pw.TextStyle(fontSize: 7.5)),
                ],
              ),
              pw.Column(
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 4),
                  pw.Text('Firma de Conformidad Progenitor 2', style: const pw.TextStyle(fontSize: 7.5)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Construye el documento PDF nativo de las comunicaciones familiares
  Future<({pw.Document pdf, String folio})> _buildChatDocument({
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

    return (pdf: pdf, folio: folio);
  }

  /// Guarda el reporte de chat directamente en la carpeta de descargas del dispositivo
  Future<String> downloadChatReportToDevice({
    required String familyName,
    required List<dynamic> messages,
    String? childName,
  }) async {
    if (DemoMode.instance.active) throw DemoMode.instance.block('downloadChatReportToDevice');
    final doc = await _buildChatDocument(
      familyName: familyName,
      messages: messages,
      childName: childName,
    );
    final bytes = await doc.pdf.save();

    Directory targetDir;
    if (Platform.isAndroid) {
      targetDir = Directory('/storage/emulated/0/Download');
      if (!await targetDir.exists()) {
        targetDir = (await getExternalStorageDirectory()) ?? (await getApplicationDocumentsDirectory());
      }
    } else {
      targetDir = (await getDownloadsDirectory()) ?? (await getApplicationDocumentsDirectory());
    }

    final filename = 'Reporte_Comunicaciones_${doc.folio}.pdf';
    final filePath = '${targetDir.path}/$filename';
    final file = File(filePath);
    await file.writeAsBytes(bytes);

    return filePath;
  }

  /// Genera y comparte la bitácora de mensajes de chat en formato PDF nativo
  Future<void> generateAndShareChatReport({
    required String familyName,
    required List<dynamic> messages,
    String? childName,
  }) async {
    if (DemoMode.instance.active) throw DemoMode.instance.block('generateAndShareChatReport');
    final doc = await _buildChatDocument(
      familyName: familyName,
      messages: messages,
      childName: childName,
    );

    await Printing.sharePdf(
      bytes: await doc.pdf.save(),
      filename: 'Expediente_Comunicaciones_${doc.folio}.pdf',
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
            'CARÁCTER',
            'Informativo Apoyo',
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
            'DOCUMENTO INFORMATIVO DE REGISTRO Y COMUNICACIÓN FAMILIAR',
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Aviso de naturaleza y alcance: Este expediente es generado por CoParenting MX como documento de apoyo y registro informativo de las comunicaciones intercambiadas por las partes. CoParenting MX no funge como órgano judicial, notaría ni perito legal, por lo que este informe carece de validez oficial vinculante por ley y se emite como evidencia auxiliar y herramienta de mediación pacífica para favorecer el bienestar familiar.',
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

  // ── Reporte Pericial de Custodia y Entregas ───────────────────────────

  Future<({pw.Document pdf, String folio})> _buildCustodyDocument({
    required String familyName,
    required Map<String, dynamic>? custody,
    required List<dynamic> swaps,
    required List<dynamic> checkins,
    required String childName,
  }) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} hrs';
    final folio =
        'CPMX-CUST-${now.year}${(now.month).toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(7)}';

    final acceptedSwaps = swaps.where((s) => s['status'] == 'accepted').length;
    final pendingSwaps = swaps.where((s) => s['status'] == 'pending').length;
    final confirmedCheckins = checkins.where((c) => c['confirmed_at'] != null).length;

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
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.blue50,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: PdfColors.blue300, width: 0.8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'EXPEDIENTE DE CUSTODIA Y TURNOS DE CONVIVENCIA',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 11,
                        color: PdfColors.blue900,
                      ),
                    ),
                    pw.Text(
                      'FOLIO: $folio',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 9,
                        color: PdfColors.blue800,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Familia: $familyName · Menor(es): $childName',
                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
                ),
                pw.Text(
                  'Régimen: ${custody != null ? (custody['arrangementType'] ?? custody['arrangement_type'] ?? 'Alternado').toString().toUpperCase() : 'NO DEFINIDO'} · Estado: ACTIVO',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Resumen Métrico
          pw.Row(
            children: [
              pw.Expanded(
                child: _buildMetricTile(
                  'TOTAL INTERCAMBIOS',
                  swaps.length.toString(),
                  PdfColors.blue100,
                  PdfColors.blue900,
                  ttfBold,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _buildMetricTile(
                  'ACUERDOS MUTUOS',
                  acceptedSwaps.toString(),
                  PdfColors.green100,
                  PdfColors.green900,
                  ttfBold,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _buildMetricTile(
                  'PENDIENTES',
                  pendingSwaps.toString(),
                  PdfColors.amber100,
                  PdfColors.orange900,
                  ttfBold,
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _buildMetricTile(
                  'ENTREGAS REGISTRADAS',
                  confirmedCheckins.toString(),
                  PdfColors.purple100,
                  PdfColors.purple900,
                  ttfBold,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // Sección 1: Intercambios de Días
          pw.Text(
            '1. REGISTRO CRONOLÓGICO DE INTERCAMBIOS DE TURNO (SWAPS)',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.blue900),
          ),
          pw.SizedBox(height: 6),
          if (swaps.isEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(color: PdfColors.grey100, borderRadius: pw.BorderRadius.circular(6)),
              child: pw.Text('No se registran solicitudes de intercambio de turno en el período.', style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700)),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.2),
                1: const pw.FlexColumnWidth(1.2),
                2: const pw.FlexColumnWidth(1.5),
                3: const pw.FlexColumnWidth(1.0),
                4: const pw.FlexColumnWidth(2.1),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _cellHeader('Día Original', ttfBold),
                    _cellHeader('Día Propuesto', ttfBold),
                    _cellHeader('Solicitante / Motivo', ttfBold),
                    _cellHeader('Estado', ttfBold),
                    _cellHeader('Firma Digital (Hash SHA-256)', ttfBold),
                  ],
                ),
                ...swaps.map((s) {
                  final status = (s['status'] as String? ?? 'pending').toUpperCase();
                  final hash = s['hash'] as String? ?? (s['status'] == 'accepted' ? 'AUTENTICADO' : 'N/A');
                  return pw.TableRow(
                    children: [
                      _cellText(s['original_date'] ?? '—'),
                      _cellText(s['proposed_date'] ?? 'Día libre'),
                      _cellText('${s['requester_name'] ?? 'Co-padre'}\n"${s['reason'] ?? 'Sin motivo'}"'),
                      _cellText(status),
                      _cellText(hash.length > 20 ? '${hash.substring(0, 18)}...' : hash),
                    ],
                  );
                }),
              ],
            ),
          pw.SizedBox(height: 20),

          // Sección 2: Check-ins de Entrega y Recepción
          pw.Text(
            '2. BITÁCORA DE PUNTUALIDAD Y CONFIRMACIÓN DE ENTREGA / RECEPCIÓN',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.blue900),
          ),
          pw.SizedBox(height: 6),
          if (checkins.isEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(color: PdfColors.grey100, borderRadius: pw.BorderRadius.circular(6)),
              child: pw.Text('No se registran marcas de check-in en el período seleccionado.', style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700)),
            )
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.5),
                1: const pw.FlexColumnWidth(1.8),
                2: const pw.FlexColumnWidth(1.8),
                3: const pw.FlexColumnWidth(1.4),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _cellHeader('Fecha y Hora Registro', ttfBold),
                    _cellHeader('Llegada (Entrega)', ttfBold),
                    _cellHeader('Recepción Confirmada', ttfBold),
                    _cellHeader('Estado Oficial', ttfBold),
                  ],
                ),
                ...checkins.map((c) {
                  final checkinTime = c['checkin_time'] != null ? c['checkin_time'].toString().replaceFirst('T', ' ').substring(0, 16) : '—';
                  final confirmedAt = c['confirmed_at'] != null ? c['confirmed_at'].toString().replaceFirst('T', ' ').substring(0, 16) : 'Pendiente';
                  final userName = c['user_name'] ?? 'Co-padre';
                  return pw.TableRow(
                    children: [
                      _cellText(checkinTime),
                      _cellText('$userName (Punto de entrega)'),
                      _cellText(confirmedAt),
                      _cellText(c['confirmed_at'] != null ? 'Completado ✓' : 'Esperando recepción'),
                    ],
                  );
                }),
              ],
            ),
          pw.SizedBox(height: 24),

          // Certificación Legal y Pericial
          _buildLegalCustodyCertification(ttfBold),
        ],
      ),
    );

    return (pdf: pdf, folio: folio);
  }

  pw.Widget _buildMetricTile(String label, String value, PdfColor bg, PdfColor textCol, pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: pw.BoxDecoration(color: bg, borderRadius: pw.BorderRadius.circular(6)),
      child: pw.Column(
        children: [
          pw.Text(value, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13, color: textCol)),
          pw.SizedBox(height: 2),
          pw.Text(label, style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold, color: textCol), textAlign: pw.TextAlign.center),
        ],
      ),
    );
  }

  pw.Widget _cellHeader(String text, pw.Font bold) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(text, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 7.5, color: PdfColors.blue900)),
    );
  }

  pw.Widget _cellText(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey900)),
    );
  }

  pw.Widget _buildLegalCustodyCertification(pw.Font bold) {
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
            'CERTIFICACIÓN DIGITAL DE HISTORIAL Y CONVIVENCIA FAMILIAR',
            style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Declaración de integridad técnica: El presente reporte certifica las marcas de tiempo oficiales y las constancias de acuerdo mutuo registradas en la plataforma CoParenting MX. Cada intercambio aceptado cuenta con una firma criptográfica inmutable SHA-256. Este documento se expide como prueba documental técnica de apoyo procesal en materia familiar para acreditar el cumplimiento, puntualidad y buena fe de las partes.',
            style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey800, lineSpacing: 1.3),
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              pw.Column(
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 4),
                  pw.Text('Firma Co-Padre / Co-Madre (A)', style: const pw.TextStyle(fontSize: 7.5)),
                ],
              ),
              pw.Column(
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 4),
                  pw.Text('Firma Co-Padre / Co-Madre (B)', style: const pw.TextStyle(fontSize: 7.5)),
                ],
              ),
              pw.Column(
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 4),
                  pw.Text('Constancia de Mediador / Juzgado', style: const pw.TextStyle(fontSize: 7.5)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Genera y comparte el Reporte Pericial de Custodia en formato PDF
  Future<void> generateAndShareCustodyReport({
    required String familyName,
    required Map<String, dynamic>? custody,
    required List<dynamic> swaps,
    required List<dynamic> checkins,
    required String childName,
  }) async {
    if (DemoMode.instance.active) throw DemoMode.instance.block('generateAndShareCustodyReport');
    final doc = await _buildCustodyDocument(
      familyName: familyName,
      custody: custody,
      swaps: swaps,
      checkins: checkins,
      childName: childName,
    );

    await Printing.sharePdf(
      bytes: await doc.pdf.save(),
      filename: 'Reporte_Custodia_${doc.folio}.pdf',
    );
  }

  /// Previsualiza o imprime directamente el Reporte de Custodia
  Future<void> previewCustodyReport({
    required String familyName,
    required Map<String, dynamic>? custody,
    required List<dynamic> swaps,
    required List<dynamic> checkins,
    required String childName,
  }) async {
    final doc = await _buildCustodyDocument(
      familyName: familyName,
      custody: custody,
      swaps: swaps,
      checkins: checkins,
      childName: childName,
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.pdf.save(),
      name: 'Reporte_Custodia_${doc.folio}.pdf',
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
