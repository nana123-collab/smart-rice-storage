
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> exportCsv(String csv, String fileName) async {
  final dir = await getTemporaryDirectory();

  final file = File('${dir.path}/$fileName');

  await file.writeAsString(csv);

  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile(
          file.path,
          mimeType: 'text/csv',
        ),
      ],
      subject: 'Riwayat Smart Rice Storage',
    ),
  );
}
