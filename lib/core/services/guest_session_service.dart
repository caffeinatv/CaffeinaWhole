import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Manages guest session ID for anonymous users.
/// Generates a UUID on first launch, stores it locally,
/// and registers it in the guest_sessions table.
class GuestSessionService {
  static const _sessionKey = 'guest_session_id';
  String? _sessionId;

  String get sessionId => _sessionId ?? '';

  bool get hasSession => _sessionId != null && _sessionId!.isNotEmpty;

  final _supabase = Supabase.instance.client;

  /// Initialize session: load from prefs or create new
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _sessionId = prefs.getString(_sessionKey);

    if (_sessionId == null || _sessionId!.isEmpty) {
      _sessionId = const Uuid().v4();
      await prefs.setString(_sessionKey, _sessionId!);

      // Register in Supabase (non-blocking, don't crash if fails)
      try {
        await _supabase.from('guest_sessions').upsert({
          'id': _sessionId,
          'device_id': _sessionId,
        });
        debugPrint('GuestSession: Registered session $_sessionId');
      } catch (e) {
        debugPrint('GuestSession: Failed to register (will retry later): $e');
      }
    } else {
      // Update last active (non-blocking)
      try {
        await _supabase
            .from('guest_sessions')
            .update({'last_active_at': DateTime.now().toIso8601String()})
            .eq('id', _sessionId!);
        debugPrint('GuestSession: Updated last_active for $_sessionId');
      } catch (e) {
        debugPrint('GuestSession: Failed to update last_active: $e');
      }
    }
  }
}
