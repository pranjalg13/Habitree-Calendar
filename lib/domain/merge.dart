import 'dart:convert';

import 'models.dart';
import 'snapshot_codec.dart';

/// Joins two sets of records without dropping either side's work.
///
/// Records are matched by identity, and the newest edit of each one wins. A tie is
/// settled by comparing content, so every device reaches the same answer. The result
/// does not depend on the order or the number of merges.
Snapshot mergeSnapshots(Snapshot a, Snapshot b, {required String treeId}) => Snapshot(
  treeId: treeId,
  habits: _join(a.habits, b.habits, (h) => h.id, (h) => h.updatedAt, habitToJson),
  schedules: _join(
    a.schedules,
    b.schedules,
    (s) => '${s.from}/${s.habitId}',
    (s) => s.updatedAt,
    scheduleToJson,
  ),
  completions: _join(
    a.completions,
    b.completions,
    (c) => '${c.day}/${c.habitId}',
    (c) => c.updatedAt,
    completionToJson,
  ),
);

List<T> _join<T>(
  List<T> a,
  List<T> b,
  String Function(T) key,
  int Function(T) time,
  Map<String, Object?> Function(T) toJson,
) {
  final out = <String, T>{};
  for (final item in a.followedBy(b)) {
    final k = key(item);
    final old = out[k];
    if (old == null || _wins(item, old, time, toJson)) out[k] = item;
  }
  final keys = out.keys.toList()..sort();
  return [for (final k in keys) out[k] as T];
}

bool _wins<T>(T item, T old, int Function(T) time, Map<String, Object?> Function(T) toJson) {
  final order = time(item).compareTo(time(old));
  if (order != 0) return order > 0;
  return jsonEncode(toJson(item)).compareTo(jsonEncode(toJson(old))) > 0;
}
