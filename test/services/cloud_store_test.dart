import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:habitree/services/cloud.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Just enough of the Firestore API to hold one document per person.
class FakeFirestore {
  Map<String, Object?>? document;
  int status = 200;
  Set<String> tokens = {'token'};
  int _time = 0;

  late final client = MockClient((r) async {
    const documents = '/v1/projects/p/databases/(default)/documents';
    expect(r.url.origin, 'https://firestore.googleapis.com');
    expect(
      Uri.decodeFull(r.url.path),
      r.method == 'POST' ? '$documents:commit' : '$documents/users/me',
    );
    final token = r.headers['Authorization']!.substring('Bearer '.length);
    if (!tokens.contains(token)) return http.Response('no', 401);
    if (status != 200) return http.Response('no', status);
    switch (r.method) {
      case 'GET':
        return document == null
            ? http.Response('{"error":{"status":"NOT_FOUND"}}', 404)
            : http.Response(jsonEncode(document), 200);
      case 'POST':
        final write =
            ((jsonDecode(r.body) as Map<String, Object?>)['writes']! as List<Object?>).single!
                as Map<String, Object?>;
        final must = write['currentDocument'] as Map<String, Object?>?;
        if (must?['exists'] == false && document != null) {
          return http.Response('{"error":{"status":"ALREADY_EXISTS"}}', 409);
        }
        final version = must?['updateTime'];
        if (version != null && version != document?['updateTime']) {
          return http.Response('{"error":{"status":"FAILED_PRECONDITION"}}', 400);
        }
        final time = '2026-12-29T00:00:00.00000${_time++}Z';
        document = {...write['update']! as Map<String, Object?>, 'updateTime': time};
        return http.Response(
          jsonEncode({
            'writeResults': [
              {'updateTime': time},
            ],
          }),
          200,
        );
      case 'DELETE':
        document = null;
        return http.Response('{}', 200);
    }
    return http.Response('?', 400);
  });
}

void main() {
  late FakeFirestore server;
  late List<bool> asked;
  FirestoreStore phone() => FirestoreStore(
    project: 'p',
    uid: 'me',
    client: server.client,
    token: ({fresh = false}) async {
      asked.add(fresh);
      return fresh ? 'new' : 'token';
    },
  );
  setUp(() {
    server = FakeFirestore()..tokens = {'token', 'new'};
    asked = [];
  });

  test('nothing at first, then what was written, Hindi intact', () async {
    final store = phone();
    expect(await store.read(), isNull);
    await store.write('{"n":"सैर"}');
    expect(await phone().read(), '{"n":"सैर"}');
    await store.write('{"n":2}');
    expect(await store.read(), '{"n":2}');
  });

  test('two phones cannot overwrite each other unseen', () async {
    final one = phone(), two = phone();
    await one.read();
    await two.read();
    await one.write('1');
    await expectLater(two.write('2'), throwsA(isA<CloudChanged>()));
    expect(await two.read(), '1');
    await one.write('1b');
    await expectLater(two.write('2'), throwsA(isA<CloudChanged>()));
    await two.read();
    await two.write('2');
    expect(await one.read(), '2');
  });

  test('a store that has read nothing replaces what is there', () async {
    await phone().write('1');
    await phone().write('2');
    expect(await phone().read(), '2');
  });

  test('a new document is only made with a fresh proof', () async {
    final store = phone();
    await store.read();
    await store.write('1');
    await store.write('2');
    expect(asked, [false, true, false]);
  });

  test('a proof that ran out is renewed once', () async {
    server.tokens = {'new'};
    expect(await phone().read(), isNull);
    server.tokens = {};
    asked.clear();
    await expectLater(phone().read(), throwsA(isA<CloudAccessEnded>()));
    expect(asked, [false, true]);
  });

  test('a refused request is an error, not an empty cloud', () async {
    for (final status in [403, 429, 500]) {
      server.status = status;
      await expectLater(
        phone().read(),
        throwsA(allOf(isA<CloudException>(), isNot(isA<CloudAccessEnded>()))),
      );
      await expectLater(phone().write('1'), throwsA(isA<CloudException>()));
      await expectLater(phone().delete(), throwsA(isA<CloudException>()));
    }
  });

  test('a project without a database is an error too', () async {
    final store = FirestoreStore(
      project: 'p',
      uid: 'me',
      token: ({fresh = false}) async => 'token',
      client: MockClient(
        (_) async => http.Response('The database (default) does not exist for project p', 404),
      ),
    );
    await expectLater(store.read(), throwsA(isA<CloudException>()));
    await expectLater(store.delete(), throwsA(isA<CloudException>()));
  });

  test('deleting works, also when there is nothing', () async {
    await phone().write('1');
    await phone().delete();
    expect(server.document, isNull);
    await phone().delete();
  });

  // Runs the real rules and the real service:
  //   npx firebase-tools emulators:exec --only firestore --project demo-habitree \\
  //     "flutter test test/services/cloud_store_test.dart"
  group('with the Firestore emulator', () {
    final host = Platform.environment['FIRESTORE_EMULATOR_HOST'];
    String proof(String uid) {
      String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return '${part({'alg': 'none', 'typ': 'JWT'})}.${part({'sub': uid, 'user_id': uid, 'aud': 'demo-habitree', 'iss': 'https://securetoken.google.com/demo-habitree', 'iat': now, 'exp': now + 3600})}.';
    }

    FirestoreStore as(String who, {String? opens}) => FirestoreStore(
      project: 'demo-habitree',
      uid: opens ?? who,
      token: ({fresh = false}) async => proof(who),
      host: Uri.parse('http://$host'),
      client: http.Client(),
    );
    final refused = throwsA(
      isA<CloudException>().having((e) => e.message, 'message', contains('403')),
    );

    test('a person can write, read, race and delete', () async {
      final one = as('asha'), two = as('asha');
      await one.delete();
      expect(await one.read(), isNull);
      expect(await two.read(), isNull);
      final long = List.generate(20000, (i) => '{"सैर":$i}').join();
      await one.write(long);
      await expectLater(two.write('2'), throwsA(isA<CloudChanged>()));
      expect(await two.read(), long);
      await two.write('2');
      await expectLater(one.write('3'), throwsA(isA<CloudChanged>()));
      await two.delete();
      await expectLater(one.write('3'), throwsA(isA<CloudChanged>()));
      expect(await one.read(), isNull);
    });

    test('nobody else can', () async {
      await as('asha').write('private');
      for (final who in ['ravi', '']) {
        final other = as(who, opens: 'asha');
        await expectLater(other.read(), refused);
        await expectLater(other.write('x'), refused);
        await expectLater(other.delete(), refused);
      }
      final base = 'http://$host/v1/projects/demo-habitree/databases/(default)/documents';
      expect((await http.get(Uri.parse('$base/users/asha'))).statusCode, 403);
      Future<http.Response> ravi(String path, {Object? put}) {
        final headers = {'Authorization': 'Bearer ${proof('ravi')}'};
        final url = Uri.parse('$base/$path');
        return put == null
            ? http.get(url, headers: headers)
            : http.patch(url, headers: headers, body: jsonEncode({'fields': put}));
      }

      const words = {'stringValue': 'x'};
      expect((await ravi('users')).statusCode, 403, reason: 'listing everyone');
      expect((await ravi('other/ravi', put: {'backup': words})).statusCode, 403);
      expect((await ravi('users/ravi', put: {'backup': words})).statusCode, 403);
      expect((await ravi('users/ravi', put: {'more': words})).statusCode, 403);
      expect(await as('asha').read(), 'private');
    });
  }, skip: Platform.environment['FIRESTORE_EMULATOR_HOST'] == null ? 'needs the emulator' : false);
}
