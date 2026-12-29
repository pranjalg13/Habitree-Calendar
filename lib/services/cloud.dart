import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

/// Where the cloud copy lives. The app only needs these three calls, so another
/// service can replace Firebase without touching the sync rules.
abstract interface class CloudStore {
  /// The backup's text, or null if there is none.
  Future<String?> read();

  /// Throws [CloudChanged] if another phone wrote after this store's last [read].
  Future<void> write(String text);

  /// Removes everything Habitree keeps there.
  Future<void> delete();
}

abstract interface class CloudAccount {
  /// False when this build is not connected to a Firebase project.
  Future<bool> get available;

  /// The account's email, or null if the person closed the sign-in sheet.
  Future<String?> signIn();
  Future<void> signOut();

  /// Asks for the signed-in account once more, before something that cannot be undone.
  /// False if the person closed the sheet.
  Future<bool> confirm();

  /// Deletes the person's sign-in with Habitree, which holds their name and email.
  Future<void> deleteUser();

  /// The store of the person who signed in as [email]. Never shows any screens.
  ///
  /// Throws [CloudAccessEnded] if someone else is signed in. That happens if the app is
  /// closed between signing in and the question whether habits may go to that account.
  Future<CloudStore> store(String email);
}

class CloudException implements Exception {
  const CloudException(this.message);
  final String message;
  @override
  String toString() => 'CloudException: $message';
}

/// The sign-in no longer works. Only signing in again helps.
class CloudAccessEnded extends CloudException {
  const CloudAccessEnded() : super('Sign in again to sync');
}

/// Another phone wrote first. Reading and merging again helps.
class CloudChanged extends CloudException {
  const CloudChanged() : super('Another phone synced at the same time');
}

/// One document per person in Firestore, at `users/<uid>`.
///
/// It holds the whole backup, compressed, so a sync costs one read and at most one write.
/// Firestore allows 1 MiB per document. `firestore.rules` lets each person reach only
/// their own.
class FirestoreStore implements CloudStore {
  FirestoreStore({
    required String project,
    required String uid,
    required this._token,
    http.Client? client,
    Uri? host,
  }) : _client = client ?? http.Client(),
       _name = 'projects/$project/databases/(default)/documents/users/$uid',
       _host = host ?? Uri.https('firestore.googleapis.com');

  /// Firebase's proof of who is asking. With fresh, one that was checked just now.
  final Future<String> Function({bool fresh}) _token;
  final http.Client _client;
  final Uri _host;

  /// The document's full name.
  final String _name;
  static const _timeout = Duration(seconds: 30);

  bool _wasRead = false;

  /// When the document that was read last changed. Null if there was none.
  String? _version;

  Future<http.Response> _send(
    String method,
    String path, {
    String? body,
    bool fresh = false,
  }) async {
    Future<http.Response> attempt({required bool fresh}) async {
      final request = http.Request(method, _host.replace(path: '/v1/$path'))
        ..headers['Authorization'] = 'Bearer ${await _token(fresh: fresh)}';
      if (body != null) {
        request
          ..headers['Content-Type'] = 'application/json'
          ..body = body;
      }
      return http.Response.fromStream(await _client.send(request).timeout(_timeout))
          .timeout(_timeout);
    }

    var response = await attempt(fresh: fresh);
    if (response.statusCode == 401) {
      response = await attempt(fresh: true);
      if (response.statusCode == 401) throw const CloudAccessEnded();
    }
    return response;
  }

  static Never _fail(http.Response r) =>
      throw CloudException('Firestore answered ${r.statusCode}: ${r.body}');

  static bool _missing(http.Response r) =>
      r.statusCode == 404 && !r.body.contains('database (default) does not exist');

  void _remember(Map<String, Object?> answer) {
    _wasRead = true;
    _version = answer['updateTime']! as String;
  }

  @override
  Future<String?> read() async {
    final response = await _send('GET', _name);
    if (_missing(response)) {
      _wasRead = true;
      _version = null;
      return null;
    }
    if (response.statusCode != 200) _fail(response);
    final document = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;
    final fields = document['fields']! as Map<String, Object?>;
    final bytes = (fields['backup']! as Map<String, Object?>)['bytesValue']! as String;
    final text = utf8.decode(gzip.decode(base64Decode(bytes)));
    _remember(document);
    return text;
  }

  @override
  Future<void> write(String text) async {
    final isNew = _wasRead && _version == null;
    final response = await _send(
      'POST',
      '${_name.split('/users/').first}:commit',
      body: jsonEncode({
        'writes': [
          {
            'update': {
              'name': _name,
              'fields': {
                'backup': {'bytesValue': base64Encode(gzip.encode(utf8.encode(text)))},
              },
            },
            if (_wasRead) 'currentDocument': isNew ? {'exists': false} : {'updateTime': _version},
          },
        ],
      }),
      // After the account was deleted on another phone, the old proof still works for up
      // to an hour. Without this, this phone would bring the deleted backup back.
      fresh: isNew,
    );
    if (response.statusCode == 409 ||
        response.statusCode == 404 && _version != null ||
        response.statusCode == 400 && response.body.contains('FAILED_PRECONDITION')) {
      throw const CloudChanged();
    }
    if (response.statusCode != 200) _fail(response);
    final results = (jsonDecode(response.body) as Map<String, Object?>)['writeResults']!;
    _remember((results as List<Object?>).single! as Map<String, Object?>);
  }

  @override
  Future<void> delete() async {
    final response = await _send('DELETE', _name);
    if (response.statusCode != 200 && !_missing(response)) _fail(response);
    _wasRead = false;
    _version = null;
  }
}

/// Signs in to Firebase with a Google account. Google is asked for nothing but who the
/// person is.
///
/// The project comes from `android/app/google-services.json`. See the README.
class GoogleAccount implements CloudAccount {
  Future<void>? _ready;
  Future<void> _prepare() async {
    try {
      await (_ready ??= () async {
        await Firebase.initializeApp();
        await GoogleSignIn.instance.initialize();
      }());
    } catch (_) {
      _ready = null; // So the next try starts afresh.
      rethrow;
    }
  }

  @override
  Future<bool> get available async {
    try {
      await _prepare();
      return true;
    } catch (e) {
      debugPrint('Firebase is not set up: $e');
      return false;
    }
  }

  /// Null if the person closed the sheet.
  Future<({String email, AuthCredential credential})?> _ask() async {
    await _prepare();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return (
        email: account.email,
        credential: GoogleAuthProvider.credential(idToken: account.authentication.idToken),
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  static User get _user => FirebaseAuth.instance.currentUser ?? (throw const CloudAccessEnded());

  @override
  Future<String?> signIn() async {
    final answer = await _ask();
    if (answer == null) return null;
    final result = await FirebaseAuth.instance.signInWithCredential(answer.credential);
    // Firebase's own spelling, because [store] compares with it.
    return result.user?.email ?? answer.email;
  }

  @override
  Future<void> signOut() async {
    if (!await available) return;
    await FirebaseAuth.instance.signOut();
    await GoogleSignIn.instance.signOut();
  }

  @override
  Future<bool> confirm() async {
    await _prepare();
    final user = _user;
    final answer = await _ask();
    if (answer == null) return false;
    // Fails if another account was picked.
    await user.reauthenticateWithCredential(answer.credential);
    return true;
  }

  @override
  Future<void> deleteUser() async {
    await _prepare();
    await _user.delete();
  }

  @override
  Future<CloudStore> store(String email) async {
    await _prepare();
    final user = _user;
    if (user.email != email) throw const CloudAccessEnded();
    return FirestoreStore(
      project: Firebase.app().options.projectId,
      uid: user.uid,
      token: ({fresh = false}) async {
        try {
          return await user.getIdToken(fresh) ?? (throw const CloudAccessEnded());
        } on FirebaseAuthException catch (e) {
          if (_ended.contains(e.code)) throw const CloudAccessEnded();
          rethrow;
        }
      },
    );
  }

  static const _ended = {
    'user-disabled',
    'user-not-found',
    'user-token-expired',
    'invalid-user-token',
    'no-current-user',
  };
}
