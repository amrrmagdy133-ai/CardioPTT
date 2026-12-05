import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/vitals_models.dart';

class CsvExportService {
  static Future<String> exportSessions(List<SessionRecord> sessions) async {
    final rows = <List<dynamic>>[
      [
        'ID',
        'User',
        'Timestamp',
        'HR (bpm)',
        'SpO2 (%)',
        'PTT (ms)',
        'HRV RMSSD (ms)',
        'Systolic (mmHg)',
        'Diastolic (mmHg)',
      ],
      ...sessions.map((s) => [
            s.id ?? '',
            s.userName,
            s.timestamp.toIso8601String(),
            s.hrBpm?.toStringAsFixed(1) ?? '',
            s.spo2Percent?.toStringAsFixed(1) ?? '',
            s.pttMs?.toStringAsFixed(1) ?? '',
            s.hrvRmssdMs?.toStringAsFixed(1) ?? '',
            s.systolicMmHg?.toStringAsFixed(0) ?? '',
            s.diastolicMmHg?.toStringAsFixed(0) ?? '',
          ]),
    ];

    final csvData = const ListToCsvConverter().convert(rows);
    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'CardioPTT_Export_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(csvData);

    if (Platform.isAndroid) {
      await Share.shareXFiles([XFile(file.path)], text: 'CardioPTT Session Export');
    }
    return file.path;
  }
}
