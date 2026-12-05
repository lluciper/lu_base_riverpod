import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../resources/generated/l10n.dart';

/// Full-screen loading over [child] while [loading] is true. It takes the
/// taps and the keyboard focus and hides [child] from screen readers, so
/// nothing under it can be activated a second time (e.g. a payment button);
/// screen readers announce "loading" instead.
class LoadingWrapper extends StatelessWidget {
  const LoadingWrapper({
    required this.loading,
    this.child = const SizedBox(),
    super.key,
  });

  final ValueListenable<bool> loading;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: loading,
    child: child,
    builder: (context, isLoading, child) => Stack(
      children: [
        // A focused button would still take Enter/Space (an external
        // keyboard). Flutter does not give the focus back afterwards.
        ExcludeFocus(excluding: isLoading, child: child!),
        isLoading
            ? BlockSemantics(
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  label: S.current.loading,
                  child: Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: const Color.fromARGB(72, 0, 0, 0),
                    child: const Center(
                      child: CircularProgressIndicator.adaptive(),
                    ),
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ],
    ),
  );
}
