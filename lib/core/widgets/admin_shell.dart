import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import '../../core/theme/themes.dart';
import '../../features/auth/bloc/auth_cubit.dart';

class AdminShell extends StatefulWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});
  @override State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  bool _collapsed = false;
  Timer? _clockTimer;
  String _clock = '';

  @override
  void initState() {
    super.initState();
    _tick();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override void dispose() { _clockTimer?.cancel(); super.dispose(); }
  void _tick() { final n = DateTime.now(); setState(() => _clock = '${n.hour.toString().padLeft(2,'0')}:${n.minute.toString().padLeft(2,'0')}:${n.second.toString().padLeft(2,'0')}'); }

  static const _nav = [
    ('/dashboard',  'Dashboard',       Icons.dashboard_outlined),
    ('/employees',  'Empleados',       Icons.people_outline_rounded),
    ('/attendance', 'Control Horario', Icons.access_time_outlined),
    ('/ausencias',  'Ausencias',       Icons.event_busy_outlined),
    ('/schedules',  'Turnos',          Icons.calendar_month_outlined),
    ('/nominas',    'Nominas',         Icons.payments_outlined),
    ('/analytics',  'Analytics',       Icons.insights_rounded),
    ('/chat',       'Chat',            Icons.chat_bubble_outline_rounded),
    ('/reports',    'Reportes',        Icons.bar_chart_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final loc  = GoRouterState.of(context).matchedLocation;
    final auth = context.watch<AuthCubit>().state;
    final nombre = auth.session?.nombre ?? 'Admin';
    final ini = nombre.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join().toUpperCase();
    final sw = _collapsed ? 64.0 : 220.0;

    return Scaffold(
      backgroundColor: A.bg,
      body: Row(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: sw,
          color: A.surface,
          child: Column(children: [
            // Logo
            Container(
              height: 56, padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: A.border))),
              child: Row(children: [
                Container(width: 30, height: 30, decoration: BoxDecoration(color: A.blue, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.schedule_rounded, color: Colors.white, size: 17)),
                if (!_collapsed) ...[const SizedBox(width: 10), Text('Staff', style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w800, color: A.textHi))],
                const Spacer(),
                GestureDetector(onTap: () => setState(() => _collapsed = !_collapsed), child: Icon(_collapsed ? Icons.chevron_right : Icons.chevron_left, color: A.textMid, size: 18)),
              ]),
            ),
            // User info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: A.border))),
              child: Row(children: [
                CircleAvatar(radius: 16, backgroundColor: A.blue, child: Text(ini, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
                if (!_collapsed) ...[const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(nombre, style: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, color: A.textHi), overflow: TextOverflow.ellipsis),
                  Text('Super Admin', style: GoogleFonts.nunitoSans(fontSize: 10, color: A.blue)),
                ]))],
              ]),
            ),
            // Nav
            if (!_collapsed) Padding(padding: const EdgeInsets.fromLTRB(14, 10, 0, 4), child: Text('PRINCIPAL', style: GoogleFonts.nunitoSans(fontSize: 9, fontWeight: FontWeight.w700, color: A.textLo, letterSpacing: 1))),
            Expanded(child: ListView(padding: const EdgeInsets.symmetric(vertical: 4), children: [
              ..._nav.map((n) => _Item(route: n.$1, label: n.$2, icon: n.$3, collapsed: _collapsed, active: loc == n.$1)),
              const SizedBox(height: 8),
              if (!_collapsed) Padding(padding: const EdgeInsets.fromLTRB(14, 4, 0, 4), child: Text('TOOLS', style: GoogleFonts.nunitoSans(fontSize: 9, fontWeight: FontWeight.w700, color: A.textLo, letterSpacing: 1))),
              _Item(route: '/kiosk', label: 'Kiosco', icon: Icons.tv_outlined, collapsed: _collapsed, active: loc == '/kiosk'),
            ])),
            // Logout
            Container(
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: A.border))),
              child: _Item(route: '', label: 'Cerrar sesion', icon: Icons.logout_rounded, collapsed: _collapsed, active: false, onTap: () => context.read<AuthCubit>().logout()),
            ),
          ]),
        ),
        Expanded(child: Column(children: [
          Container(
            height: 56, padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: const BoxDecoration(color: A.surface, border: Border(bottom: BorderSide(color: A.border))),
            child: Row(children: [
              Text(_label(loc), style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: A.textHi)),
              const Spacer(),
              Text(_clock, style: GoogleFonts.ibmPlexMono(fontSize: 13, color: A.green)),
              const SizedBox(width: 16),
              CircleAvatar(radius: 16, backgroundColor: A.blue, child: Text(ini, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
            ]),
          ),
          Expanded(child: widget.child),
        ])),
      ]),
    );
  }

  String _label(String loc) => switch(loc) {
    '/dashboard'  => 'Dashboard',
    '/employees'  => 'Empleados',
    '/attendance' => 'Control Horario',
    '/ausencias'  => 'Ausencias',
    '/schedules'  => 'Turnos',
    '/nominas'    => 'Nominas',
    '/analytics'  => 'Analytics',
    '/chat'       => 'Chat',
    '/reports'    => 'Reportes',
    '/kiosk'      => 'Kiosco',
    _             => 'Staff',
  };
}

class _Item extends StatelessWidget {
  final String route, label; final IconData icon; final bool collapsed, active; final VoidCallback? onTap;
  const _Item({required this.route, required this.label, required this.icon, required this.collapsed, required this.active, this.onTap});
  @override Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap ?? () => ctx.go(route),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      padding: EdgeInsets.symmetric(horizontal: collapsed ? 12 : 10, vertical: 9),
      decoration: BoxDecoration(color: active ? A.blue.withOpacity(0.12) : Colors.transparent, borderRadius: BorderRadius.circular(8), border: Border.all(color: active ? A.blue.withOpacity(0.3) : Colors.transparent)),
      child: Row(children: [
        Icon(icon, size: 18, color: active ? A.blue : A.textMid),
        if (!collapsed) ...[const SizedBox(width: 10), Expanded(child: Text(label, style: GoogleFonts.nunitoSans(fontSize: 13, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: active ? A.blue : A.textMid), overflow: TextOverflow.ellipsis))],
      ]),
    ),
  );
}
