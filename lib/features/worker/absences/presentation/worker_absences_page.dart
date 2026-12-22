import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/themes.dart';
import '../../../worker/home/bloc/worker_cubit.dart';

class WorkerAbsencesPage extends StatefulWidget {
  const WorkerAbsencesPage({super.key});
  @override State<WorkerAbsencesPage> createState() => _S();
}

class _S extends State<WorkerAbsencesPage> {
  bool _form = false;
  String _tipo = 'vacaciones';
  DateTime _ini = DateTime.now().add(const Duration(days: 7));
  DateTime _fin = DateTime.now().add(const Duration(days: 14));
  final _motivo = TextEditingController();

  @override void dispose() { _motivo.dispose(); super.dispose(); }

  Future<void> _pickDate(bool isIni) async {
    final d = await showDatePicker(
      context: context,
      initialDate: isIni ? _ini : _fin,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (c, w) => Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF2563EB))), child: w!),
    );
    if (d != null) setState(() => isIni ? _ini = d : _fin = d);
  }

  @override
  Widget build(BuildContext ctx) {
    return BlocConsumer<WorkerCubit, WorkerState>(
      listener: (ctx, s) {
        if (s.success != null) {
          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(s.success!), backgroundColor: W.green.withOpacity(0.9), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), margin: const EdgeInsets.all(16)));
          setState(() => _form = false);
        }
        if (s.error != null) {
          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(s.error!), backgroundColor: W.red.withOpacity(0.9), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), margin: const EdgeInsets.all(16)));
        }
      },
      builder: (ctx, s) => Scaffold(
        backgroundColor: W.bg,
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Mis ausencias', style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w700, color: W.textHi)),
                Text('Solicitudes guardadas en D1', style: GoogleFonts.inter(fontSize: 13, color: W.textMid)),
              ])),
              ElevatedButton.icon(
                onPressed: () => setState(() => _form = !_form),
                icon: Icon(_form ? Icons.close : Icons.add_rounded, size: 18),
                label: Text(_form ? 'Cancelar' : 'Nueva solicitud'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              ),
            ]),
            const SizedBox(height: 16),
            if (_form) ...[
              Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: W.blue.withOpacity(0.3), width: 1.5)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Nueva solicitud', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: W.textHi)),
                  const SizedBox(height: 14),
                  Text('Tipo', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: W.textMid)),
                  const SizedBox(height: 5),
                  DropdownButtonFormField<String>(
                    value: _tipo,
                    decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: W.border))),
                    style: GoogleFonts.inter(fontSize: 14, color: W.textHi),
                    dropdownColor: W.surface,
                    items: [
                      ('vacaciones',    'Vacaciones'),
                      ('asuntosPropios','Asuntos propios'),
                      ('bajaMedica',    'Baja médica'),
                      ('teletrabajo',   'Teletrabajo'),
                      ('otro',          'Otro'),
                    ].map((e) => DropdownMenuItem(value: e.$1, child: Text(e.$2))).toList(),
                    onChanged: (v) => setState(() => _tipo = v!),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Desde', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: W.textMid)),
                      const SizedBox(height: 5),
                      InkWell(onTap: () => _pickDate(true), child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        decoration: BoxDecoration(border: Border.all(color: W.border), borderRadius: BorderRadius.circular(8)),
                        child: Row(children: [
                          Expanded(child: Text('${_ini.day}/${_ini.month}/${_ini.year}', style: GoogleFonts.inter(fontSize: 14, color: W.textHi))),
                          Icon(Icons.calendar_today_outlined, size: 16, color: W.textMid),
                        ]),
                      )),
                    ])),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Hasta', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: W.textMid)),
                      const SizedBox(height: 5),
                      InkWell(onTap: () => _pickDate(false), child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                        decoration: BoxDecoration(border: Border.all(color: W.border), borderRadius: BorderRadius.circular(8)),
                        child: Row(children: [
                          Expanded(child: Text('${_fin.day}/${_fin.month}/${_fin.year}', style: GoogleFonts.inter(fontSize: 14, color: W.textHi))),
                          Icon(Icons.calendar_today_outlined, size: 16, color: W.textMid),
                        ]),
                      )),
                    ])),
                  ]),
                  const SizedBox(height: 12),
                  Text('Motivo', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: W.textMid)),
                  const SizedBox(height: 5),
                  TextField(
                    controller: _motivo, maxLines: 2,
                    style: GoogleFonts.inter(fontSize: 14, color: W.textHi),
                    decoration: InputDecoration(hintText: 'Describe el motivo...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: W.border))),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(width: double.infinity, child: ElevatedButton(
                    onPressed: s.saving ? null : () => ctx.read<WorkerCubit>().solicitarAusencia(
                      tipo: _tipo,
                      fechaInicio: '${_ini.year}-${_ini.month.toString().padLeft(2,'0')}-${_ini.day.toString().padLeft(2,'0')}',
                      fechaFin: '${_fin.year}-${_fin.month.toString().padLeft(2,'0')}-${_fin.day.toString().padLeft(2,'0')}',
                      motivo: _motivo.text.isEmpty ? 'Sin especificar' : _motivo.text,
                    ),
                    style: ElevatedButton.styleFrom(backgroundColor: W.blue, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                    child: s.saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Enviar solicitud'),
                  )),
                ]),
              ),
            ],
            Text('Mis solicitudes (${s.absences.length})', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: W.textHi)),
            const SizedBox(height: 10),
            if (s.absences.isEmpty)
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: W.border)),
                child: Center(child: Column(children: [
                  const Icon(Icons.event_available_outlined, size: 40, color: Color(0xFF9CA3AF)),
                  const SizedBox(height: 8),
                  Text('Sin solicitudes', style: GoogleFonts.inter(fontSize: 14, color: W.textMid)),
                ])),
              )
            else
              ...s.absences.reversed.map((a) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: W.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(a.tipoLabel, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: W.textHi))),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: a.estadoBg, borderRadius: BorderRadius.circular(20)),
                      child: Text(a.estadoLabel, style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: a.estadoColor))),
                  ]),
                  const SizedBox(height: 4),
                  Text('${a.fechaInicio} → ${a.fechaFin} · ${a.dias} días', style: GoogleFonts.inter(fontSize: 12, color: W.textMid)),
                  if (a.motivo != null) ...[const SizedBox(height: 3), Text(a.motivo!, style: GoogleFonts.inter(fontSize: 12, color: W.textLo))],
                  if (a.aprobadoPor != null) ...[const SizedBox(height: 4), Text('${a.estado == "aprobada" ? "✅" : "❌"} Por: ${a.aprobadoPor}', style: GoogleFonts.inter(fontSize: 11, color: W.textMid))],
                ]),
              )),
          ]),
        ),
      ),
    );
  }
}
