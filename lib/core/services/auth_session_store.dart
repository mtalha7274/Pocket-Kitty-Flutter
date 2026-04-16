import 'package:supabase_flutter/supabase_flutter.dart';

class AuthSessionStore {
  Session? _session;

  Session? get session => _session;

  User? get user => _session?.user;

  String? get accessToken {
    final token = _session?.accessToken.trim();
    if (token == null || token.isEmpty) {
      return null;
    }

    return token;
  }

  void updateSession(Session? session) {
    _session = session;
  }
}
