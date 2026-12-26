import 'package:flutter/foundation.dart';

import 'settings/app_settings.dart';

/// Default server = your always-on Render backend.
/// (Settings > Server can still override it.)
const String kDefaultBackend = 'https://sarthi-backend-j885.onrender.com';

String get _defaultHost => kDefaultBackend;

/// Settings > Server: set your tunnel / cloud address here.
String get httpBase {
  final h = settings.backendHost.trim().isNotEmpty
      ? settings.backendHost.trim()
      : _defaultHost;
  return h.startsWith('http') ? h : 'http://$h';
}

/// Builds an API URL and attaches the access token (if one is set).
Uri apiUri(String path, [Map<String, String>? query]) {
  final q = <String, String>{...?query};
  if (settings.accessToken.isNotEmpty) q['token'] = settings.accessToken;
  final u = Uri.parse('$httpBase$path');
  return q.isEmpty ? u : u.replace(queryParameters: {...u.queryParameters, ...q});
}

String get wsUrl {
  final base = httpBase.replaceFirst('http', 'ws');
  final t = settings.accessToken;
  return '$base/ws/chat${t.isEmpty ? '' : '?token=${Uri.encodeQueryComponent(t)}'}';
}
