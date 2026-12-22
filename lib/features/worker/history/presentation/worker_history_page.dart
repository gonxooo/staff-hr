import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/themes.dart';
import '../../../../data/models/models.dart';
import '../../../worker/home/bloc/worker_cubit.dart';

class WorkerHistoryPage extends StatelessWidget {
  const WorkerHistoryPage({super.key});

  @override
  Widget build(BuildContext ctx) {
    return BlocBuilder<WorkerCubit, WorkerState>(
      builder: (ctx, s) => Scaffold(
        backgroundColor: W.bg,
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Mi historial', style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w700, color: W.textHi)),
            Text('Fichajes registrados en D1', style: GoogleFonts.inter(fontSize: 13, color: W.textMid)),
            const SizedBox(height: 18),
            if (s.todayClocks.isEmpty)
              Center(child: Column(children: [
                const SizedBox(height: 40),
                const Icon(Icons.history_toggle_off_outlined, size: 48, color: Color(0xFF9CA3AF)),
                const SizedBox(height: 12),
                Text('Sin fichajes hoy', style: GoogleFonts.inter(fontSize: 14, color: W.textMid)),
              ]))
            else
              ...s.todayClocks.reversed.map((f) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: W.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: W.border)),
                child: Row(children: [
                  Container(width: 38, height: 38,
                    decoration: BoxDecoration(
                      color: switch(f.type){ FichajeType.entrada || FichajeType.finpausa => W.greenBg, FichajeType.salida => W.redBg, _ => W.amberBg },
                      borderRadius: BorderRadius.circular(10)),
                    child: Icon(
                      switch(f.type){ FichajeType.entrada => Icons.login_rounded, FichajeType.salida => Icons.logout_rounded, _ => Icons.pause_rounded },
                      color: switch(f.type){ FichajeType.entrada || FichajeType.finpausa => W.green, FichajeType.salida => W.red, _ => W.amber },
                      size: 20)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(f.typeLabel, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: W.textHi)),
                    Text('${f.timestamp.day}/${f.timestamp.month}/${f.timestamp.year}', style: GoogleFonts.inter(fontSize: 11, color: W.textMid)),
                  ])),
                  Text(f.timeStr, style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600, color: W.textMid)),
                  if (f.editado) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: W.amberBg, borderRadius: BorderRadius.circular(6)),
                      child: Text('Editado', style: GoogleFonts.inter(fontSize: 9, color: W.amber, fontWeight: FontWeight.w700))),
                  ],
                ]),
              )),
          ]),
        ),
      ),
    );
  }
}
