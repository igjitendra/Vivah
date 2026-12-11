import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import 'platform_capabilities.dart';

/// Unified file & text export/share helper.
/// On mobile & macOS, invokes the native OS share sheet via `share_plus`.
/// On Windows & Linux Desktop, saves exported files cleanly via a native
/// "Save As" file dialog and copies shared text snippets to the clipboard.
class DesktopShareHelper {
  DesktopShareHelper._();

  static Future<String?> shareOrSaveFile(
    File file, {
    BuildContext? context,
    String? dialogTitle,
    String? text,
    String? subject,
  }) async {
    if (PlatformCapabilities.isWindowsOrLinux) {
      final fileName = p.basename(file.path);
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: dialogTitle ?? 'Save File',
        fileName: fileName,
      );
      if (savedPath == null || savedPath.trim().isEmpty) {
        return null;
      }
      final target = File(savedPath);
      await target.parent.create(recursive: true);
      await file.copy(savedPath);
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved: $savedPath'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return savedPath;
    }

    await Share.shareXFiles(
      [XFile(file.path)],
      text: text,
      subject: subject,
    );
    return file.path;
  }

  static Future<void> shareOrCopyText(
    String text, {
    BuildContext? context,
    String? subject,
    String? copiedMessage,
  }) async {
    if (PlatformCapabilities.isWindowsOrLinux) {
      await Clipboard.setData(ClipboardData(text: text));
      if (context != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(copiedMessage ?? 'Copied to clipboard'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    await Share.share(text, subject: subject);
  }
}
