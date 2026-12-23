import 'package:flutter/widgets.dart';

/// Validates the form and scrolls to the first field that needs fixing.
bool checkForm(GlobalKey<FormState> key) {
  final wrong = key.currentState!.validateGranularly();
  if (wrong.isEmpty) return true;
  Scrollable.ensureVisible(wrong.first.context, alignment: .2, duration: const Duration(milliseconds: 200));
  return false;
}
