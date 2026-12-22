import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import '../../../../core/theme/themes.dart';
import '../../../../data/models/models.dart';
import '../bloc/attendance_cubit.dart';

class KioskPage extends StatefulWidget {
  const KioskPage({super.key});
  @override State<KioskPage> createState() => _S();
}
class _S extends State<KioskPage> {
  Timer? _t, _reset;
  String _clock = '', _fecha = '';
  EmployeeStatus? _found;
  FichajeType? _lastType;
  int _step = 0;
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tick();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() { _t?.cancel(); _reset?.cancel(); _ctrl.dispose(); super.dispose(); }

  void _tick() {
    final n = DateTime.now();
    const ds = ['Lunes','Martes','Miércoles','Jueves','Viernes','Sábado','Domingo'];
    const ms = ['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'];
    setState(() {
      _clock = '${n.hour.toString().padLeft(2,'0')}:${n.minute.toString().padLeft(2,'0')}:${n.second.toString().padLeft(2,'0')}';
      _fecha = '${ds[n.weekday - 1]}, ${n.day} ${ms[n.month - 1]} ${n.year}';
    });
  }

  void _select(EmployeeStatus s) => setState(() { _found = s; _step = 1; });
  void _fichar(BuildContext ctx, FichajeType type) {
    ctx.read<AttendanceCubit>().fichar(_found!.empleadoId, type);
    setState(() { _lastType = type; _step = 2; });
    _reset = Timer(const Duration(seconds: 4), _reset2);
  }
  void _reset2() => setState(() { _step = 0; _found = null; _lastType = null; _ctrl.clear(); });

  @override
  Widget build(BuildContext ctx) => BlocBuilder<AttendanceCubit, AttendanceState>(
    builder: (ctx, s) => Scaffold(
      backgroundColor: A.bg,
      body: Stack(children: [
        Container(decoration: const BoxDecoration(
          gradient: RadialGradient(center: Alignment.center, radius: 1.2, colors: [Color(0xFF0a1628), A.bg])
        )),
        Positioned(top: 20, right: 24, child: TextButton.icon(
          onPressed: () => ctx.go('/attendance'),
          icon: const Icon(Icons.close_rounded, size: 16, color: A.textMid),
          label: Text('Salir', style: GoogleFonts.nunitoSans(fontSize: 12, color: A.textMid)),
        )),
        Center(child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: _step == 0
            ? _Search(key: const ValueKey('s'), clock: _clock, fecha: _fecha, ctrl: _ctrl, statuses: s.statuses, onSelect: _select)
            : _step == 1
              ? _Confirm(key: const ValueKey('c'), emp: _found!, clock: _clock, onFichar: (t) => _fichar(ctx, t), onCancel: _reset2)
              : _Success(key: const ValueKey('ok'), emp: _found!, type: _lastType!, clock: _clock, onReset: _reset2),
        )),
      ]),
    ),
  );
}

class _Search extends StatelessWidget {
  final String clock, fecha;
  final TextEditingController ctrl;
  final List<EmployeeStatus> statuses;
  final ValueChanged<EmployeeStatus> onSelect;
  const _Search({super.key, required this.clock, required this.fecha, required this.ctrl, required this.statuses, required this.onSelect});

  @override
  Widget build(BuildContext ctx) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 560),
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: StatefulBuilder(
        builder: (ctx, setSt) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(clock, style: GoogleFonts.ibmPlexMono(fontSize: 72, fontWeight: FontWeight.w300, color: A.textHi, letterSpacing: 4)),
          Text(fecha.toUpperCase(), style: GoogleFonts.nunitoSans(fontSize: 13, color: A.textMid, letterSpacing: 2)),
          const SizedBox(height: 32),
          Container(
            decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: A.border, width: 1.5)),
            child: TextField(
              controller: ctrl,
              autofocus: true,
              style: GoogleFonts.syne(fontSize: 18, color: A.textHi),
              textAlign: TextAlign.center,
              onChanged: (_) => setSt(() {}),
              decoration: InputDecoration(
                hintText: 'Tu nombre o DNI...',
                hintStyle: GoogleFonts.syne(fontSize: 16, color: A.textMid),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                prefixIcon: const Padding(padding: EdgeInsets.only(left: 16, right: 8), child: Icon(Icons.search_rounded, color: A.textMid, size: 26)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (ctrl.text.length >= 2) ...[
            ...statuses
              .where((s) => s.nombre.toLowerCase().contains(ctrl.text.toLowerCase()))
              .take(4)
              .toList()
              .map((s) => GestureDetector(
                onTap: () => onSelect(s),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(color: A.elevated, borderRadius: BorderRadius.circular(10), border: Border.all(color: A.border)),
                  child: Row(children: [
                    CircleAvatar(radius: 20, backgroundColor: A.blue, child: Text(s.nombre[0], style: const TextStyle(fontSize: 14, color: Colors.white))),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.nombre, style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w700, color: A.textHi)),
                      Text('${s.departamento} · ${s.statusLabel}', style: GoogleFonts.nunitoSans(fontSize: 12, color: A.textMid)),
                    ])),
                    const Icon(Icons.chevron_right_rounded, color: A.textMid),
                  ]),
                ).animate().fadeIn(duration: 200.ms),
              )),
          ] else
            Center(child: Text('Escribe para buscar tu perfil', style: GoogleFonts.nunitoSans(fontSize: 15, color: A.textMid))),
        ]),
      ),
    ),
  );
}

class _Confirm extends StatelessWidget {
  final EmployeeStatus emp; final String clock; final ValueChanged<FichajeType> onFichar; final VoidCallback onCancel;
  const _Confirm({super.key, required this.emp, required this.clock, required this.onFichar, required this.onCancel});
  @override Widget build(BuildContext ctx) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 640),
    child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: A.border)),
        child: Column(children: [
          CircleAvatar(radius: 40, backgroundColor: A.blue, child: Text(emp.nombre[0], style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white))),
          const SizedBox(height: 14),
          Text(emp.nombre, style: GoogleFonts.syne(fontSize: 22, fontWeight: FontWeight.w700, color: A.textHi)),
          Text(emp.departamento, style: GoogleFonts.nunitoSans(fontSize: 14, color: A.textMid)),
        ])).animate().scale(begin: const Offset(0.95, 0.95), duration: 300.ms, curve: Curves.easeOutBack),
      const SizedBox(height: 24),
      Text(clock, style: GoogleFonts.ibmPlexMono(fontSize: 44, fontWeight: FontWeight.w300, color: A.green)),
      const SizedBox(height: 24),
      Wrap(spacing: 16, runSpacing: 16, alignment: WrapAlignment.center, children: [
        _BigBtn('ENTRADA',     Icons.login_rounded,       A.green,                 () => onFichar(FichajeType.entrada)),
        _BigBtn('INICIO PAUSA',Icons.pause_rounded,       A.orange,               () => onFichar(FichajeType.iniciopausa)),
        _BigBtn('FIN PAUSA',   Icons.play_arrow_rounded,  const Color(0xFFE09500),() => onFichar(FichajeType.finpausa)),
        _BigBtn('SALIDA',      Icons.logout_rounded,      A.red,                  () => onFichar(FichajeType.salida)),
      ]),
      const SizedBox(height: 18),
      TextButton(onPressed: onCancel, child: Text('No soy yo — volver', style: GoogleFonts.nunitoSans(fontSize: 13, color: A.textMid))),
    ])),
  );
}

class _BigBtn extends StatelessWidget {
  final String label; final IconData icon; final Color color; final VoidCallback onTap;
  const _BigBtn(this.label, this.icon, this.color, this.onTap);
  @override Widget build(BuildContext ctx) => GestureDetector(
    onTap: onTap,
    child: Container(width: 160, height: 130,
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withOpacity(0.4), width: 2)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: color, size: 44),
        const SizedBox(height: 10),
        Text(label, style: GoogleFonts.syne(fontSize: 12, fontWeight: FontWeight.w800, color: color, letterSpacing: 1.5), textAlign: TextAlign.center),
      ]),
    ),
  );
}

class _Success extends StatelessWidget {
  final EmployeeStatus emp; final FichajeType type; final String clock; final VoidCallback onReset;
  const _Success({super.key, required this.emp, required this.type, required this.clock, required this.onReset});
  @override Widget build(BuildContext ctx) {
    final (emoji, msg, color) = switch(type) {
      FichajeType.entrada     => ('✅', '¡Entrada registrada!', A.green),
      FichajeType.iniciopausa => ('⏸️', 'Pausa iniciada',      A.orange),
      FichajeType.finpausa    => ('▶️', 'Pausa finalizada',    A.green),
      FichajeType.salida      => ('👋', '¡Hasta mañana!',      A.blue),
    };
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(emoji, style: const TextStyle(fontSize: 80)).animate().scale(begin: const Offset(0, 0), duration: 400.ms, curve: Curves.elasticOut),
      const SizedBox(height: 18),
      Text(msg, style: GoogleFonts.syne(fontSize: 32, fontWeight: FontWeight.w800, color: color)).animate().fadeIn(delay: 200.ms),
      const SizedBox(height: 8),
      Text(emp.nombre, style: GoogleFonts.nunitoSans(fontSize: 18, color: A.textMid)).animate().fadeIn(delay: 300.ms),
      const SizedBox(height: 6),
      Text(clock, style: GoogleFonts.ibmPlexMono(fontSize: 28, color: A.textHi, fontWeight: FontWeight.w300)).animate().fadeIn(delay: 400.ms),
      const SizedBox(height: 32),
      SizedBox(width: 280, child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(seconds: 4),
        builder: (ctx, v, _) => LinearProgressIndicator(value: v, backgroundColor: A.border, valueColor: AlwaysStoppedAnimation(color)),
      )),
      const SizedBox(height: 14),
      Text('Regresando en 4 segundos...', style: GoogleFonts.nunitoSans(fontSize: 13, color: A.textMid)),
      const SizedBox(height: 8),
      TextButton(onPressed: onReset, child: Text('Volver ya', style: GoogleFonts.nunitoSans(color: A.textMid))),
    ]);
  }
}
