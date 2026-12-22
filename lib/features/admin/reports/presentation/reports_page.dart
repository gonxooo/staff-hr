// ignore_for_file: avoid_web_libraries_in_flutter
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:html' as html;
import 'dart:js' as js;
import '../../../../core/theme/themes.dart';
import '../../../../services/api_service.dart';
import '../../../admin/employees/bloc/employees_cubit.dart';

// EmailJS: se pasan al compilar con --dart-define
const _ejsService  = String.fromEnvironment('EMAILJS_SERVICE');
const _ejsTemplate = String.fromEnvironment('EMAILJS_TEMPLATE');
const _ejsPublic   = String.fromEnvironment('EMAILJS_PUBLIC');

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});
  @override State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  String _desde     = _defaultDesde();
  String _hasta     = _defaultHasta();
  bool   _generando = false;
  bool   _enviando  = false;
  String _emailDest = '';
  List<Map<String,dynamic>> _preview = [];
  bool   _loaded    = false;

  static String _defaultDesde() {
    final d = DateTime.now().subtract(const Duration(days: 30));
    return '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  }
  static String _defaultHasta() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
  }

  @override void initState() {
    super.initState();
    context.read<EmployeesCubit>().load();
    _initEmailJS();
  }

  void _initEmailJS() {
    try {
      js.context.callMethod('eval', ['''
        if (typeof emailjs === "undefined") {
          var s = document.createElement("script");
          s.src = "https://cdn.jsdelivr.net/npm/@emailjs/browser@4/dist/email.min.js";
          s.onload = function() { emailjs.init("$_ejsPublic"); };
          document.head.appendChild(s);
        } else {
          emailjs.init("$_ejsPublic");
        }
      ''']);
    } catch(_) {}
  }

  Future<void> _cargarPreview() async {
    setState(() { _generando = true; _loaded = false; });
    final results = await Future.wait([
      Api.getEmpleados(),
      Api.getFichajes(),
      Api.getAusencias(),
    ]);
    final emps      = results[0] as List<Map<String,dynamic>>;
    final fichajes  = results[1] as List<Map<String,dynamic>>;
    final ausencias = results[2] as List<Map<String,dynamic>>;

    _preview = emps.map((e) {
      final misF = fichajes.where((f) => f['empleado_id'] == e['id']).toList();
      final misA = ausencias.where((a) => a['empleado_id'] == e['id']).toList();
      return {
        'nombre':       '${e['nombre']} ${e['apellidos']}',
        'departamento': e['departamento'] ?? '',
        'puesto':       e['puesto']       ?? '',
        'turno':        e['turno']        ?? '',
        'estado':       e['estado']       ?? '',
        'fichajes_hoy': misF.length,
        'ausencias':    misA.length,
        'aus_pend':     misA.where((a) => a['estado'] == 'pendiente').length,
        'aus_apro':     misA.where((a) => a['estado'] == 'aprobada').length,
        'horas_semana': e['horas_semanales'] ?? 40,
      };
    }).toList();

    setState(() { _generando = false; _loaded = true; });
  }

  void _descargarExcel() {
    if (_preview.isEmpty) return;
    final buf = StringBuffer();
    buf.write('\uFEFF');
    buf.writeln('REPORTE STAFF — $_desde a $_hasta');
    buf.writeln('');
    buf.writeln('Nombre,Departamento,Puesto,Turno,Estado,Fichajes,Ausencias,Pendientes,Aprobadas,H/semana');
    for (final r in _preview) {
      buf.writeln('"${r['nombre']}","${r['departamento']}","${r['puesto']}","${r['turno']}","${r['estado']}",${r['fichajes_hoy']},${r['ausencias']},${r['aus_pend']},${r['aus_apro']},${r['horas_semana']}');
    }
    buf.writeln('');
    buf.writeln('RESUMEN');
    buf.writeln('Total,${_preview.length}');
    buf.writeln('Activos,${_preview.where((r) => r['estado'] == 'activo').length}');
    buf.writeln('Generado,${DateTime.now().toString().substring(0,19)}');
    _triggerDownload(buf.toString(), 'reporte_staff_$_hasta.csv', 'text/csv;charset=utf-8');
    _showSnack('✅ Excel descargado', A.green);
  }

  void _descargarPDF() {
    if (_preview.isEmpty) return;
    final blob = html.Blob([_buildPDFHtml()], 'text/html;charset=utf-8');
    final url  = html.Url.createObjectUrlFromBlob(blob);
    html.window.open(url, '_blank');
    Future.delayed(const Duration(seconds: 2), () => html.Url.revokeObjectUrl(url));
    _showSnack('📄 Abierto en nueva pestaña — pulsa Ctrl+P → Guardar como PDF', A.blue, seconds: 6);
  }

  void _triggerDownload(String content, String filename, String type) {
    final blob = html.Blob([content], type);
    final url  = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)..setAttribute('download', filename)..click();
    html.Url.revokeObjectUrl(url);
  }

  Future<void> _enviarEmail() async {
    if (_emailDest.trim().isEmpty) { _showSnack('Introduce un email', A.red); return; }
    setState(() => _enviando = true);

    final activos    = _preview.where((r) => r['estado'] == 'activo').length;
    final totalAus   = _preview.fold(0, (s, r) => s + (r['ausencias'] as int));
    final pendientes = _preview.fold(0, (s, r) => s + (r['aus_pend']  as int));

    // Construir HTML del reporte para el email
    final htmlReporte = _buildEmailHtml(activos, totalAus, pendientes);

    try {
      final completer = js.context.callMethod('eval', ['''
        (function() {
          return emailjs.send(
            "$_ejsService",
            "$_ejsTemplate",
            {
              title: "Reporte Staff — $_desde a $_hasta",
              name:  "Staff HR System",
              time:  "${DateTime.now().toString().substring(0,16)}",
              message: `${ htmlReporte.replaceAll('`', "'").replaceAll('\n', ' ') }`,
              email: "${_emailDest.trim()}"
            }
          );
        })()
      ''']);

      // Esperar un momento para que EmailJS procese
      await Future.delayed(const Duration(seconds: 3));
      setState(() => _enviando = false);
      _showSnack('✅ Reporte enviado a ${_emailDest.trim()}', A.green);
    } catch (e) {
      setState(() => _enviando = false);
      _showSnack('❌ Error: $e', A.red);
    }
  }

  void _showSnack(String msg, Color color, {int seconds = 3}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.nunitoSans(fontSize: 13)),
      backgroundColor: color.withOpacity(0.92),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      margin: const EdgeInsets.all(16),
      duration: Duration(seconds: seconds),
    ));
  }

  String _buildEmailHtml(int activos, int totalAus, int pendientes) {
    final rows = _preview.map((r) {
      final color = r['estado'] == 'activo' ? '#059669' : '#dc2626';
      final bg    = r['estado'] == 'activo' ? '#d1fae5' : '#fee2e2';
      return '<tr><td style="padding:8px;border-bottom:1px solid #e5e7eb">${r['nombre']}</td>'
             '<td style="padding:8px;border-bottom:1px solid #e5e7eb;color:#6b7280">${r['departamento']}</td>'
             '<td style="padding:8px;border-bottom:1px solid #e5e7eb;color:#6b7280">${r['turno']}</td>'
             '<td style="padding:8px;border-bottom:1px solid #e5e7eb"><span style="background:$bg;color:$color;padding:2px 8px;border-radius:12px;font-size:11px;font-weight:700">${r['estado']}</span></td>'
             '<td style="padding:8px;border-bottom:1px solid #e5e7eb;text-align:center">${r['fichajes_hoy']}</td>'
             '<td style="padding:8px;border-bottom:1px solid #e5e7eb;text-align:center">${r['aus_apro']}/${r['ausencias']}</td></tr>';
    }).join('');

    return '''<div style="font-family:-apple-system,Arial,sans-serif;max-width:700px;margin:0 auto">
<div style="border-bottom:3px solid #0066FF;padding-bottom:16px;margin-bottom:20px">
  <div style="font-size:24px;font-weight:900;color:#0066FF">Staff</div>
  <div style="font-size:18px;font-weight:700">Reporte de Empleados</div>
  <div style="color:#6b7280;font-size:13px">Periodo: $_desde — $_hasta</div>
</div>
<div style="display:flex;gap:12px;margin-bottom:20px">
  <div style="flex:1;background:#f8f9fa;border-radius:8px;padding:12px;border-left:4px solid #0066FF"><div style="font-size:26px;font-weight:900;color:#0066FF">${_preview.length}</div><div style="font-size:11px;color:#6b7280">Total empleados</div></div>
  <div style="flex:1;background:#f8f9fa;border-radius:8px;padding:12px;border-left:4px solid #059669"><div style="font-size:26px;font-weight:900;color:#059669">$activos</div><div style="font-size:11px;color:#6b7280">Activos</div></div>
  <div style="flex:1;background:#f8f9fa;border-radius:8px;padding:12px;border-left:4px solid #dc2626"><div style="font-size:26px;font-weight:900;color:#dc2626">$totalAus</div><div style="font-size:11px;color:#6b7280">Ausencias</div></div>
  <div style="flex:1;background:#f8f9fa;border-radius:8px;padding:12px;border-left:4px solid #d97706"><div style="font-size:26px;font-weight:900;color:#d97706">$pendientes</div><div style="font-size:11px;color:#6b7280">Pendientes</div></div>
</div>
<table style="width:100%;border-collapse:collapse;font-size:12px">
  <thead><tr style="background:#0066FF;color:white">
    <th style="padding:9px 8px;text-align:left">Empleado</th>
    <th style="padding:9px 8px;text-align:left">Departamento</th>
    <th style="padding:9px 8px;text-align:left">Turno</th>
    <th style="padding:9px 8px;text-align:left">Estado</th>
    <th style="padding:9px 8px;text-align:center">Fichajes</th>
    <th style="padding:9px 8px;text-align:center">Ausencias</th>
  </tr></thead>
  <tbody>$rows</tbody>
</table>
<div style="margin-top:20px;text-align:center;color:#9ca3af;font-size:11px;border-top:1px solid #e5e7eb;padding-top:12px">Staff HR System · ${DateTime.now().year}</div>
</div>''';
  }

  String _buildPDFHtml() {
    final activos    = _preview.where((r) => r['estado'] == 'activo').length;
    final totalAus   = _preview.fold(0, (s, r) => s + (r['ausencias'] as int));
    final pendientes = _preview.fold(0, (s, r) => s + (r['aus_pend']  as int));
    final rows = _preview.map((r) {
      final color = r['estado'] == 'activo' ? '#059669' : '#dc2626';
      final bg    = r['estado'] == 'activo' ? '#d1fae5' : '#fee2e2';
      return '<tr><td>${r['nombre']}</td><td>${r['departamento']}</td><td>${r['puesto']}</td><td>${r['turno']}</td>'
             '<td><span style="background:$bg;color:$color;padding:2px 8px;border-radius:12px;font-size:11px;font-weight:700">${r['estado']}</span></td>'
             '<td style="text-align:center">${r['fichajes_hoy']}</td><td style="text-align:center">${r['aus_apro']}/${r['ausencias']}</td><td style="text-align:center">${r['horas_semana']}h</td></tr>';
    }).join('');
    return '''<!DOCTYPE html><html lang="es"><head><meta charset="UTF-8"><title>Reporte Staff</title>
<style>*{margin:0;padding:0;box-sizing:border-box}body{font-family:-apple-system,Arial,sans-serif;color:#111;padding:32px;font-size:13px}
.hdr{display:flex;justify-content:space-between;border-bottom:3px solid #0066FF;padding-bottom:16px;margin-bottom:20px}
.logo{font-size:26px;font-weight:900;color:#0066FF}.kpis{display:grid;grid-template-columns:repeat(4,1fr);gap:12px;margin-bottom:20px}
.kpi{background:#f8f9fa;border-radius:8px;padding:12px;border-left:4px solid #0066FF}.kv{font-size:28px;font-weight:900;color:#0066FF}.kl{font-size:11px;color:#6b7280}
table{width:100%;border-collapse:collapse}th{background:#0066FF;color:#fff;padding:9px 8px;text-align:left;font-size:12px}
td{padding:8px;border-bottom:1px solid #e5e7eb;font-size:12px}tr:nth-child(even) td{background:#f9fafb}
.ft{margin-top:20px;text-align:center;color:#9ca3af;font-size:11px;border-top:1px solid #e5e7eb;padding-top:12px}
@media print{@page{size:A4 landscape;margin:1.5cm}body{padding:0}}</style></head><body>
<div class="hdr"><div><div class="logo">Staff</div><div style="font-size:18px;font-weight:700">Reporte de Empleados</div><div style="color:#6b7280;font-size:12px">Periodo: $_desde — $_hasta</div></div>
<div style="text-align:right;font-size:11px;color:#9ca3af"><div>${DateTime.now().toString().substring(0,19)}</div><div>Staff HR System</div></div></div>
<div class="kpis">
<div class="kpi"><div class="kv">${_preview.length}</div><div class="kl">Total empleados</div></div>
<div class="kpi" style="border-color:#059669"><div class="kv" style="color:#059669">$activos</div><div class="kl">Activos</div></div>
<div class="kpi" style="border-color:#dc2626"><div class="kv" style="color:#dc2626">$totalAus</div><div class="kl">Ausencias</div></div>
<div class="kpi" style="border-color:#d97706"><div class="kv" style="color:#d97706">$pendientes</div><div class="kl">Pendientes</div></div></div>
<table><thead><tr><th>Empleado</th><th>Departamento</th><th>Puesto</th><th>Turno</th><th>Estado</th><th>Fichajes</th><th>Ausencias</th><th>H/sem</th></tr></thead>
<tbody>$rows</tbody></table>
<div class="ft">Staff HR Management System · ${DateTime.now().year}</div>
</body></html>''';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: A.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Reportes', style: GoogleFonts.syne(fontSize: 24, fontWeight: FontWeight.w800, color: A.textHi)),
          Text('Exporta datos reales de Cloudflare D1', style: GoogleFonts.nunitoSans(fontSize: 13, color: A.textMid)),
          const SizedBox(height: 24),

          // Config fechas
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
            child: Row(children: [
              Expanded(child: _DateField('Desde', _desde, (v) => setState(() => _desde = v))),
              const SizedBox(width: 12),
              Expanded(child: _DateField('Hasta', _hasta, (v) => setState(() => _hasta = v))),
              const SizedBox(width: 12),
              Padding(padding: const EdgeInsets.only(top: 22), child: ElevatedButton.icon(
                onPressed: _generando ? null : _cargarPreview,
                icon: _generando
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.refresh_rounded, size: 18),
                label: Text(_generando ? 'Cargando...' : 'Cargar datos'),
              )),
            ]),
          ),
          const SizedBox(height: 16),

          if (_loaded) ...[
            Row(children: [
              // Excel
              Expanded(child: _ExportCard(
                emoji: '📊', title: 'Excel / CSV',
                desc: 'Compatible con Microsoft Excel y Google Sheets',
                color: const Color(0xFF217346), btnLabel: 'Descargar Excel',
                onTap: _descargarExcel,
              )),
              const SizedBox(width: 12),
              // PDF
              Expanded(child: _ExportCard(
                emoji: '📄', title: 'PDF',
                desc: 'Ctrl+P → Guardar como PDF',
                color: A.red, btnLabel: 'Generar PDF',
                onTap: _descargarPDF,
              )),
              const SizedBox(width: 12),
              // Email
              Expanded(child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('📧', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Email', style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: A.textHi)),
                      Text('Llega a tu Gmail vía EmailJS', style: GoogleFonts.nunitoSans(fontSize: 11, color: A.green)),
                    ])),
                  ]),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: _emailDest,
                    onChanged: (v) => _emailDest = v,
                    style: GoogleFonts.nunitoSans(fontSize: 13, color: A.textHi),
                    decoration: InputDecoration(
                      hintText: 'destino@gmail.com',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: A.border)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: A.border)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(width: double.infinity, child: ElevatedButton.icon(
                    onPressed: _enviando ? null : _enviarEmail,
                    icon: _enviando
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded, size: 16),
                    label: Text(_enviando ? 'Enviando...' : 'Enviar reporte'),
                  )),
                ]),
              )),
            ]).animate().fadeIn(duration: 300.ms),
            const SizedBox(height: 20),

            // Preview tabla
            Container(
              decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(color: A.elevated, borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12))),
                  child: Row(children: [
                    Text('Preview — ${_preview.length} empleados', style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: A.textHi)),
                    const Spacer(),
                    Text('$_desde → $_hasta', style: GoogleFonts.ibmPlexMono(fontSize: 11, color: A.textMid)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: A.border))),
                  child: Row(children: [
                    for (final h in [('Empleado',3),('Dpto.',2),('Turno',1),('Estado',1),('Fichajes',1),('Aus.',1)])
                      Expanded(flex: h.$2, child: Text(h.$1, style: GoogleFonts.nunitoSans(fontSize: 11, fontWeight: FontWeight.w700, color: A.textMid))),
                  ]),
                ),
                ..._preview.take(10).map((r) {
                  final (sc, sb) = switch(r['estado'] as String) {
                    'activo'     => (A.green,  A.green.withOpacity(0.1)),
                    'vacaciones' => (A.purple, A.purple.withOpacity(0.1)),
                    _            => (A.red,    A.red.withOpacity(0.1)),
                  };
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: A.border))),
                    child: Row(children: [
                      Expanded(flex: 3, child: Text(r['nombre'], style: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w600, color: A.textHi), overflow: TextOverflow.ellipsis)),
                      Expanded(flex: 2, child: Text(r['departamento'], style: GoogleFonts.nunitoSans(fontSize: 11, color: A.textMid))),
                      Expanded(child: Text(r['turno'], style: GoogleFonts.nunitoSans(fontSize: 11, color: A.blue))),
                      Expanded(child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: sb, borderRadius: BorderRadius.circular(20)), child: Text(r['estado'], style: GoogleFonts.nunitoSans(fontSize: 10, fontWeight: FontWeight.w700, color: sc)))),
                      Expanded(child: Text('${r['fichajes_hoy']}', style: GoogleFonts.ibmPlexMono(fontSize: 12, color: A.textHi), textAlign: TextAlign.center)),
                      Expanded(child: Text('${r['aus_apro']}/${r['ausencias']}', style: GoogleFonts.ibmPlexMono(fontSize: 12, color: A.textMid), textAlign: TextAlign.center)),
                    ]),
                  );
                }),
                if (_preview.length > 10)
                  Padding(padding: const EdgeInsets.all(12), child: Text('... y ${_preview.length - 10} más en la exportación', style: GoogleFonts.nunitoSans(fontSize: 12, color: A.textMid), textAlign: TextAlign.center)),
              ]),
            ).animate().fadeIn(delay: 100.ms),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(48),
              decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
              child: Center(child: Column(children: [
                const Icon(Icons.insert_chart_outlined_rounded, size: 52, color: A.textLo),
                const SizedBox(height: 14),
                Text('Pulsa "Cargar datos" para generar el reporte', style: GoogleFonts.nunitoSans(fontSize: 14, color: A.textMid)),
                const SizedBox(height: 6),
                Text('Los datos vienen directamente de Cloudflare D1', style: GoogleFonts.nunitoSans(fontSize: 12, color: A.textLo)),
              ])),
            ),
          ],
        ]),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label, value; final ValueChanged<String> onChanged;
  const _DateField(this.label, this.value, this.onChanged);
  @override Widget build(BuildContext ctx) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: GoogleFonts.nunitoSans(fontSize: 11, fontWeight: FontWeight.w700, color: A.textMid)),
    const SizedBox(height: 6),
    TextFormField(initialValue: value, onChanged: onChanged, style: GoogleFonts.ibmPlexMono(fontSize: 13, color: A.textHi), decoration: const InputDecoration(hintText: 'YYYY-MM-DD')),
  ]);
}

class _ExportCard extends StatelessWidget {
  final String emoji, title, desc, btnLabel; final Color color; final VoidCallback onTap;
  const _ExportCard({required this.emoji, required this.title, required this.desc, required this.color, required this.btnLabel, required this.onTap});
  @override Widget build(BuildContext ctx) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.3), width: 1.5)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 26)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: A.textHi)),
          Text(desc,  style: GoogleFonts.nunitoSans(fontSize: 11, color: A.textMid)),
        ])),
      ]),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: ElevatedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.download_rounded, size: 16),
        label: Text(btnLabel),
        style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
      )),
    ]),
  );
}
