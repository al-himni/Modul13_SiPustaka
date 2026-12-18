import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/user.dart';
import '../services/api_service.dart';
import '../services/local_database.dart';
import 'dart:convert';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final ApiService apiService;

  AuthCubit(this.apiService) : super(AuthInitial());

  // ==========================================
  // CHECK SESSION
  // ==========================================

  Future<void> checkSession() async {
    emit(AuthLoading());

    try {
      final token = await apiService.getToken();

      if (token != null && token.isNotEmpty) {
        final session=await LocalDatabase.instance.getSession();
        User? user;
        try { final raw=session?['user_json'] as String?; if(raw!=null && raw!='{}') user=User.fromMap(Map<String,dynamic>.from(jsonDecode(raw))); } catch (_) {}
        emit(AuthAuthenticated(user: user));
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      emit(AuthError('Gagal memeriksa sesi pengguna.'));
    }
  }

  // ==========================================
  // LOGIN
  // ==========================================

  Future<void> login({required String email, required String password}) async {
    emit(AuthLoading());

    try {
      final User user = await apiService.login(
        email: email,
        password: password,
      );

      emit(AuthAuthenticated(user: user));
    } on ApiException catch (e) {
      emit(AuthError(e.message));
    } catch (e) {
      emit(AuthError('Terjadi kesalahan saat login.'));
    }
  }

  // ==========================================
  // REGISTER
  // ==========================================

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    emit(AuthLoading());

    try {
      final User user = await apiService.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );

      emit(AuthAuthenticated(user: user));
    } on ApiException catch (e) {
      emit(AuthError(e.message));
    } catch (e) {
      emit(AuthError('Terjadi kesalahan saat registrasi.'));
    }
  }

  // ==========================================
  // LOGOUT
  // ==========================================

  Future<void> logout() async {
    emit(AuthLoading());

    try {
      await apiService.logout();
      emit(AuthUnauthenticated());
    } on ApiException catch (e) {
      emit(AuthError(e.message));
    } catch (e) {
      emit(AuthError('Terjadi kesalahan saat logout.'));
    }
  }
}
