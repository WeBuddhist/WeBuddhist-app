import 'package:flutter/foundation.dart';

/// True while the app records from the microphone. Players the microphone
/// would hear, such as a live event's stream behind the prayer request
/// sheet, go quiet meanwhile so their sound doesn't end up in the
/// recording, and come back when it ends.
final ValueNotifier<bool> microphoneInUse = ValueNotifier<bool>(false);
