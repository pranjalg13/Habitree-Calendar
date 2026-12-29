import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/services/cloud.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Just enough of the Drive API to hold files in the app folder.
class FakeDrive {
  final files = <String, String>{};
  final log = <String>[];
  int status = 200;
  String token = 'token';
  int _next = 1;

  late final client = MockClient((r) async {
    log.add('${r.method} ${r.url.path}');
    expect(r.url.host, 'www.googleapis.com');
    if (r.headers['Authorization'] != 'Bearer $token') return http.Response('no', 401);
    if (status != 200) return http.Response('no', status);
    final id = r.url.pathSegments.last;
    switch (r.method) {
      case 'GET' when id == 'files':
        expect(r.url.queryParameters['spaces'], 'appDataFolder');
        return http.Response(
          jsonEncode({
            'files': [
              for (final k in files.keys) {'id': k},
            ],
          }),
          200,
        );
      case 'GET':
        // No charset header, the way Drive returns stored JSON.
        return http.Response.bytes(utf8.encode(files[id]!), 200);
      case 'POST':
        final body = utf8.decode(r.bodyBytes);
        final edge = r.headers['Content-Type']!.split('boundary=').last;
        final parts = body.split('--$edge');
        expect(parts.length, 4);
        final meta = jsonDecode(parts[1].split('\r\n\r\n')[1]) as Map<String, Object?>;
        expect(meta['parents'], ['appDataFolder']);
        files['f${_next++}'] = parts[2].split('\r\n\r\n').skip(1).join().trimRight();
        return http.Response('{}', 200);
      case 'PATCH':
        files[id] = utf8.decode(r.bodyBytes);
        return http.Response('{}', 200);
      case 'DELETE':
        files.remove(id);
        return http.Response('', 204);
    }
    return http.Response('?', 400);
  });
}

void main() {
  late FakeDrive drive;
  late DriveStore store;
  setUp(() {
    drive = FakeDrive();
    store = DriveStore(() async => 'token', drive.client);
  });

  test('creates once, then updates the same file, Hindi intact', () async {
    expect(await store.read(), isEmpty);
    await store.write('{"n":"सैर"}');
    expect(await store.read(), ['{"n":"सैर"}']);
    await store.write('{"n":2}');
    expect(drive.files, {'f1': '{"n":2}'});
  });

  test('reads every copy and leaves one after writing', () async {
    drive.files.addAll({'x': '1', 'y': '2'});
    expect(await store.read(), ['1', '2']);
    await store.write('3');
    expect(drive.files, {'x': '3'});
  });

  test('a refused request is an error, not an empty cloud', () async {
    drive.status = 403;
    final refused = throwsA(allOf(isA<CloudException>(), isNot(isA<CloudAccessEnded>())));
    await expectLater(store.read(), refused);
    await expectLater(store.write('x'), refused);
    await expectLater(store.delete(), refused);
  });

  test('deletes every file', () async {
    drive.files.addAll({'x': '1', 'y': '2'});
    await store.delete();
    expect(drive.files, isEmpty);
    await store.delete(); // Nothing left is fine too.
  });

  group('a token that Drive refuses', () {
    late List<String> forgotten;
    late String next;
    setUp(() {
      forgotten = [];
      next = 'old';
      store = DriveStore(() async => next, drive.client, (token) async {
        forgotten.add(token);
        next = 'token';
      });
      drive.files['x'] = '1';
    });

    test('is replaced once, and the work goes on', () async {
      expect(await store.read(), ['1']);
      expect(forgotten, ['old']);
      next = 'old';
      await store.write('2');
      expect(drive.files, {'x': '2'});
    });

    test('means that access has ended if the new one is refused as well', () async {
      drive.token = 'none';
      await expectLater(store.read(), throwsA(isA<CloudAccessEnded>()));
      expect(forgotten, ['old']);
      expect(drive.log.length, 2);
    });
  });

  test('revoking sends the token in the body only', () async {
    late http.Request sent;
    var status = 200;
    final client = MockClient((r) async {
      sent = r;
      return http.Response('', status);
    });
    await revokeToken('s3cret/+', client);
    expect((sent.method, '${sent.url}'), ('POST', 'https://oauth2.googleapis.com/revoke'));
    expect(sent.bodyFields, {'token': 's3cret/+'});
    status = 400;
    await expectLater(
      revokeToken('s3cret/+', client),
      throwsA(isA<CloudException>().having((e) => '$e', 'text', isNot(contains('s3cret')))),
    );
  });
}
