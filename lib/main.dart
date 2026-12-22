import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'core/router/router.dart';
import 'core/theme/themes.dart';
import 'features/auth/bloc/auth_cubit.dart';
import 'features/admin/dashboard/bloc/dashboard_cubit.dart';
import 'features/admin/employees/bloc/employees_cubit.dart';
import 'features/admin/attendance/bloc/attendance_cubit.dart';
import 'features/admin/ausencias/bloc/ausencias_cubit.dart';
import 'features/worker/home/bloc/worker_cubit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  runApp(const StaffApp());
}

class StaffApp extends StatefulWidget {
  const StaffApp({super.key});
  @override State<StaffApp> createState() => _StaffAppState();
}

class _StaffAppState extends State<StaffApp> {
  late final AuthCubit _authCubit;
  late final _router;

  @override
  void initState() {
    super.initState();
    _authCubit = AuthCubit()..checkSession();
    _router = buildRouter(_authCubit);
  }

  @override
  void dispose() { _authCubit.close(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authCubit),
        BlocProvider(create: (_) => DashboardCubit()),
        BlocProvider(create: (_) => EmployeesCubit()),
        BlocProvider(create: (_) => AttendanceCubit()),
        BlocProvider(create: (_) => AusenciasCubit()),
        BlocProvider(create: (_) => WorkerCubit()),
      ],
      child: BlocConsumer<AuthCubit, AuthState>(
        listenWhen: (antes, ahora) => antes.isAuthenticated && !ahora.isAuthenticated,
        listener: (_, __) => _router.go('/login'),
        builder: (ctx, auth) => MaterialApp.router(
          title: 'Staff',
          debugShowCheckedModeBanner: false,
          theme: auth.session?.isWorker == true ? W.theme : A.theme,
          routerConfig: _router,
          builder: (ctx, child) => ResponsiveBreakpoints.builder(
            child: child!,
            breakpoints: [
              const Breakpoint(start: 0,    end: 599,  name: MOBILE),
              const Breakpoint(start: 600,  end: 1199, name: TABLET),
              const Breakpoint(start: 1200, end: 1920, name: DESKTOP),
            ],
          ),
        ),
      ),
    );
  }
}
