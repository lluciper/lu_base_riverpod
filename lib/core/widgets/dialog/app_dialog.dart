import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../resources/generated/l10n.dart';

enum TypeDialog { alert, confirm }

enum ActionDialog { cancel, ok }

/// Shows a message dialog — Material on Android, Cupertino on iOS (by
/// `Theme.of(context).platform`) — and returns the button tapped. A tap
/// outside ([dismissible]) or back gives [ActionDialog.cancel].
/// [okLabel] / [cancelLabel]: `null` uses the default label in the current
/// language. A dialog of its own design: Flutter's `showDialog`.
/// Hiện dialog thông báo (Material trên Android, Cupertino trên iOS), trả nút
/// đã bấm; chạm ra ngoài / back → [ActionDialog.cancel]. Nhãn `null` = nhãn
/// mặc định theo ngôn ngữ hiện tại. Dialog tự thiết kế: dùng `showDialog`.
Future<ActionDialog> showAppDialog(
  BuildContext context, {
  required String message,
  String? title,
  TypeDialog type = TypeDialog.alert,
  String? okLabel,
  String? cancelLabel,
  bool dismissible = true,
}) async {
  // Untyped route: a page popping another type over it (pop(true)) must not
  // throw; anything but a button's result counts as cancel.
  final result = await showAdaptiveDialog<Object?>(
    context: context,
    barrierDismissible: dismissible,
    builder: (context) {
      final cupertino = switch (Theme.of(context).platform) {
        TargetPlatform.iOS || TargetPlatform.macOS => true,
        _ => false,
      };
      Widget button(String label, ActionDialog action) {
        void onPressed() => Navigator.pop(context, action);
        final text = Text(label, style: const TextStyle(fontSize: 17));
        return cupertino
            ? CupertinoDialogAction(onPressed: onPressed, child: text)
            : TextButton(onPressed: onPressed, child: text);
      }

      return AlertDialog.adaptive(
        title: title == null ? null : Text(title, textAlign: TextAlign.center),
        content: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(message),
        ),
        actions: [
          if (type == TypeDialog.confirm)
            button(
              cancelLabel ?? S.current.cancel_button_dialog,
              ActionDialog.cancel,
            ),
          button(okLabel ?? S.current.ok_button_dialog, ActionDialog.ok),
        ],
      );
    },
  );
  return result is ActionDialog ? result : ActionDialog.cancel;
}
