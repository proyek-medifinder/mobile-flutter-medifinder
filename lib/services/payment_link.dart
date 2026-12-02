import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

Future<bool> openPaymentLink(String url) async {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;

  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}
