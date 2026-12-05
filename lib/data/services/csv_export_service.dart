import 'package:csv/csv.dart';
import 'package:intl/intl.dart';

import '../models/models.dart';

/// Pure CSV builder (no I/O) so it is trivially unit-testable.
class CsvExportService {
  const CsvExportService();

  static const headers = [
    'Device Owner',
    'User Details',
    'Bug/Issue',
    'User Device',
    'Description and Media Links',
  ];

  static final _date = DateFormat('yyyy-MM-dd HH:mm');

  String build(List<FeedbackEntry> entries) {
    final rows = <List<String>>[
      headers,
      for (final e in entries)
        [
          e.ownerEmail,
          'Name: ${e.user.name}\nEmail: ${e.user.email}\nContact: ${e.user.contact}',
          '${e.issueTitle}\nSeverity: ${e.severity.name.toUpperCase()}',
          e.issueDevice == null
              ? e.deviceInfo
              : '${e.issueDevice}\n(collected on ${e.deviceInfo})',
          [
            e.description,
            if (e.media.isNotEmpty) '',
            if (e.media.isNotEmpty) 'Media:',
            for (final m in e.media) '- ${m.publicUri ?? m.localPath}',
            '',
            'Submitted: ${_date.format(e.createdAt)}',
          ].join('\n'),
        ].map(sanitize).toList(),
    ];
    // UTF-8 BOM so Excel opens non-ASCII names correctly.
    return '﻿${Csv(lineDelimiter: '\r\n').encode(rows)}';
  }

  /// Neutralises CSV/formula injection (OWASP): a cell that starts with
  /// = + - @ TAB or CR would be executed as a formula by Excel/Sheets.
  static String sanitize(String value) {
    if (value.isEmpty) return value;
    const dangerous = ['=', '+', '-', '@', '\t', '\r'];
    return dangerous.contains(value[0]) ? "'$value" : value;
  }
}
