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
  int _next = 1;

  late final client = MockClient((r) async {
    log.add('${r.method} ${r.url.path}');
    expect(r.url.host, 'www.googleapis.com');
    expect(r.headers['Authorization'], 'Bearer token');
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
    drive.status = 401;
    await expectLater(store.read(), throwsA(isA<CloudException>()));
    await expectLater(store.write('x'), throwsA(isA<CloudException>()));
  });
}
