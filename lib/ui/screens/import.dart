import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../app/controller.dart';
import '../../domain/day.dart';
import '../../domain/models.dart';
import '../../domain/snapshot_codec.dart';
import '../../services/safety_copies.dart';
import '../account.dart';
import '../format.dart';
import '../scope.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import 'merge.dart';

/// Brings back a tree from a file, from Google, or from a copy kept on this phone.
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  Future<List<(File, Snapshot, DateTime)>>? _copies;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _copies ??= _readCopies(context.app.copies);
  }

  Future<void> _bringIn(Future<String?> Function() read) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l = context.l;
    final app = context.app;
    try {
      final content = await read();
      if (content == null || !mounted) return;
      final incoming = decodeSnapshot(content);
      if (app.needsChoice(incoming)) {
        final choice = await Navigator.of(context).push(
          MaterialPageRoute<KeepChoice>(
            builder: (_) => MergeScreen(incoming: incoming, source: MergeSource.file),
          ),
        );
        if (choice == null || !mounted) return;
        if (!await saved(context, app.importBackup(incoming, choice))) return;
      } else {
        if (!await saved(context, app.importBackup(incoming, KeepChoice.backup))) return;
      }
      if (mounted) await _done(l.imported);
    } on SnapshotFormatException catch (e) {
      if (mounted) showNote(context, e.newerVersion ? l.importNewer : l.importBadFile);
    } catch (e) {
      debugPrint('Import failed: $e');
      if (mounted) showNote(context, l.importBadFile);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _fromGoogle() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await signInWithGoogle(context);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    final app = context.app;
    if (app.syncState == SyncState.ended) {
      showNote(context, context.l.accessEnded);
    } else if (app.syncState == SyncState.failed) {
      showNote(context, context.l.syncFailed);
    } else if (app.data.isEmpty) {
      showNote(context, context.l.noBackupFound);
    } else {
      await _done(context.l.imported);
    }
  }

  Future<void> _done(String note) async {
    final app = context.app;
    if (!app.settings.onboarded && !app.data.isEmpty) {
      if (!await saved(context, app.updateSettings((s) => s.copyWith(onboarded: true)))) return;
    }
    if (!mounted) return;
    showNote(context, note);
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hb;
    final l = context.l;
    final app = context.app;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageHeader(app.settings.onboarded ? l.importData : l.restoreBackup),
            Expanded(
              child: FillScroll(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
                children: [
                  HbButton(
                    l.chooseFile,
                    busy: _busy,
                    onPressed: () => _bringIn(HabitreeScope.of(context).files.pick),
                  ),
                  if (app.settings.account == null || app.syncState == SyncState.ended) ...[
                    const SizedBox(height: 10),
                    HbButton(
                      app.settings.account == null ? l.continueWithGoogle : l.signInAgain,
                      kind: ButtonKind.line,
                      onPressed: _busy ? null : _fromGoogle,
                    ),
                  ],
                  const SizedBox(height: 26),
                  SectionTitle(l.savedCopies),
                  FutureBuilder(
                    future: _copies,
                    builder: (context, found) {
                      final files = found.data;
                      if (files == null) return const SizedBox();
                      if (files.isEmpty) {
                        return Text(l.savedCopiesNone, style: text(16, color: c.inkMuted));
                      }
                      return Column(children: [for (final copy in files) _copyRow(context, copy)]);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _copyRow(BuildContext context, (File, Snapshot, DateTime) copy) {
    final l = context.l;
    final (file, data, at) = copy;
    final fromPhone = file.path.endsWith('-phone.json');
    final minutes = at.hour * 60 + at.minute;
    return InkWell(
      onTap: () => _bringIn(file.readAsString),
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.hb.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${context.fullDay(Day.of(at))}, ${context.clock(minutes)}',
                    style: text(17, weight: 500, height: 1.32),
                  ),
                  Text(
                    '${fromPhone ? l.thisPhone : l.backupFile}: ${treeSummary(context, data)}',
                    style: text(15, height: 1.32, color: context.hb.inkMuted),
                  ),
                ],
              ),
            ),
            HbIcon('forward', size: 20, color: context.hb.inkMuted),
          ],
        ),
      ),
    );
  }

  static Future<List<(File, Snapshot, DateTime)>> _readCopies(SafetyCopies copies) async {
    final out = <(File, Snapshot, DateTime)>[];
    for (final file in await copies.list()) {
      try {
        out.add((file, decodeSnapshot(await file.readAsString()), await file.lastModified()));
      } catch (e) {
        debugPrint('Unreadable copy: $e');
      }
    }
    return out;
  }
}
