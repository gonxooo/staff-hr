// ignore_for_file: avoid_web_libraries_in_flutter
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:html' as html;
import '../../../../core/theme/themes.dart';
import '../../../../features/auth/bloc/auth_cubit.dart';
import '../../../../data/models/models.dart';
import '../../../../features/worker/home/bloc/worker_cubit.dart';
import '../../../../services/api_service.dart';

class WorkerProfilePage extends StatefulWidget {
  const WorkerProfilePage({super.key});
  @override State<WorkerProfilePage> createState() => _WorkerProfilePageState();
}

class _WorkerProfilePageState extends State<WorkerProfilePage> {
  List<Map<String,dynamic>> _nominas = [];
  bool _loadingNominas = false;
  int _tab = 0;

  @override void initState() { super.initState(); _loadNominas(); }

  Future<void> _loadNominas() async {
    final auth = context.read<AuthCubit>().state;
    final empId = auth.session?.empleadoId;
    if (empId == null) return;
    setState(() => _loadingNominas = true);
    final data = await Api.getNominas(empId: empId);
    setState(() { _nominas = data; _loadingNominas = false; });
  }

  void _descargarNominaPDF(Map<String,dynamic> n, String nombre) {
    final mes = n['mes'] as String? ?? '';
    final base  = (n['salario_base'] as num?)?.toDouble() ?? 0;
    final total = (n['total'] as num?)?.toDouble() ?? 0;
    final desc  = (n['descuentos'] as num?)?.toDouble() ?? 0;

    final html_content = '''<!DOCTYPE html><html lang="es"><head><meta charset="UTF-8">
<title>Mi Nómina $mes</title>
<style>
*{margin:0;padding:0;box-sizing:border-box}body{font-family:-apple-system,Arial,sans-serif;color:#111;padding:40px;font-size:12px}
.logo{font-size:24px;font-weight:900;color:#2563EB}.header{border-bottom:3px solid #2563EB;padding-bottom:14px;margin-bottom:20px;display:flex;justify-content:space-between}
.titulo{font-size:16px;font-weight:700}.campo{background:#f8f9fa;border-radius:6px;padding:10px 12px;margin-bottom:8px}
.campo-label{font-size:10px;color:#9ca3af}.campo-valor{font-size:13px;font-weight:600}
table{width:100%;border-collapse:collapse;margin:10px 0}th{background:#2563EB;color:white;padding:9px 12px;text-align:left;font-size:11px}
td{padding:9px 12px;border-bottom:1px solid #e5e7eb;font-size:12px}td:last-child{text-align:right;font-weight:600}
.total-box{background:#2563EB;color:white;border-radius:8px;padding:14px 18px;display:flex;justify-content:space-between;margin-top:14px}
.total-val{font-size:26px;font-weight:900}
@media print{@page{size:A4;margin:1.5cm}body{padding:0}}
</style></head><body>
<div class="header">
<div><div class="logo">Staff</div><div style="font-size:11px;color:#6b7280;margin-top:3px">Staff HR Management</div></div>
<div style="text-align:right"><div class="titulo">NÓMINA MENSUAL</div><div style="font-size:12px;color:#6b7280">$mes</div></div>
</div>
<div class="campo"><div class="campo-label">Trabajador</div><div class="campo-valor">$nombre</div></div>
<table>
<thead><tr><th>Concepto</th><th>Importe</th></tr></thead>
<tbody>
<tr><td>Salario base</td><td>${base.toStringAsFixed(2)} €</td></tr>
<tr><td>Seguridad Social (6,35%)</td><td>-${(base*0.0635).toStringAsFixed(2)} €</td></tr>
<tr><td>IRPF (15%)</td><td>-${(base*0.15).toStringAsFixed(2)} €</td></tr>
${desc>0?'<tr><td>Descuentos</td><td>-${desc.toStringAsFixed(2)} €</td></tr>':''}
</tbody>
</table>
<div class="total-box"><div>LÍQUIDO A PERCIBIR · $mes</div><div class="total-val">${total.toStringAsFixed(2)} €</div></div>
<div style="margin-top:20px;font-size:10px;color:#9ca3af;text-align:center">Staff HR System · Documento generado automáticamente</div>
</body></html>''';

    final blob = html.Blob([html_content], 'text/html;charset=utf-8');
    final url  = html.Url.createObjectUrlFromBlob(blob);
    html.window.open(url, '_blank');
    Future.delayed(const Duration(seconds: 2), () => html.Url.revokeObjectUrl(url));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthCubit>().state;
    final s    = context.watch<WorkerCubit>().state;
    final emp  = s.employee;
    final nombre = auth.session?.nombre ?? 'Empleado';
    final inicial = nombre.split(' ').map((w) => w.isNotEmpty ? w[0] : '').take(2).join().toUpperCase();

    return Scaffold(
      backgroundColor: W.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header perfil
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: W.blue, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              CircleAvatar(radius: 32, backgroundColor: Colors.white.withOpacity(0.2), child: Text(inicial, style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white))),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nombre, style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
                if (emp != null) ...[
                  Text(emp.puesto, style: GoogleFonts.inter(fontSize: 13, color: Colors.white.withOpacity(0.8))),
                  Text(emp.departamento, style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withOpacity(0.6))),
                ],
              ])),
              if (emp != null) Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                child: Text(emp.turno, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
              ),
            ]),
          ).animate().fadeIn(duration: 300.ms),
          const SizedBox(height: 16),

          // Tabs
          Row(children: [
            for (final t in [('Mis datos', 0), ('Mis nóminas', 1), ('Mi historial', 2)])
              GestureDetector(
                onTap: () => setState(() => _tab = t.$2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: _tab == t.$2 ? W.blue : W.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: _tab == t.$2 ? W.blue : W.border)),
                  child: Text(t.$1, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: _tab == t.$2 ? Colors.white : W.textMid)),
                ),
              ),
          ]),
          const SizedBox(height: 16),

          // Tab content
          if (_tab == 0 && emp != null) ...[
            // Datos personales
            _SectionCard('Datos personales', [
              _DataRow('Email',       emp.email),
              _DataRow('Teléfono',    emp.telefono.isNotEmpty ? emp.telefono : '—'),
              _DataRow('DNI/NIE',     emp.dni),
              _DataRow('Fecha alta',  emp.fechaAlta),
            ]),
            const SizedBox(height: 12),
            _SectionCard('Contrato', [
              _DataRow('Tipo contrato',   emp.tipoContrato),
              _DataRow('Horas semanales', '${emp.horasSemanales}h'),
              _DataRow('Turno asignado',  emp.turno),
              _DataRow('Estado',          emp.estado),
            ]),
            const SizedBox(height: 12),
            // Estadísticas rápidas
            Row(children: [
              _StatCard('Ausencias', '${s.absences.length}', W.amber, W.amberBg),
              const SizedBox(width: 10),
              _StatCard('Aprobadas', '${s.absences.where((a)=>a.estado=="aprobada").length}', W.green, W.greenBg),
              const SizedBox(width: 10),
              _StatCard('Pendientes', '${s.absences.where((a)=>a.estado=="pendiente").length}', W.blue, W.blueBg),
            ]),
          ],

          if (_tab == 1) ...[
            if (_loadingNominas) const Center(child: CircularProgressIndicator(color: W.blue))
            else if (_nominas.isEmpty)
              Container(padding: const EdgeInsets.all(32), decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: W.border)),
                child: Center(child: Column(children: [const Icon(Icons.receipt_long_outlined, size: 40, color: Color(0xFF9CA3AF)), const SizedBox(height: 8), Text('Sin nóminas aún', style: GoogleFonts.inter(fontSize: 14, color: W.textMid))])))
            else ...[
              // Resumen nómina más reciente
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: W.blue, borderRadius: BorderRadius.circular(14)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Última nómina', style: GoogleFonts.inter(fontSize: 12, color: Colors.white.withOpacity(0.7))),
                  const SizedBox(height: 4),
                  Text('${((_nominas.first['total'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)} €', style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white)),
                  Text(_nominas.first['mes'] as String? ?? '', style: GoogleFonts.inter(fontSize: 13, color: Colors.white.withOpacity(0.7))),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: OutlinedButton.icon(
                    onPressed: () => _descargarNominaPDF(_nominas.first, nombre),
                    icon: const Icon(Icons.download_rounded, size: 16, color: Colors.white),
                    label: Text('Descargar PDF', style: GoogleFonts.inter(fontSize: 13, color: Colors.white)),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white38), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                  )),
                ]),
              ).animate().fadeIn(),
              const SizedBox(height: 12),
              // Historial nóminas
              ..._nominas.asMap().entries.map((e) {
                final n = e.value;
                final total = (n['total'] as num?)?.toDouble() ?? 0;
                final estado = n['estado'] as String? ?? '';
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: W.border)),
                  child: Row(children: [
                    Container(width: 40, height: 40, decoration: BoxDecoration(color: W.blueBg, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.receipt_outlined, color: W.blue, size: 20)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(n['mes'] as String? ?? '', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: W.textHi)),
                      Text(estado == 'pagada' ? '✅ Pagada' : '⏳ Pendiente', style: GoogleFonts.inter(fontSize: 11, color: estado == 'pagada' ? W.green : W.amber)),
                    ])),
                    Text('${total.toStringAsFixed(2)} €', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: W.textHi)),
                    const SizedBox(width: 10),
                    IconButton(icon: const Icon(Icons.picture_as_pdf_outlined, size: 18, color: W.red), onPressed: () => _descargarNominaPDF(n, nombre), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                  ]),
                ).animate(delay: Duration(milliseconds: e.key * 30)).fadeIn();
              }),
            ],
          ],

          if (_tab == 2) ...[
            if (s.todayClocks.isEmpty)
              Container(padding: const EdgeInsets.all(32), decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: W.border)),
                child: Center(child: Text('Sin fichajes registrados', style: GoogleFonts.inter(fontSize: 14, color: W.textMid))))
            else
              ...s.todayClocks.toList().reversed.take(20).toList().asMap().entries.map((e) {
                final f = e.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: W.border)),
                  child: Row(children: [
                    Container(width: 34, height: 34, decoration: BoxDecoration(
                      color: switch(f.type){ FichajeType.entrada||FichajeType.finpausa=>W.greenBg, FichajeType.salida=>W.redBg, _=>W.amberBg },
                      borderRadius: BorderRadius.circular(8)),
                      child: Icon(switch(f.type){ FichajeType.entrada=>Icons.login_rounded, FichajeType.salida=>Icons.logout_rounded, _=>Icons.pause_rounded },
                        size: 17, color: switch(f.type){ FichajeType.entrada||FichajeType.finpausa=>W.green, FichajeType.salida=>W.red, _=>W.amber })),
                    const SizedBox(width: 12),
                    Expanded(child: Text(f.typeLabel, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: W.textHi))),
                    Text(f.timeStr, style: GoogleFonts.inter(fontSize: 13, color: W.textMid, fontWeight: FontWeight.w500)),
                  ]),
                ).animate(delay: Duration(milliseconds: e.key * 20)).fadeIn();
              }),
          ],
        ]),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title; final List<Widget> children;
  const _SectionCard(this.title, this.children);
  @override Widget build(BuildContext ctx) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: W.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w700, color: W.textHi)),
      const SizedBox(height: 12),
      ...children,
    ]),
  );
}

class _DataRow extends StatelessWidget {
  final String label, value;
  const _DataRow(this.label, this.value);
  @override Widget build(BuildContext ctx) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      SizedBox(width: 120, child: Text(label, style: GoogleFonts.inter(fontSize: 12, color: W.textMid))),
      Expanded(child: Text(value, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: W.textHi))),
    ]),
  );
}

class _StatCard extends StatelessWidget {
  final String label, value; final Color color, bg;
  const _StatCard(this.label, this.value, this.color, this.bg);
  @override Widget build(BuildContext ctx) => Expanded(child: Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withOpacity(0.2))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w700, color: color)),
      Text(label, style: GoogleFonts.inter(fontSize: 11, color: color.withOpacity(0.7))),
    ]),
  ));
}
