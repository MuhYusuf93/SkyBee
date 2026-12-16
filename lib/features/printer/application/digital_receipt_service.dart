import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:kasir_platform/kasir_platform.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/domain/app_error.dart';
import '../../../core/domain/value_types.dart';
import '../../../core/platform/browser_tools.dart';
import '../../../data/database/database_coordinator.dart';
import '../../cashier/application/cashier_store.dart';
import '../../management/application/management_service.dart';
import '../domain/printer_profile.dart';
import 'receipt_layout.dart';
import 'receipt_pdf.dart';
import 'receipt_snapshots.dart';

enum DigitalReceiptFormat { text, pdf }

final class DigitalReceiptDocument {
  const DigitalReceiptDocument(this.filename, this.layout);
  final String filename;
  final ReceiptLayout layout;
  String get text => layout.lines.map((line) => line.text).join('\n');
}

/// Uses the committed public snapshot and the same presentation facts as
/// paper. Sharing can neither write a print job nor resolve paper delivery.
final class DigitalReceiptService {
  const DigitalReceiptService(
    this.database,
    this.cashier,
    this.access,
    this.platform,
  );
  final DatabaseCoordinator database;
  final CashierStore cashier;
  final ManagementService access;
  final KasirPlatform platform;

  Future<T> _authorized<T>(
    bool history,
    Future<T> Function(DatabaseExecutor) operation,
  ) {
    if (!history) return cashier.read(database, operation);
    return database.read((db) async {
      await access.authorize(db);
      final result = await operation(db);
      await access.authorize(db);
      return result;
    });
  }

  Future<DigitalReceiptDocument> document(
    EntityId sale, {
    required bool history,
    required String language,
  }) => _authorized(history, (db) async {
    final receipt = await cashier.receipt(db, sale);
    final snapshot = await ReceiptSnapshots.read(db, receipt, legacy: true);
    final number = receipt.number.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '-');
    final stamp = DateTime.fromMillisecondsSinceEpoch(
      receipt.createdAt,
      isUtc: true,
    ).toIso8601String().replaceAll(RegExp(r'[-:]'), '').replaceFirst('T', '-');
    return DigitalReceiptDocument(
      'struk-skybee-${number.substring(0, number.length.clamp(0, 55))}-${stamp.substring(0, 15)}',
      ReceiptLayout.sale(
        {...snapshot, 'language': language, 'cancelled': receipt.reversed},
        const PrinterProfile(),
        copy: history,
        digital: true,
      ),
    );
  });

  Future<void> share(
    EntityId sale, {
    required bool history,
    required String language,
    required DigitalReceiptFormat format,
    required bool Function() stillOpen,
  }) async {
    final generation = database.generation;
    final revision = database.revision;
    final session = access.generation;
    final receipt = await document(sale, history: history, language: language);
    final text = receipt.text;
    final pdf = format == DigitalReceiptFormat.pdf
        ? await renderReceiptPdf(receipt.layout)
        : null;
    try {
      await _authorized(history, (_) async {});
      if (!stillOpen() ||
          database.generation != generation ||
          database.revision != revision ||
          (history && access.generation != session)) {
        throw const AppError('m59ReviewAgain');
      }
      if (kIsWeb) {
        downloadBrowserFile(
          '${receipt.filename}.${pdf == null ? 'txt' : 'pdf'}',
          pdf == null ? 'text/plain;charset=utf-8' : 'application/pdf',
          pdf ?? Uint8List.fromList(utf8.encode(text)),
        );
      } else if (pdf == null) {
        if (text.length > 55000) throw const AppError('m59FileLimit');
        await platform.call<bool>('shareReceiptText', {'text': text});
      } else {
        await platform.call<bool>('shareReceiptPdf', {
          'name': '${receipt.filename}.pdf',
          'bytes': pdf,
        });
      }
    } finally {
      if (pdf != null) pdf.fillRange(0, pdf.length, 0);
    }
  }
}
