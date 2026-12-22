// ignore_for_file: avoid_web_libraries_in_flutter
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:html' as html;
import '../../../../core/theme/themes.dart';
import '../../../../services/api_service.dart';

class NominasPage extends StatefulWidget {
  const NominasPage({super.key});
  @override State<NominasPage> createState() => _NominasPageState();
}

class _NominasPageState extends State<NominasPage> {
  String _mes = DateTime.now().toIso8601String().substring(0,7);
  List<Map<String,dynamic>> _nominas = [];
  bool _loading = false, _generando = false;

  static const _meses = ['Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'];

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await Api.getNominas(mes: _mes);
    setState(() { _nominas = data; _loading = false; });
  }

  Future<void> _generar() async {
    setState(() => _generando = true);
    final result = await Api.generarNominas(_mes);
    setState(() => _generando = false);
    if (result['ok'] == true) {
      _snack('✅ ${result['generadas']} nóminas generadas para ${_mesLabel(_mes)}', A.green);
      _load();
    } else {
      _snack('❌ Error al generar nóminas', A.red);
    }
  }

  String _mesLabel(String mes) {
    try {
      final parts = mes.split('-');
      final m = int.parse(parts[1]) - 1;
      return '${_meses[m]} ${parts[0]}';
    } catch (_) { return mes; }
  }

  void _snack(String msg, Color color) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg, style: GoogleFonts.nunitoSans(fontSize: 13)),
    backgroundColor: color.withOpacity(0.9),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    margin: const EdgeInsets.all(16),
  ));

  void _descargarPDFIndividual(Map<String,dynamic> n) {
    final html_content = _buildNominaPDF(n);
    final blob = html.Blob([html_content], 'text/html;charset=utf-8');
    final url  = html.Url.createObjectUrlFromBlob(blob);
    html.window.open(url, '_blank');
    Future.delayed(const Duration(seconds: 2), () => html.Url.revokeObjectUrl(url));
    _snack('📄 Nómina abierta — Ctrl+P para guardar como PDF', A.blue);
  }

  void _descargarExcelTodas() {
    if (_nominas.isEmpty) return;
    final buf = StringBuffer();
    buf.write('\uFEFF');
    buf.writeln('NÓMINAS ${_mesLabel(_mes).toUpperCase()}');
    buf.writeln('');
    buf.writeln('Empleado,Departamento,Puesto,Salario Base,Horas Trabajadas,Descuentos,Bonus,TOTAL,Estado');
    for (final n in _nominas) {
      buf.writeln('"${n['nombre']??''} ${n['apellidos']??''}","${n['departamento']??''}","${n['puesto']??''}",${n['salario_base']??0},${n['horas_trabajadas']??0},${n['descuentos']??0},${n['bonus']??0},${n['total']??0},"${n['estado']??''}"');
    }
    buf.writeln('');
    buf.writeln('RESUMEN');
    buf.writeln('Total empleados,${_nominas.length}');
    buf.writeln('Masa salarial total,${_totalMes.toStringAsFixed(2)} €');
    buf.writeln('Generado,${DateTime.now().toString().substring(0,19)}');
    final blob = html.Blob([buf.toString()], 'text/csv;charset=utf-8');
    final url  = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)..setAttribute('download', 'nominas_${_mes}.csv')..click();
    html.Url.revokeObjectUrl(url);
    _snack('✅ Excel de nóminas descargado', A.green);
  }

  String _buildNominaPDF(Map<String,dynamic> n) {
    final nombre    = '${n['nombre']??''} ${n['apellidos']??''}'.trim();
    final dpto      = n['departamento'] ?? '';
    final puesto    = n['puesto'] ?? '';
    final mes       = _mesLabel(_mes);
    final base      = (n['salario_base'] as num?)?.toDouble() ?? 0;
    final horas     = (n['horas_trabajadas'] as num?)?.toDouble() ?? 0;
    final extra     = (n['horas_extra'] as num?)?.toDouble() ?? 0;
    final desc      = (n['descuentos'] as num?)?.toDouble() ?? 0;
    final bonus     = (n['bonus'] as num?)?.toDouble() ?? 0;
    final total     = (n['total'] as num?)?.toDouble() ?? 0;
    final iban      = 'ES•• •••• •••• •••• •••• ••••';

    return '''<!DOCTYPE html><html lang="es"><head><meta charset="UTF-8">
<title>Nómina $nombre — $mes</title>
<style>
*{margin:0;padding:0;box-sizing:border-box}
body{font-family:-apple-system,Arial,sans-serif;color:#111;padding:40px;font-size:12px;max-width:800px;margin:0 auto}
.header{display:flex;justify-content:space-between;align-items:flex-start;margin-bottom:28px;padding-bottom:16px;border-bottom:3px solid #0066FF}
.logo{font-size:28px;font-weight:900;color:#0066FF}
.empresa{font-size:11px;color:#6b7280;margin-top:4px}
.titulo{font-size:18px;font-weight:700;color:#111;margin-bottom:2px}
.periodo{font-size:12px;color:#6b7280}
.seccion{margin-bottom:20px}
.sec-title{font-size:11px;font-weight:700;color:#6b7280;text-transform:uppercase;letter-spacing:1px;margin-bottom:8px;padding-bottom:4px;border-bottom:1px solid #e5e7eb}
.grid2{display:grid;grid-template-columns:1fr 1fr;gap:12px}
.grid3{display:grid;grid-template-columns:1fr 1fr 1fr;gap:12px}
.campo{background:#f8f9fa;border-radius:6px;padding:10px 12px}
.campo-label{font-size:10px;color:#9ca3af;margin-bottom:2px}
.campo-valor{font-size:13px;font-weight:600;color:#111}
table{width:100%;border-collapse:collapse;margin-top:6px}
th{background:#0066FF;color:white;padding:9px 12px;text-align:left;font-size:11px;font-weight:600}
td{padding:9px 12px;border-bottom:1px solid #e5e7eb;font-size:12px}
td:last-child{text-align:right;font-weight:600}
th:last-child{text-align:right}
.total-row td{background:#f8f9fa;font-weight:700;font-size:13px}
.total-box{background:#0066FF;color:white;border-radius:10px;padding:16px 20px;display:flex;justify-content:space-between;align-items:center;margin-top:16px}
.total-label{font-size:13px;opacity:0.85}
.total-valor{font-size:28px;font-weight:900}
.footer{margin-top:28px;padding-top:16px;border-top:1px solid #e5e7eb;display:flex;justify-content:space-between;font-size:10px;color:#9ca3af}
.firma{margin-top:40px;display:grid;grid-template-columns:1fr 1fr;gap:40px}
.firma-box{border-top:1px solid #111;padding-top:8px;font-size:10px;color:#6b7280}
@media print{@page{size:A4;margin:1.5cm}body{padding:0}}
</style></head><body>

<div class="header">
  <div>
    <div class="logo">Staff</div>
    <div class="empresa">Staff HR Management · staff-api.staffgonpo.workers.dev</div>
  </div>
  <div style="text-align:right">
    <div class="titulo">NÓMINA MENSUAL</div>
    <div class="periodo">Periodo: $mes</div>
    <div style="font-size:10px;color:#9ca3af;margin-top:2px">Generada: ${DateTime.now().toString().substring(0,19)}</div>
  </div>
</div>

<div class="seccion">
  <div class="sec-title">Datos del empleado</div>
  <div class="grid3">
    <div class="campo"><div class="campo-label">Nombre completo</div><div class="campo-valor">$nombre</div></div>
    <div class="campo"><div class="campo-label">Departamento</div><div class="campo-valor">$dpto</div></div>
    <div class="campo"><div class="campo-label">Puesto</div><div class="campo-valor">$puesto</div></div>
    <div class="campo"><div class="campo-label">Periodo</div><div class="campo-valor">$mes</div></div>
    <div class="campo"><div class="campo-label">Días trabajados</div><div class="campo-valor">${(horas/8).round()} días</div></div>
    <div class="campo"><div class="campo-label">Horas extra</div><div class="campo-valor">${extra.toStringAsFixed(1)}h</div></div>
  </div>
</div>

<div class="seccion">
  <div class="sec-title">Devengos (ingresos)</div>
  <table>
    <thead><tr><th>Concepto</th><th>Días/Horas</th><th style="text-align:right">Importe</th></tr></thead>
    <tbody>
      <tr><td>Salario base mensual</td><td>${(horas/8).round()} días</td><td>${base.toStringAsFixed(2)} €</td></tr>
      <tr><td>Horas extra (${extra.toStringAsFixed(1)}h × 18,75 €)</td><td>${extra.toStringAsFixed(1)}h</td><td>${(extra * 18.75).toStringAsFixed(2)} €</td></tr>
      ${bonus > 0 ? '<tr><td>Bonus / Incentivos</td><td>—</td><td>${bonus.toStringAsFixed(2)} €</td></tr>' : ''}
      <tr class="total-row"><td colspan="2"><strong>Total devengos</strong></td><td>${(base + extra * 18.75 + bonus).toStringAsFixed(2)} €</td></tr>
    </tbody>
  </table>
</div>

<div class="seccion">
  <div class="sec-title">Deducciones</div>
  <table>
    <thead><tr><th>Concepto</th><th>Base</th><th style="text-align:right">Importe</th></tr></thead>
    <tbody>
      <tr><td>Seguridad Social trabajador (6,35%)</td><td>${base.toStringAsFixed(2)} €</td><td>${(base * 0.0635).toStringAsFixed(2)} €</td></tr>
      <tr><td>IRPF (15%)</td><td>${base.toStringAsFixed(2)} €</td><td>${(base * 0.15).toStringAsFixed(2)} €</td></tr>
      ${desc > 0 ? '<tr><td>Descuentos por ausencias</td><td>—</td><td>${desc.toStringAsFixed(2)} €</td></tr>' : ''}
      <tr class="total-row"><td colspan="2"><strong>Total deducciones</strong></td><td>${(base * 0.0635 + base * 0.15 + desc).toStringAsFixed(2)} €</td></tr>
    </tbody>
  </table>
</div>

<div class="total-box">
  <div>
    <div class="total-label">LÍQUIDO A PERCIBIR</div>
    <div style="font-size:11px;opacity:0.7;margin-top:2px">Transferencia bancaria · $iban</div>
  </div>
  <div class="total-valor">${total.toStringAsFixed(2)} €</div>
</div>

<div class="firma">
  <div class="firma-box">Firma de la empresa<br><br><br><br>Staff HR Management</div>
  <div class="firma-box">Firma del trabajador (Conforme)<br><br><br><br>$nombre</div>
</div>

<div class="footer">
  <div>Staff HR System · Documento generado automáticamente</div>
  <div>$mes · ${DateTime.now().year}</div>
</div>
</body></html>''';
  }

  double get _totalMes => _nominas.fold(0, (s, n) => s + ((n['total'] as num?)?.toDouble() ?? 0));

  @override
  Widget build(BuildContext context) {
    final pagadas   = _nominas.where((n) => n['estado'] == 'pagada').length;
    final pendientes= _nominas.where((n) => n['estado'] != 'pagada').length;

    return Scaffold(
      backgroundColor: A.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header
          Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Nóminas', style: GoogleFonts.syne(fontSize: 24, fontWeight: FontWeight.w800, color: A.textHi)),
              Text('Cálculo automático basado en fichajes y ausencias reales', style: GoogleFonts.nunitoSans(fontSize: 13, color: A.textMid)),
            ]),
            const Spacer(),
            // Selector mes
            Container(
              decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(8), border: Border.all(color: A.border)),
              child: Row(children: List.generate(4, (i) {
                final d   = DateTime(DateTime.now().year, DateTime.now().month - i, 1);
                final key = '${d.year}-${d.month.toString().padLeft(2,'0')}';
                return GestureDetector(
                  onTap: () { setState(() => _mes = key); _load(); },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: _mes == key ? A.blue : Colors.transparent, borderRadius: BorderRadius.circular(6)),
                    child: Text(_mesLabel(key), style: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w600, color: _mes == key ? Colors.white : A.textMid)),
                  ),
                );
              })),
            ),
            const SizedBox(width: 10),
            if (_nominas.isNotEmpty)
              OutlinedButton.icon(
                onPressed: _descargarExcelTodas,
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Excel'),
                style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF217346), side: const BorderSide(color: Color(0xFF217346))),
              ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _generando ? null : _generar,
              icon: _generando ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.calculate_rounded, size: 18),
              label: Text(_generando ? 'Calculando...' : 'Generar nóminas'),
            ),
          ]),
          const SizedBox(height: 20),

          // KPIs
          if (_nominas.isNotEmpty) Row(children: [
            _KPI('Empleados', '${_nominas.length}', A.blue, Icons.people_alt_outlined),
            const SizedBox(width: 12),
            _KPI('Masa salarial', '${_totalMes.toStringAsFixed(0)} €', A.green, Icons.account_balance_wallet_outlined),
            const SizedBox(width: 12),
            _KPI('Pagadas', '$pagadas', A.green, Icons.check_circle_outline_rounded),
            const SizedBox(width: 12),
            _KPI('Pendientes', '$pendientes', A.orange, Icons.pending_outlined),
            const SizedBox(width: 12),
            _KPI('Media/empleado', '${_nominas.isNotEmpty ? (_totalMes / _nominas.length).toStringAsFixed(0) : 0} €', A.purple, Icons.bar_chart_rounded),
          ]).animate().fadeIn(duration: 300.ms),
          if (_nominas.isNotEmpty) const SizedBox(height: 20),

          if (_loading) const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: A.blue)))
          else if (_nominas.isEmpty)
            Container(
              padding: const EdgeInsets.all(48),
              decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
              child: Center(child: Column(children: [
                const Icon(Icons.receipt_long_outlined, size: 52, color: A.textLo),
                const SizedBox(height: 14),
                Text('No hay nóminas para ${_mesLabel(_mes)}', style: GoogleFonts.nunitoSans(fontSize: 15, color: A.textMid)),
                const SizedBox(height: 6),
                Text('Pulsa "Generar nóminas" para calcularlas automáticamente', style: GoogleFonts.nunitoSans(fontSize: 12, color: A.textLo)),
                const SizedBox(height: 18),
                ElevatedButton.icon(onPressed: _generando ? null : _generar, icon: const Icon(Icons.calculate_rounded, size: 18), label: const Text('Generar ahora')),
              ])),
            )
          else
            Container(
              decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
              child: Column(children: [
                // Cabecera
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(color: A.elevated, borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12))),
                  child: Row(children: [
                    for (final h in [('Empleado',3),('Dpto.',2),('Base',1),('Descuentos',1),('Total',1),('Estado',1),('',1)])
                      Expanded(flex: h.$2, child: Text(h.$1, style: GoogleFonts.nunitoSans(fontSize: 11, fontWeight: FontWeight.w700, color: A.textMid))),
                  ]),
                ),
                ..._nominas.asMap().entries.map((e) {
                  final n = e.value;
                  final estado = n['estado'] as String? ?? 'borrador';
                  final (sc, sb) = switch(estado) {
                    'pagada'   => (A.green,  A.green.withOpacity(0.1)),
                    'generada' => (A.blue,   A.blue.withOpacity(0.1)),
                    _          => (A.orange, A.orange.withOpacity(0.1)),
                  };
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: A.border))),
                    child: Row(children: [
                      Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${n['nombre'] ?? ''} ${n['apellidos'] ?? ''}', style: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, color: A.textHi), overflow: TextOverflow.ellipsis),
                        Text(n['puesto'] ?? '', style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid)),
                      ])),
                      Expanded(flex: 2, child: Text(n['departamento'] ?? '', style: GoogleFonts.nunitoSans(fontSize: 11, color: A.textMid))),
                      Expanded(child: Text('${((n['salario_base'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)} €', style: GoogleFonts.ibmPlexMono(fontSize: 11, color: A.textHi))),
                      Expanded(child: Text('-${((n['descuentos'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)} €', style: GoogleFonts.ibmPlexMono(fontSize: 11, color: A.red))),
                      Expanded(child: Text('${((n['total'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)} €', style: GoogleFonts.ibmPlexMono(fontSize: 12, fontWeight: FontWeight.w800, color: A.green))),
                      Expanded(child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: sb, borderRadius: BorderRadius.circular(20)), child: Text(estado, style: GoogleFonts.nunitoSans(fontSize: 10, fontWeight: FontWeight.w700, color: sc)))),
                      Expanded(child: Row(mainAxisSize: MainAxisSize.min, children: [
                        // Botón PDF individual
                        Tooltip(message: 'Descargar PDF', child: IconButton(icon: const Icon(Icons.picture_as_pdf_outlined, size: 18, color: A.red), onPressed: () => _descargarPDFIndividual(n), padding: EdgeInsets.zero, constraints: const BoxConstraints())),
                        const SizedBox(width: 8),
                        // Botón pagar
                        if (estado == 'generada')
                          GestureDetector(
                            onTap: () async { await Api.updateNomina(n['id'], {'estado': 'pagada', 'bonus': n['bonus'] ?? 0, 'descuentos': n['descuentos'] ?? 0}); _load(); },
                            child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: A.green.withOpacity(0.1), borderRadius: BorderRadius.circular(6), border: Border.all(color: A.green.withOpacity(0.3))), child: Text('Pagar', style: GoogleFonts.nunitoSans(fontSize: 10, fontWeight: FontWeight.w700, color: A.green))),
                          ),
      ])),
                    ]),
                  ).animate(delay: Duration(milliseconds: e.key * 20)).fadeIn(duration: 200.ms);
                }),
                // Fila total
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: A.elevated, borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12))),
                  child: Row(children: [
                    Expanded(flex: 3, child: Text('TOTAL ${_mesLabel(_mes).toUpperCase()}', style: GoogleFonts.syne(fontSize: 12, fontWeight: FontWeight.w800, color: A.textHi))),
                    const Expanded(flex: 2, child: SizedBox()),
                    const Expanded(child: SizedBox()),
                    Expanded(child: Text('-${_nominas.fold(0.0, (s,n) => s + ((n['descuentos'] as num?)?.toDouble() ?? 0)).toStringAsFixed(2)} €', style: GoogleFonts.ibmPlexMono(fontSize: 12, fontWeight: FontWeight.w700, color: A.red))),
                    Expanded(child: Text('${_totalMes.toStringAsFixed(2)} €', style: GoogleFonts.ibmPlexMono(fontSize: 15, fontWeight: FontWeight.w800, color: A.green))),
                    const Expanded(child: SizedBox()),
                    const Expanded(child: SizedBox()),
                  ]),
                ),
              ]),
            ).animate().fadeIn(delay: 100.ms),
        ]),
      ),
    );
  }
}

class _KPI extends StatelessWidget {
  final String label, value; final Color color; final IconData icon;
  const _KPI(this.label, this.value, this.color, this.icon);
  @override Widget build(BuildContext ctx) => Expanded(child: Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: A.border)),
    child: Row(children: [
      Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color, size: 18)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid)),
      ])),
    ]),
  ));
}
