import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/models/models.dart';
import '../../../services/api_service.dart';

class AuthState {
  final bool isAuthenticated, isLoading;
  final UserSession? session;
  final String? error;
  const AuthState({this.isAuthenticated=false,this.isLoading=false,this.session,this.error});
  AuthState ok(UserSession s) => AuthState(isAuthenticated:true,session:s);
  AuthState loading()         => AuthState(isLoading:true);
  AuthState fail(String e)    => AuthState(error:e);
  AuthState get loggedOut     => const AuthState();
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(const AuthState()) { Api.onSesionCaducada = _cerrar; }

  Future<void> checkSession() async {
    final data = await Api.loadSession();
    if (data == null) return;
    final s = UserSession.fromJson(data);
    Api.setToken(s.token);
    emit(state.ok(s));
  }

  Future<void> login(String email, String password) async {
    emit(state.loading());
    final res = await Api.login(email, password);
    if (res['ok'] != true) { emit(state.fail(res['error'] ?? 'Error')); return; }
    final d    = res['data'] as Map<String,dynamic>;
    final user = d['user']  as Map<String,dynamic>;
    Api.setToken(d['token'] as String);
    final s = UserSession(
      id: user['id']??'', nombre: user['nombre']??'', email: user['email']??'',
      token: d['token']??'',
      role: switch(user['rol']??''){
        'hrmanager'  => UserRole.hrManager,
        'teamleader' => UserRole.teamLeader,
        'superadmin' => UserRole.superadmin,
        _            => UserRole.worker,
      },
      expiresAt: DateTime.tryParse(d['expiresAt']??'') ?? DateTime.now().add(const Duration(hours:8)),
      empleadoId: user['empleadoId'] as String?,
    );
    await Api.saveSession(s.toJson());
    emit(state.ok(s));
  }

  Future<void> logout() async { final aviso = Api.logout(); await _cerrar(); await aviso; }

  Future<void> _cerrar() async { await Api.clearSession(); emit(state.loggedOut); }
}
