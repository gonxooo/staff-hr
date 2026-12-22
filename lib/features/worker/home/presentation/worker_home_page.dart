import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import '../../../../core/theme/themes.dart';
import '../../../../data/models/models.dart';
import '../bloc/worker_cubit.dart';

class WorkerHomePage extends StatefulWidget {
  const WorkerHomePage({super.key});
  @override State<WorkerHomePage> createState() => _S();
}

class _S extends State<WorkerHomePage> {
  Timer? _t;
  String _clock = '', _fecha = '';

  @override void initState() {
    super.initState();
    _tick();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }
  @override void dispose() { _t?.cancel(); super.dispose(); }

  void _tick() {
    final n = DateTime.now();
    const ds = ['Lunes','Martes','Miércoles','Jueves','Viernes','Sábado','Domingo'];
    const ms = ['enero','febrero','marzo','abril','mayo','junio','julio','agosto','septiembre','octubre','noviembre','diciembre'];
    setState(() {
      _clock = '${n.hour.toString().padLeft(2,'0')}:${n.minute.toString().padLeft(2,'0')}:${n.second.toString().padLeft(2,'0')}';
      _fecha = '${ds[n.weekday-1]}, ${n.day} de ${ms[n.month-1]}';
    });
  }

  void _fichar(BuildContext ctx, FichajeType type) {
    ctx.read<WorkerCubit>().fichar(type);
  }

  @override
  Widget build(BuildContext ctx) {
    return BlocConsumer<WorkerCubit, WorkerState>(
      listener: (ctx, s) {
        if (s.success != null) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
          content: Text(s.success!), backgroundColor: W.green.withOpacity(0.9),
          behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: const EdgeInsets.all(16)));
        if (s.error != null) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
          content: Text(s.error!), backgroundColor: W.red.withOpacity(0.9),
          behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: const EdgeInsets.all(16)));
      },
      builder: (ctx, s) => Scaffold(
        backgroundColor: W.bg,
        body: s.loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (s.employee != null) ...[
                  Text('Hola, ${s.employee!.nombre} 👋', style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w700, color: W.textHi)).animate().fadeIn(duration: 300.ms),
                  Text(s.employee!.puesto, style: GoogleFonts.inter(fontSize: 13, color: W.textMid)),
                  const SizedBox(height: 18),
                ],
                // Reloj y estado
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                  decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: W.border)),
                  child: Column(children: [
                    Text(_clock, style: GoogleFonts.inter(fontSize: 48, fontWeight: FontWeight.w300, color: W.textHi, letterSpacing: 2)),
                    const SizedBox(height: 4),
                    Text(_fecha, style: GoogleFonts.inter(fontSize: 12, color: W.textMid)),
                    const SizedBox(height: 14),
                    if (s.status != null) Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(color: s.status!.statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: s.status!.statusColor.withOpacity(0.3))),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 7, height: 7, decoration: BoxDecoration(color: s.status!.statusColor, shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Text(s.status!.statusLabel, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: s.status!.statusColor)),
                        if (s.status!.minutos > 0) ...[
                          Text(' · ', style: GoogleFonts.inter(fontSize: 13, color: s.status!.statusColor.withOpacity(0.5))),
                          Text(s.status!.timeWorked, style: GoogleFonts.inter(fontSize: 13, color: s.status!.statusColor.withOpacity(0.7))),
                        ],
                      ]),
                    ),
                  ]),
                ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.03),
                const SizedBox(height: 14),
                // Botones fichaje
                GridView.count(
                  shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2, childAspectRatio: 2.4, crossAxisSpacing: 10, mainAxisSpacing: 10,
                  children: [
                    _Btn('Entrada',     Icons.login_rounded,              W.green, W.greenBg, W.greenBdr, s.clocking, () => _fichar(ctx, FichajeType.entrada)),
                    _Btn('Salida',      Icons.logout_rounded,             W.red,   W.redBg,   W.redBdr,   s.clocking, () => _fichar(ctx, FichajeType.salida)),
                    _Btn('Inicio pausa',Icons.pause_circle_outline_rounded,W.amber,W.amberBg, W.amberBdr, s.clocking, () => _fichar(ctx, FichajeType.iniciopausa)),
                    _Btn('Fin pausa',   Icons.play_circle_outline_rounded, W.blue, W.blueBg,  W.border,   s.clocking, () => _fichar(ctx, FichajeType.finpausa)),
                  ],
                ).animate().fadeIn(delay: 200.ms),
                const SizedBox(height: 14),
                // Resumen
                Row(children: [
                  _InfoCard('Esta semana', '${s.employee?.horasSemanales ?? 40}h', '/semana',    Icons.access_time_outlined,    W.blue,  W.blueBg),
                  const SizedBox(width: 10),
                  _InfoCard('Ausencias',   '${s.absences.where((a) => a.estado == "pendiente").length}', 'pendientes', Icons.event_busy_outlined, W.amber, W.amberBg),
                ]).animate().fadeIn(delay: 280.ms),
                const SizedBox(height: 10),
                Row(children: [
                  _InfoCard('Turno',  s.employee?.turno ?? 'Flexible', 'asignado', Icons.schedule_outlined,      W.green,                   W.greenBg),
                  const SizedBox(width: 10),
                  _InfoCard('Notif.', s.unread.toString(),              'sin leer', Icons.notifications_outlined, s.unread > 0 ? W.red : W.textMid, s.unread > 0 ? W.redBg : W.elevated),
                ]).animate().fadeIn(delay: 320.ms),
                // Notificaciones
                if (s.unread > 0) ...[
                  const SizedBox(height: 18),
                  Text('Notificaciones', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: W.textHi)),
                  const SizedBox(height: 8),
                  ...s.notifs.where((n) => !n.leida).take(3).map((n) => GestureDetector(
                    onTap: () => ctx.read<WorkerCubit>().marcarLeida(n.id),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: W.border)),
                      child: Row(children: [
                        Container(width: 32, height: 32,
                          decoration: BoxDecoration(color: switch(n.tipo){ 'ausencia'=>W.blueBg, 'alerta'=>W.amberBg, _=>W.greenBg }, borderRadius: BorderRadius.circular(8)),
                          child: Icon(switch(n.tipo){ 'ausencia'=>Icons.event_note_outlined, 'alerta'=>Icons.warning_amber_rounded, _=>Icons.info_outline_rounded }, size: 16,
                            color: switch(n.tipo){ 'ausencia'=>W.blue, 'alerta'=>W.amber, _=>W.green })),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(n.titulo, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: W.textHi)),
                          Text(n.descripcion, style: GoogleFonts.inter(fontSize: 11, color: W.textMid), maxLines: 2, overflow: TextOverflow.ellipsis),
                        ])),
                        const SizedBox(width: 8),
                        Text(n.timeAgo, style: GoogleFonts.inter(fontSize: 10, color: W.textLo)),
                      ]),
                    ),
                  ).animate().fadeIn(delay: const Duration(milliseconds: 50))),
                ],
                // Fichajes de hoy
                if (s.todayClocks.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text('Fichajes de hoy', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: W.textHi)),
                  const SizedBox(height: 8),
                  ...s.todayClocks.reversed.take(5).map((f) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: W.border)),
                    child: Row(children: [
                      Container(width: 34, height: 34,
                        decoration: BoxDecoration(color: switch(f.type){ FichajeType.entrada || FichajeType.finpausa => W.greenBg, FichajeType.salida => W.redBg, _ => W.amberBg }, borderRadius: BorderRadius.circular(8)),
                        child: Icon(switch(f.type){ FichajeType.entrada => Icons.login_rounded, FichajeType.salida => Icons.logout_rounded, _ => Icons.pause_rounded }, size: 17,
                          color: switch(f.type){ FichajeType.entrada || FichajeType.finpausa => W.green, FichajeType.salida => W.red, _ => W.amber })),
                      const SizedBox(width: 12),
                      Expanded(child: Text(f.typeLabel, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: W.textHi))),
                      Text(f.timeStr, style: GoogleFonts.inter(fontSize: 13, color: W.textMid, fontWeight: FontWeight.w500)),
                    ]),
                  )),
                ],
              ]),
            ),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  final String label; final IconData icon; final Color color, bg, bdr; final bool loading; final VoidCallback onTap;
  const _Btn(this.label, this.icon, this.color, this.bg, this.bdr, this.loading, this.onTap);
  @override Widget build(BuildContext ctx) => InkWell(
    onTap: loading ? null : onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: bdr, width: 1.5)),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        loading ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: color)) : Icon(icon, color: color, size: 22),
        const SizedBox(width: 8),
        Text(label, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
      ]),
    ),
  );
}

class _InfoCard extends StatelessWidget {
  final String title, value, sub; final IconData icon; final Color color, bg;
  const _InfoCard(this.title, this.value, this.sub, this.icon, this.color, this.bg);
  @override Widget build(BuildContext ctx) => Expanded(child: Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: W.border)),
    child: Row(children: [
      Container(width: 34, height: 34, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color, size: 17)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.inter(fontSize: 10, color: W.textLo)),
        Text(value, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w700, color: W.textHi)),
        Text(sub,   style: GoogleFonts.inter(fontSize: 10, color: W.textMid)),
      ])),
    ]),
  ));
}
