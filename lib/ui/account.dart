import 'package:material_ui/material_ui.dart';

import '../app/controller.dart';
import 'format.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets/common.dart';

/// Signs in and explains any problem. A clash between two trees is left in
/// [AppController.cloudConflict] for the home screen to show.
Future<bool> signInWithGoogle(BuildContext context) async {
  final result = await context.app.signIn(
    askToCopy: (from, to) async =>
        context.mounted &&
        await showDialog<bool>(
              context: context,
              builder: (_) => _CopyHabitsDialog(from: from, to: to),
            ) ==
            true,
  );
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

/// Asks before habits from one person's account go to another's. Closing it means no.
class _CopyHabitsDialog extends StatelessWidget {
  const _CopyHabitsDialog({required this.from, required this.to});
  final String from;
  final String to;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AlertDialog(
      backgroundColor: context.hb.surface,
      scrollable: true,
      title: Text(l.copyHabitsTitle, style: display(22)),
      content: Text(l.copyHabitsBody(from, to), style: text(16)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
        TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l.copyHabits)),
      ],
    );
  }
}
