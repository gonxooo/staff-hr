import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/themes.dart';
import '../../../worker/home/bloc/worker_cubit.dart';

class WorkerSchedulePage extends StatelessWidget {
  const WorkerSchedulePage({super.key});
  @override Widget build(BuildContext ctx)=>BlocBuilder<WorkerCubit,WorkerState>(
    builder:(ctx,s){
      final emp=s.employee;
      final turno=emp?.turno??'Flexible';
      final (horaIn,horaOut)=switch(turno){'Mañana'=>('08:00','16:00'),'Tarde'=>('14:00','22:00'),'Noche'=>('22:00','06:00'),_=>('09:00','17:30')};
      return Scaffold(backgroundColor:W.bg,body:SingleChildScrollView(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Mi horario',style:GoogleFonts.inter(fontSize:22,fontWeight:FontWeight.w700,color:W.textHi)),
        Text('Turno asignado en D1',style:GoogleFonts.inter(fontSize:13,color:W.textMid)),
        const SizedBox(height:18),
        Container(width:double.infinity,padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:W.blue,borderRadius:BorderRadius.circular(16)),
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('Turno asignado',style:GoogleFonts.inter(fontSize:12,color:Colors.white.withOpacity(0.7))),
            const SizedBox(height:6),
            Text(turno,style:GoogleFonts.inter(fontSize:28,fontWeight:FontWeight.w700,color:Colors.white)),
            const SizedBox(height:14),
            Row(children:[_TimeChip('Entrada',horaIn),const SizedBox(width:10),const Icon(Icons.arrow_forward_rounded,color:Colors.white,size:18),const SizedBox(width:10),_TimeChip('Salida',horaOut)]),
          ])),
        const SizedBox(height:20),
        Text('Esta semana',style:GoogleFonts.inter(fontSize:15,fontWeight:FontWeight.w600,color:W.textHi)),
        const SizedBox(height:10),
        ...List.generate(5,(i){
          final d=DateTime.now().subtract(Duration(days:DateTime.now().weekday-1-i));
          final dias=['Lunes','Martes','Miércoles','Jueves','Viernes'];
          final isToday=d.weekday==DateTime.now().weekday;
          final isPast=d.isBefore(DateTime.now())&&!isToday;
          final hasClock=s.todayClocks.isNotEmpty&&isToday;
          return Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.symmetric(horizontal:14,vertical:12),decoration:BoxDecoration(color:isToday?W.blueBg:W.surface,borderRadius:BorderRadius.circular(10),border:Border.all(color:isToday?W.blue.withOpacity(0.3):W.border,width:isToday?1.5:1)),child:Row(children:[
            Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(dias[i],style:GoogleFonts.inter(fontSize:13,fontWeight:FontWeight.w600,color:isToday?W.blue:W.textHi)),Text('${d.day}/${d.month}',style:GoogleFonts.inter(fontSize:11,color:W.textLo))]),
            const Spacer(),
            if(isToday)Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),decoration:BoxDecoration(color:W.blue,borderRadius:BorderRadius.circular(20)),child:Text('Hoy',style:GoogleFonts.inter(fontSize:11,fontWeight:FontWeight.w600,color:Colors.white)))
            else if(isPast)Row(children:[Text('$horaIn – $horaOut',style:GoogleFonts.inter(fontSize:12,color:W.textMid)),const SizedBox(width:8),Icon(Icons.check_circle_outline,color:W.green,size:16)])
            else Text('$horaIn – $horaOut',style:GoogleFonts.inter(fontSize:12,color:W.textLo)),
          ]));
        }),
        const SizedBox(height:18),
        Row(children:[
          _InfoBox('Horas/semana','${emp?.horasSemanales??40}h'),
          const SizedBox(width:10),
          _InfoBox('Descanso','30 min.'),
          const SizedBox(width:10),
          _InfoBox('Contrato',emp?.tipoContrato??'indefinido'),
        ]),
      ])));
    });
}

class _TimeChip extends StatelessWidget {
  final String label,time;
  const _TimeChip(this.label,this.time);
  @override Widget build(BuildContext ctx)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:GoogleFonts.inter(fontSize:10,color:Colors.white.withOpacity(0.7))),Text(time,style:GoogleFonts.inter(fontSize:20,fontWeight:FontWeight.w700,color:Colors.white))]);
}
class _InfoBox extends StatelessWidget {
  final String label,value;
  const _InfoBox(this.label,this.value);
  @override Widget build(BuildContext ctx)=>Expanded(child:Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:W.surface,borderRadius:BorderRadius.circular(10),border:Border.all(color:W.border)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:GoogleFonts.inter(fontSize:10,color:W.textLo)),const SizedBox(height:4),Text(value,style:GoogleFonts.inter(fontSize:15,fontWeight:FontWeight.w700,color:W.textHi))])));
}
