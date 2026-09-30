import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [url] in the browser, showing a snackbar if nothing can handle it.
Future<void> openLink(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication)
      .catchError((_) => false);
  if (!ok) {
    messenger.showSnackBar(
      const SnackBar(content: Text("Couldn't open the link.")),
    );
  }
}
