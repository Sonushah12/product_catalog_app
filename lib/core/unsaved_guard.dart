import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Asks before unsaved changes are lost by going back.
class UnsavedGuard extends StatelessWidget {
  const UnsavedGuard({super.key, required this.changed, required this.save, required this.child});
  final bool Function() changed;

  /// Saves and closes the screen, or stays and shows what needs fixing.
  final VoidCallback save;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (!changed()) return navigator.pop();
        final keep = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('save_changes'.tr),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text('dont_save'.tr)),
              TextButton(onPressed: () => Navigator.pop(context, true), child: Text('save'.tr)),
            ],
          ),
        );
        if (keep == true) save();
        if (keep == false) navigator.pop();
      },
      child: child,
    );
  }
}
