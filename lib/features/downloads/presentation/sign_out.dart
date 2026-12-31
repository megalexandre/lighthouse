import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/input_kind.dart';
import '../../../l10n/file_size.dart';
import '../../../l10n/l10n.dart';
import '../../../widgets/focus_ring.dart';
import '../../auth/application/auth_controller.dart';
import '../application/downloads_controller.dart';

/// Keys of the question [signOut] asks.
abstract final class SignOutDialog {
  static const cancel = Key('signOut.cancel');
  static const keep = Key('signOut.keep');
  static const remove = Key('signOut.remove');
}

/// Signs out. With downloads on the device, asks first whether they stay:
/// nobody else sees them, and they may take many gigabytes.
Future<void> signOut(BuildContext context, WidgetRef ref) async {
  // Read before the wait: the menu this comes from may be gone after it.
  final auth = ref.read(authControllerProvider.notifier);
  final downloads = ref.read(downloadsProvider.notifier);
  final all = ref.read(downloadsProvider).value ?? const {};
  if (all.isEmpty) return auth.logout();
  final bytes = all.values.fold(0, (sum, d) => sum + d.received);
  final l10n = context.l10n;
  final remove = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.signOut),
      content: Text(l10n.signOutDownloads(fileSize(bytes, l10n))),
      actions: [
        TextButton(
          key: SignOutDialog.cancel,
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ).withFocusRing(context),
        TextButton(
          key: SignOutDialog.remove,
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.signOutRemove),
        ).withFocusRing(context),
        TextButton(
          key: SignOutDialog.keep,
          autofocus: focusOnOpen(context),
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.signOutKeep),
        ).withFocusRing(context),
      ],
    ),
  );
  if (remove == null) return;
  if (remove) await downloads.removeAll();
  await auth.logout();
}
