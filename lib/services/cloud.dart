import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

/// Where the cloud copy lives. The app only needs these three calls, so another
/// service can replace Google Drive without touching the sync rules.
abstract interface class CloudStore {
  /// Every backup text found. Normally none or one.
  Future<List<String>> read();
  Future<void> write(String text);

  /// Removes everything Habitree keeps there.
  Future<void> delete();
}

abstract interface class CloudAccount {
  /// False when this build has no Google client id.
  bool get available;

  /// The account's email, or null if the person closed the sign-in sheet.
  Future<String?> signIn();
  Future<void> signOut();

  /// Ends Habitree's access to the account, on every phone that uses it.
  Future<void> revoke();

  /// The signed-in person's store. Never shows any screens.
  Future<CloudStore> store();
}

class CloudException implements Exception {
  const CloudException(this.message);
  final String message;
  @override
  String toString() => 'CloudException: $message';
}

/// Google no longer lets Habitree in. Only signing in again helps.
class CloudAccessEnded extends CloudException {
  const CloudAccessEnded() : super('Sign in again to sync');
}

/// Asks Google to end the access that [token] belongs to. The token goes in the body,
/// because addresses end up in logs.
Future<void> revokeToken(String token, [http.Client? client]) async {
  final response = await (client ?? http.Client())
      .post(Uri.https('oauth2.googleapis.com', '/revoke'), body: {'token': token})
      .timeout(const Duration(seconds: 30));
  if (response.statusCode != 200) {
    throw CloudException('Revoking answered ${response.statusCode}');
  }
}

/// One JSON file in the hidden app folder of the person's own Google Drive.
///
/// The `drive.appdata` permission lets Habitree see that folder and nothing else.
class DriveStore implements CloudStore {
  DriveStore(this._token, [http.Client? client, this._forget]) : _client = client ?? http.Client();

  final Future<String> Function() _token;

  /// Drops a token that Drive refused, so that [_token] gives a new one.
  final Future<void> Function(String token)? _forget;
  final http.Client _client;

  static const fileName = 'habitree.json';
  static const _timeout = Duration(seconds: 30);
  static const _files = '/drive/v3/files', _upload = '/upload/drive/v3/files';

  Future<http.Response> _send(
    String method,
    String path,
    Map<String, String> query, {
    String? body,
    String? type,
  }) async {
    Future<http.Response> attempt(String token) async {
      final request = http.Request(method, Uri.https('www.googleapis.com', path, query))
        ..headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        request
          ..headers['Content-Type'] = type!
          ..bodyBytes = utf8.encode(body);
      }
      return http.Response.fromStream(await _client.send(request).timeout(_timeout))
          .timeout(_timeout);
    }

    final token = await _token();
    var response = await attempt(token);
    if (response.statusCode == 401) {
      // Android can hand out a token that has run out, so try once with a new one.
      await _forget?.call(token);
      response = await attempt(await _token());
      if (response.statusCode == 401) throw const CloudAccessEnded();
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CloudException('Drive answered ${response.statusCode}');
    }
    return response;
  }

  /// Oldest first, so that every device picks the same file if there are two.
  Future<List<String>> _ids() async {
    final response = await _send('GET', _files, {
      'spaces': 'appDataFolder',
      'q': "name = '$fileName' and trashed = false",
      'orderBy': 'createdTime',
      'fields': 'files(id)',
    });
    return _idsIn(response);
  }

  static List<String> _idsIn(http.Response response) {
    final files = (jsonDecode(response.body) as Map<String, Object?>)['files']! as List<Object?>;
    return [for (final f in files) (f! as Map<String, Object?>)['id']! as String];
  }

  @override
  Future<List<String>> read() async => [
    for (final id in await _ids())
      utf8.decode((await _send('GET', '$_files/$id', {'alt': 'media'})).bodyBytes),
  ];

  @override
  Future<void> write(String text) async {
    final ids = await _ids();
    if (ids.isEmpty) {
      const edge = 'habitree-part';
      await _send(
        'POST',
        _upload,
        {'uploadType': 'multipart'},
        type: 'multipart/related; boundary=$edge',
        body:
            '--$edge\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n'
            '${jsonEncode({
              'name': fileName,
              'parents': ['appDataFolder'],
            })}\r\n'
            '--$edge\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n'
            '$text\r\n--$edge--',
      );
      return;
    }
    await _send(
      'PATCH',
      '$_upload/${ids.first}',
      {'uploadType': 'media'},
      type: 'application/json; charset=UTF-8',
      body: text,
    );
    // Two devices can both create the file on their first sync. Sync has already
    // combined them into [text], so the spare one can go.
    for (final spare in ids.skip(1)) {
      await _send('DELETE', '$_files/$spare', {});
    }
  }

  @override
  Future<void> delete() async {
    // Whatever the name: only Habitree can put files in this folder.
    final response = await _send('GET', _files, {
      'spaces': 'appDataFolder',
      'pageSize': '1000',
      'fields': 'files(id)',
    });
    for (final id in _idsIn(response)) {
      await _send('DELETE', '$_files/$id', {});
    }
  }
}

class GoogleAccount implements CloudAccount {
  static const _serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
  static const _scopes = ['https://www.googleapis.com/auth/drive.appdata'];

  Future<void>? _ready;
  Future<void> _prepare() async {
    try {
      await (_ready ??= GoogleSignIn.instance.initialize(serverClientId: _serverClientId));
    } catch (_) {
      _ready = null; // So the next try starts afresh.
      rethrow;
    }
  }

  /// Asks for tokens of the account that signed in since the app started. Without one,
  /// Android picks the account.
  GoogleSignInAuthorizationClient? _signedIn;
  GoogleSignInAuthorizationClient get _access =>
      _signedIn ?? GoogleSignIn.instance.authorizationClient;

  Future<String> _token() async {
    final access = await _access.authorizationForScopes(_scopes);
    if (access == null) throw const CloudAccessEnded();
    return access.accessToken;
  }

  Future<void> _forget(String token) => _access.clearAuthorizationToken(accessToken: token);

  @override
  bool get available => _serverClientId.isNotEmpty;

  @override
  Future<String?> signIn() async {
    await _prepare();
    try {
      final account = await GoogleSignIn.instance.authenticate(scopeHint: _scopes);
      await account.authorizationClient.authorizeScopes(_scopes);
      _signedIn = account.authorizationClient;
      return account.email;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    if (!available) return;
    _signedIn = null;
    await _prepare();
    await GoogleSignIn.instance.signOut();
  }

  /// `GoogleSignIn.disconnect` only knows accounts that signed in since the app started,
  /// and does nothing for the others. So Google is asked directly.
  @override
  Future<void> revoke() async {
    await _prepare();
    final token = await _token();
    await revokeToken(token);
    try {
      await _forget(token);
    } catch (_) {
      // Access has ended. A stale token on this phone opens nothing.
    }
  }

  @override
  Future<CloudStore> store() async {
    await _prepare();
    return DriveStore(_token, null, _forget);
  }
}
