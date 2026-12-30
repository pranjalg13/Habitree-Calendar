import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a backup to another app, or takes one in.
abstract interface class Files {
  Future<void> share(String name, String text);

  /// Lets the person pick a place on the phone and saves there. False if they pick none.
  Future<bool> save(String name, String text);

  /// The chosen file's text, or null if nothing was chosen.
  Future<String?> pick();
}

class PhoneFiles implements Files {
  @override
  Future<void> share(String name, String text) async {
    final file = File(p.join((await getTemporaryDirectory()).path, name));
    await file.writeAsString(text, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'application/json')]),
    );
  }

  static const _channel = MethodChannel('habitree/files');

  /// Android's own "save as" screen, which needs no permission. The text goes through a
  /// file, so that it is not lost if Android closes the app behind that screen.
  @override
  Future<bool> save(String name, String text) async {
    final file = File(p.join((await getTemporaryDirectory()).path, 'export.json'));
    await file.writeAsString(text, flush: true);
    return await _channel.invokeMethod<bool>('save', name) ?? false;
  }

  /// Any file can be chosen, because file apps often lose the type of a JSON file.
  @override
  Future<String?> pick() async {
    final file = await openFile();
    if (file == null) return null;
    if (await file.length() > 64 * 1024 * 1024) throw const FormatException('Too large');
    return utf8.decode(await file.readAsBytes());
  }
}
