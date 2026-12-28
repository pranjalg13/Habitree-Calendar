import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/models.dart';
import '../domain/snapshot_codec.dart';

/// Backup files kept in the app's own folder before anything is replaced or combined.
class SafetyCopies {
  SafetyCopies(this.folder, {this.keep = 6});
  final Directory folder;
  final int keep;

  /// Newest first.
  Future<List<File>> list() async {
    if (!await folder.exists()) return const [];
    final files = await folder
        .list()
        .where((f) => f is File && f.path.endsWith('.json'))
        .cast<File>()
        .toList();
    return files..sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));
  }

  /// [label] says which side the copy came from, such as `phone` or `backup`.
  Future<File> save(Snapshot data, DateTime now, String label) async {
    await folder.create(recursive: true);
    final stamp = now.toIso8601String().replaceAll(RegExp('[:.]'), '-');
    final file = File(p.join(folder.path, '$stamp-$label.json'));
    await file.writeAsString(encodeSnapshot(data), flush: true);
    for (final old in (await list()).skip(keep)) {
      await old.delete();
    }
    return file;
  }
}
