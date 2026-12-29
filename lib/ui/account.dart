import 'package:material_ui/material_ui.dart';

import '../app/controller.dart';
import 'format.dart';
import 'scope.dart';
import 'widgets/common.dart';

/// Signs in and explains any problem. A clash between two trees is left in
/// [AppController.cloudConflict] for the home screen to show.
Future<bool> signInWithGoogle(BuildContext context) async {
  final result = await context.app.signIn();
  if (!context.mounted) return result == SignInResult.done;
  switch (result) {
    case SignInResult.failed:
      showNote(context, context.l.signInFailed);
    case SignInResult.notSetUp:
      showNote(context, context.l.signInNotSetUp);
    case SignInResult.done || SignInResult.cancelled:
      break;
  }
  return result == SignInResult.done;
}
