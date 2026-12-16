import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Dismisses any focused text field and hides the platform keyboard.
///
/// Call this before opening a full-screen route (especially the camera) so a
/// search field on the previous route cannot restore focus and flash the
/// keyboard while the next screen animates in.
void dismissKeyboard() {
  FocusManager.instance.primaryFocus?.unfocus();
  unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
}
