import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';
import 'package:kazumi/services/platform/display_mode_service.dart';
import 'package:kazumi/utils/device.dart';

DateTime _lastWindowDrag = DateTime.fromMillisecondsSinceEpoch(0);

/// Starts moving the window from a drag gesture.
///
/// On Windows this hands the press to the system as a title-bar press
/// (WM_NCLBUTTONDOWN + HTCAPTION), so Windows itself does what it does for a
/// native title bar: a maximized window is restored under the cursor and
/// follows it, and Snap works. [WindowManager.startDragging] sends SC_MOVE
/// instead, which Windows ignores for a maximized window; restoring it
/// ourselves first does not work either, because window_manager only posts
/// SC_RESTORE and returns before the window has changed.
///
/// A full-screen window leaves full screen first. If the button is let go
/// before the move starts (a click with a small jiggle can already count as a
/// mouse drag), no move is started: a move without a held button leaves the
/// window following the mouse until the next click.
Future<void> startWindowDrag(DragStartDetails details) async {
  if (!isDesktop()) return;
  final now = DateTime.now();
  if (now.difference(_lastWindowDrag) < const Duration(milliseconds: 300)) {
    return;
  }
  _lastWindowDrag = now;

  var released = false;
  void watch(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      released = true;
    }
  }

  // Registered before the first await, so no release can slip past.
  GestureBinding.instance.pointerRouter.addGlobalRoute(watch);
  try {
    if (await windowManager.isFullScreen() && !released) {
      await _leaveFullScreenUnderCursor(details);
    } else if (!Platform.isWindows &&
        !released &&
        await windowManager.isMaximized()) {
      await _restoreUnderCursor(details);
    }
  } finally {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(watch);
  }
  if (released) return;
  if (Platform.isWindows) {
    // null: the runner has no such method; fall back. false: the button was
    // already up, so no move must start.
    final started = await _startNativeCaptionDrag();
    if (started != null) return;
  }
  await windowManager.startDragging();
}

Future<void> _leaveFullScreenUnderCursor(DragStartDetails details) async {
  final before = await windowManager.getBounds();
  await windowManager.setFullScreen(false);
  DisplayModeService.desktopFullScreen.value = false;
  // window_manager may post SC_MAXIMIZE (when it was maximized before full
  // screen); give the window a moment to settle before looking at it.
  await Future<void>.delayed(const Duration(milliseconds: 150));
  if (await windowManager.isMaximized()) {
    // Windows restores a maximized window itself once the drag starts.
    if (Platform.isWindows) return;
    await windowManager.unmaximize();
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
  await _placeUnderCursor(before, details);
}

Future<void> _restoreUnderCursor(DragStartDetails details) async {
  final before = await windowManager.getBounds();
  await windowManager.unmaximize();
  await Future<void>.delayed(const Duration(milliseconds: 150));
  await _placeUnderCursor(before, details);
}

/// Moves the (now restored) window so the cursor keeps the same relative
/// spot it had in [before].
Future<void> _placeUnderCursor(Rect before, DragStartDetails details) async {
  final grab = details.globalPosition;
  final ratio =
      before.width > 0 ? (grab.dx / before.width).clamp(0.0, 1.0) : 0.5;
  final cursor = before.topLeft + grab;
  final after = await windowManager.getBounds();
  final dy = grab.dy.clamp(0.0, after.height - 8);
  await windowManager.setPosition(Offset(
    cursor.dx - after.width * ratio,
    cursor.dy - dy,
  ));
}

const _windowChannel = MethodChannel('com.predidit.kazumi/window');

/// Starts a system title-bar drag at the cursor (see the Windows runner's
/// startCaptionDrag). Returns whether it started, or null if the runner
/// does not offer it.
Future<bool?> _startNativeCaptionDrag() async {
  try {
    return await _windowChannel.invokeMethod<bool>('startCaptionDrag');
  } on MissingPluginException {
    return null;
  } catch (_) {
    return null;
  }
}

/// A widget for drag to move window.
///
/// When you have hidden the title bar, you can add this widget to move the window position.
///
/// {@tool snippet}
///
/// The sample creates a red box, drag the box to move the window.
///
/// ```dart
/// DragToMoveArea(
///   child: Container(
///     width: 300,
///     height: 32,
///     color: Colors.red,
///   ),
/// )
/// ```
/// {@end-tool}
class DragToMoveArea extends StatelessWidget {
  const DragToMoveArea({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: isDesktop() ? startWindowDrag : null,
      child: child,
    );
  }
}
