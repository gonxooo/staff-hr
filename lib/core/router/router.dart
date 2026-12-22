import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/bloc/auth_cubit.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/admin/dashboard/presentation/dashboard_page.dart';
import '../../features/admin/employees/presentation/employees_page.dart';
import '../../features/admin/attendance/presentation/attendance_page.dart';
import '../../features/admin/attendance/presentation/kiosk_page.dart';
import '../../features/admin/ausencias/presentation/ausencias_page.dart';
import '../../features/admin/schedules/presentation/schedules_page.dart';
import '../../features/admin/reports/presentation/reports_page.dart';
import '../../features/admin/nominas/presentation/nominas_page.dart';
import '../../features/admin/analytics/presentation/analytics_page.dart';
import '../../features/chat/presentation/chat_page.dart';
import '../../features/worker/home/presentation/worker_home_page.dart';
import '../../features/worker/history/presentation/worker_history_page.dart';
import '../../features/worker/absences/presentation/worker_absences_page.dart';
import '../../features/worker/schedule/presentation/worker_schedule_page.dart';
import '../../features/worker/profile/presentation/worker_profile_page.dart';
import '../../features/chat/presentation/worker_chat_page.dart';
import '../widgets/admin_shell.dart';
import '../widgets/worker_shell.dart';

GoRouter buildRouter(AuthCubit authCubit) => GoRouter(
  initialLocation: '/login',
  redirect: (ctx, state) {
    final auth = authCubit.state;
    final loc  = state.matchedLocation;
    if (!auth.isAuthenticated) return loc == '/login' ? null : '/login';
    if (loc == '/login') return auth.session!.isWorker ? '/mi-portal' : '/dashboard';
    if (auth.session!.isWorker && !loc.startsWith('/mi')) return '/mi-portal';
    return null;
  },
  routes: [
    GoRoute(path: '/login', pageBuilder: (c,s) => _fade(const LoginPage(), s)),
    ShellRoute(
      builder: (c,s,child) => AdminShell(child: child),
      routes: [
        GoRoute(path: '/dashboard',  pageBuilder: (c,s) => _fade(const DashboardPage(),  s)),
        GoRoute(path: '/employees',  pageBuilder: (c,s) => _fade(const EmployeesPage(),  s)),
        GoRoute(path: '/attendance', pageBuilder: (c,s) => _fade(const AttendancePage(), s)),
        GoRoute(path: '/ausencias',  pageBuilder: (c,s) => _fade(const AusenciasPage(),  s)),
        GoRoute(path: '/schedules',  pageBuilder: (c,s) => _fade(const SchedulesPage(),  s)),
        GoRoute(path: '/reports',    pageBuilder: (c,s) => _fade(const ReportsPage(),    s)),
        GoRoute(path: '/nominas',    pageBuilder: (c,s) => _fade(const NominasPage(),    s)),
        GoRoute(path: '/analytics',  pageBuilder: (c,s) => _fade(const AnalyticsPage(),  s)),
        GoRoute(path: '/chat',       pageBuilder: (c,s) => _fade(const ChatPage(),       s)),
      ],
    ),
    GoRoute(path: '/kiosk', pageBuilder: (c,s) => _fade(const KioskPage(), s)),
    ShellRoute(
      builder: (c,s,child) => WorkerShell(child: child),
      routes: [
        GoRoute(path: '/mi-portal',    pageBuilder: (c,s) => _fade(const WorkerHomePage(),     s)),
        GoRoute(path: '/mi-historial', pageBuilder: (c,s) => _fade(const WorkerHistoryPage(),  s)),
        GoRoute(path: '/mi-ausencias', pageBuilder: (c,s) => _fade(const WorkerAbsencesPage(), s)),
        GoRoute(path: '/mi-horario',   pageBuilder: (c,s) => _fade(const WorkerSchedulePage(), s)),
        GoRoute(path: '/mi-perfil',    pageBuilder: (c,s) => _fade(const WorkerProfilePage(),  s)),
        GoRoute(path: '/mi-chat',      pageBuilder: (c,s) => _fade(const WorkerChatPage(),     s)),
      ],
    ),
  ],
  errorBuilder: (c,s) => Scaffold(body: Center(child: Text('404 - ${s.matchedLocation}'))),
);

CustomTransitionPage _fade(Widget w, GoRouterState s) => CustomTransitionPage(
  key: s.pageKey, child: w,
  transitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeInOut), child: c),
);
