import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Validates the form and scrolls to the first field that needs fixing.
bool checkForm(GlobalKey<FormState> key) {
  final wrong = key.currentState!.validateGranularly();
  if (wrong.isEmpty) return true;
  Scrollable.ensureVisible(wrong.first.context, alignment: .2, duration: const Duration(milliseconds: 200));
  return false;
}

/// Runs [save]. If it fails, as on a full phone, says so and returns false.
Future<bool> trySave(BuildContext context, Future<void> Function() save) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await save();
    return true;
  } catch (e) {
    debugPrint('Saving failed: $e');
    messenger.showSnackBar(SnackBar(content: Text('save_failed'.tr)));
    return false;
  }
}
