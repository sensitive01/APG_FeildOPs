import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import '../../services/supabase_service.dart';
import 'auth_event.dart';
import 'auth_state.dart';

export 'auth_event.dart';
export 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final SupabaseService _supabaseService;

  AuthBloc({SupabaseService? supabaseService})
      : _supabaseService = supabaseService ?? SupabaseService.instance,
        super(const AuthUnauthenticated()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoginSubmitted>(_onAuthLoginSubmitted);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
  }

  static const String _cachedUserIdKey = 'cached_auth_user_id';
  static const String _cachedRoleKey = 'cached_auth_role';
  static const String _cachedProfileKey = 'cached_auth_profile';

  Future<void> _cacheAuthSession(
    String userId,
    String role,
    Map<String, dynamic>? profile,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cachedUserIdKey, userId);
      await prefs.setString(_cachedRoleKey, role);
      if (profile != null) {
        await prefs.setString(_cachedProfileKey, jsonEncode(profile));
      } else {
        await prefs.remove(_cachedProfileKey);
      }
    } catch (_) {}
  }

  Future<({String role, Map<String, dynamic>? profile})?> _loadCachedAuthSession(
    String userId,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedUserId = prefs.getString(_cachedUserIdKey);
      final cachedRole = prefs.getString(_cachedRoleKey);
      if (cachedUserId != userId || cachedRole == null || cachedRole.isEmpty) {
        return null;
      }
      Map<String, dynamic>? cachedProfile;
      final profileJson = prefs.getString(_cachedProfileKey);
      if (profileJson != null && profileJson.isNotEmpty) {
        final decoded = jsonDecode(profileJson);
        if (decoded is Map) {
          cachedProfile = Map<String, dynamic>.from(decoded);
        }
      }
      return (role: cachedRole, profile: cachedProfile);
    } catch (_) {
      return null;
    }
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (!_supabaseService.isSignedIn) {
      emit(const AuthUnauthenticated());
      return;
    }

    final user = _supabaseService.currentUser;
    if (user == null) {
      emit(const AuthUnauthenticated());
      return;
    }

    emit(const AuthLoading());

    try {
      final role = await _supabaseService.fetchCurrentUserRole();
      if (role != null) {
        final profile = await _supabaseService.fetchCurrentUserProfile();
        await _cacheAuthSession(user.id, role, profile);
        emit(AuthAuthenticated(user: user, role: role, profile: profile));
        return;
      }
    } catch (_) {}

    // Offline / network failure fallback: restore cached role for this user.
    final cached = await _loadCachedAuthSession(user.id);
    if (cached != null) {
      emit(
        AuthAuthenticated(
          user: user,
          role: cached.role,
          profile: cached.profile,
        ),
      );
      return;
    }

    emit(const AuthUnauthenticated());
  }

  Future<void> _onAuthLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());

    if (!SupabaseService.isInitialized) {
      emit(const AuthFailure(
        'App is not configured. Launch with --dart-define-from-file=.env.',
      ));
      return;
    }

    try {
      final response = await _supabaseService.signIn(
        email: event.email.trim(),
        password: event.password,
      );

      final user = response.user;
      if (user == null) {
        emit(const AuthFailure('Login failed. Please check your credentials.'));
        return;
      }

      final role = await _supabaseService.fetchCurrentUserRole();
      if (role == null) {
        await _supabaseService.signOut();
        emit(const AuthFailure('Unable to determine account role. Please try again.'));
        return;
      }

      final profile = await _supabaseService.fetchCurrentUserProfile();
      await _cacheAuthSession(user.id, role, profile);
      emit(AuthAuthenticated(user: user, role: role, profile: profile));
    } on AuthException catch (e) {
      debugPrint('[AuthBloc] AuthException during sign in: ${e.message} (status: ${e.statusCode})');
      final errorText = e.message.toLowerCase();
      final isNetworkError = errorText.contains('socketexception') ||
          errorText.contains('failed host lookup') ||
          errorText.contains('clientexception') ||
          errorText.contains('connection refused') ||
          errorText.contains('network is unreachable');

      if (isNetworkError) {
        emit(const AuthFailure(
          'No internet connection. Please connect to the internet to sign in.',
        ));
      } else {
        emit(AuthFailure(e.message));
      }
    } catch (e, stackTrace) {
      debugPrint('[AuthBloc] Unexpected error during sign in: $e');
      debugPrint('[AuthBloc] StackTrace: $stackTrace');
      final errorText = e.toString().toLowerCase();
      final isNetworkError = errorText.contains('socketexception') ||
          errorText.contains('failed host lookup') ||
          errorText.contains('clientexception') ||
          errorText.contains('connection refused') ||
          errorText.contains('network is unreachable');

      if (isNetworkError) {
        emit(const AuthFailure(
          'No internet connection. Please connect to the internet to sign in.',
        ));
      } else {
        emit(const AuthFailure('Login failed. Please try again.'));
      }
    }
  }

  Future<void> logout() async {
    if (state is AuthUnauthenticated) {
      await _supabaseService.signOut();
      return;
    }
    final done = stream.firstWhere((s) => s is AuthUnauthenticated);
    add(const AuthLogoutRequested());
    await done;
  }

  Future<void> _onAuthLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _supabaseService.signOut();
    } catch (_) {}
    emit(const AuthUnauthenticated());
  }
}
