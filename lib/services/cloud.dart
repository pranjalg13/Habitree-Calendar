import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

/// Where the cloud copy lives. The app only needs these two calls, so another
/// service can replace Google Drive without touching the sync rules.
abstract interface class CloudStore {
  /// Every backup text found. Normally none or one.
  Future<List<String>> read();
  Future<void> write(String text);
}

abstract interface class CloudAccount {
  /// False when this build has no Google client id.
  bool get available;

  /// The account's email, or null if the person closed the sign-in sheet.
  Future<String?> signIn();
  Future<void> signOut();

  /// The signed-in person's store. Never shows any screens.
  Future<CloudStore> store();
}

class CloudException implements Exception {
  const CloudException(this.message);
  final String message;
  @override
  String toString() => 'CloudException: $message';
}

/// One JSON file in the hidden app folder of the person's own Google Drive.
///
/// The `drive.appdata` permission lets Habitree see that folder and nothing else.
class DriveStore implements CloudStore {
  DriveStore(this._token, [http.Client? client]) : _client = client ?? http.Client();

  final Future<String> Function() _token;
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
    final request = http.Request(method, Uri.https('www.googleapis.com', path, query))
      ..headers['Authorization'] = 'Bearer ${await _token()}';
    if (body != null) {
      request
        ..headers['Content-Type'] = type!
        ..bodyBytes = utf8.encode(body);
    }
    final response = await http.Response.fromStream(await _client.send(request).timeout(_timeout))
        .timeout(_timeout);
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

  @override
  bool get available => _serverClientId.isNotEmpty;

  @override
  Future<String?> signIn() async {
    await _prepare();
    try {
      final account = await GoogleSignIn.instance.authenticate(scopeHint: _scopes);
      await account.authorizationClient.authorizeScopes(_scopes);
      return account.email;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    if (!available) return;
    await _prepare();
    await GoogleSignIn.instance.signOut();
  }

  @override
  Future<CloudStore> store() async {
    await _prepare();
    return DriveStore(() async {
      final access = await GoogleSignIn.instance.authorizationClient.authorizationForScopes(
        _scopes,
      );
      if (access == null) throw const CloudException('Sign in again to sync');
      return access.accessToken;
    });
  }
}
