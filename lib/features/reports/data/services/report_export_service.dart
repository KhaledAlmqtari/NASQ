import 'dart:io';
import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:finance_departments/core/design_system/components/app_money_text.dart';
import 'package:finance_departments/features/associations/domain/entities/association_summary.dart';
import 'package:finance_departments/features/membership/domain/entities/member_overview.dart';
import 'package:finance_departments/features/payments/domain/entities/financial_records.dart';

/// خدمة توليد وتصدير التقارير الفعلية بصيغتي PDF وExcel (.xlsx) (الجزء العشرون).
class ReportExportService {
  /// بناء مستند PDF للتقرير العام للجمعية ومشاركته أو طباعته
  Future<Uint8List> buildAssociationPdfReport({
    required AssociationSummary summary,
    required List<PaymentRecordItem> payments,
    required List<PayoutItem> payouts,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Association Report: ${summary.name} (${summary.associationCode})',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Cycle #${summary.cycleNumber} | Status: ${summary.status}'),
          pw.Text(
            'Actual Fund Balance: ${AppMoneyText.formatMinorAmount(summary.actualFundBalanceMinor, summary.currencyCode)}',
          ),
          pw.Text(
            'Total Collected: ${AppMoneyText.formatMinorAmount(summary.totalCollectedMinor, summary.currencyCode)} | '
            'Total Due: ${AppMoneyText.formatMinorAmount(summary.totalDueMinor, summary.currencyCode)}',
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Confirmed Payments (${payments.length})',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (payments.isNotEmpty)
            pw.TableHelper.fromTextArray(
              headers: ['Receipt', 'Member', 'Method', 'Amount', 'Status'],
              data: payments
                  .map((p) => [
                        p.receiptNumber,
                        p.memberName,
                        p.paymentMethod,
                        AppMoneyText.formatMinorAmount(p.amountMinor, summary.currencyCode),
                        p.status,
                      ])
                  .toList(),
            ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Payout Schedule (${payouts.length})',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          if (payouts.isNotEmpty)
            pw.TableHelper.fromTextArray(
              headers: ['Member', 'Expected Amount', 'Status'],
              data: payouts
                  .map((p) => [
                        p.memberName,
                        AppMoneyText.formatMinorAmount(
                          p.expectedAmountMinor,
                          summary.currencyCode,
                        ),
                        p.status,
                      ])
                  .toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  /// مشاركة أو طباعة تقرير PDF مباشرة
  Future<void> sharePdfReport({
    required AssociationSummary summary,
    required List<PaymentRecordItem> payments,
    required List<PayoutItem> payouts,
  }) async {
    final bytes = await buildAssociationPdfReport(
      summary: summary,
      payments: payments,
      payouts: payouts,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'report_${summary.associationCode}_cycle_${summary.cycleNumber}.pdf',
    );
  }

  /// تصدير التقرير إلى ملف Excel (.xlsx) حقيقي
  Future<File> exportExcelReport({
    required AssociationSummary summary,
    required List<PaymentRecordItem> payments,
    required List<PayoutItem> payouts,
    String? customDirectoryPath,
  }) async {
    final excel = Excel.createExcel();
    final paySheet = excel['Payments'];
    paySheet.appendRow([
      TextCellValue('Receipt'),
      TextCellValue('Member'),
      TextCellValue('Amount'),
      TextCellValue('Method'),
      TextCellValue('Status'),
    ]);
    for (final p in payments) {
      paySheet.appendRow([
        TextCellValue(p.receiptNumber),
        TextCellValue(p.memberName),
        IntCellValue(p.amountMinor),
        TextCellValue(p.paymentMethod),
        TextCellValue(p.status),
      ]);
    }

    final payoutSheet = excel['Payouts'];
    payoutSheet.appendRow([
      TextCellValue('Member'),
      TextCellValue('Expected Amount'),
      TextCellValue('Status'),
    ]);
    for (final p in payouts) {
      payoutSheet.appendRow([
        TextCellValue(p.memberName),
        IntCellValue(p.expectedAmountMinor),
        TextCellValue(p.status),
      ]);
    }

    final encoded = excel.encode();
    final dirPath = customDirectoryPath ?? (await getApplicationDocumentsDirectory()).path;
    final file = File(
      '$dirPath/report_${summary.associationCode}_cycle_${summary.cycleNumber}.xlsx',
    );
    await file.writeAsBytes(encoded ?? [], flush: true);
    return file;
  }

  /// بناء ومشاركة كشف حساب عضو محدد بصيغة PDF
  Future<void> shareMemberStatementPdf({
    required AssociationSummary summary,
    required MemberOverview member,
    required List<PaymentRecordItem> memberPayments,
    required List<PayoutItem> memberPayouts,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Member Statement: ${member.displayName}',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Text('Association: ${summary.name} (${summary.associationCode})'),
          pw.Text('Active Shares: ${member.activeSharesCount} | Delays: ${member.delaysCount}'),
          pw.Text(
            'Total Paid: ${AppMoneyText.formatMinorAmount(member.totalPaidMinor, summary.currencyCode)} | '
            'Total Due: ${AppMoneyText.formatMinorAmount(member.totalDueMinor, summary.currencyCode)}',
          ),
          pw.SizedBox(height: 14),
          if (memberPayments.isNotEmpty)
            pw.TableHelper.fromTextArray(
              headers: ['Receipt', 'Method', 'Amount', 'Status'],
              data: memberPayments
                  .map((p) => [
                        p.receiptNumber,
                        p.paymentMethod,
                        AppMoneyText.formatMinorAmount(p.amountMinor, summary.currencyCode),
                        p.status,
                      ])
                  .toList(),
            ),
          pw.SizedBox(height: 14),
          if (memberPayouts.isNotEmpty)
            pw.TableHelper.fromTextArray(
              headers: ['Payout Amount', 'Status'],
              data: memberPayouts
                  .map((p) => [
                        AppMoneyText.formatMinorAmount(
                          p.expectedAmountMinor,
                          summary.currencyCode,
                        ),
                        p.status,
                      ])
                  .toList(),
            ),
        ],
      ),
    );
    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: 'statement_${member.membershipId}.pdf',
    );
  }
}
