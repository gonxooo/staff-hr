import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/themes.dart';
import '../../../../data/models/models.dart';
import '../../../admin/employees/bloc/employees_cubit.dart';

class SchedulesPage extends StatefulWidget {
  const SchedulesPage({super.key});
  @override State<SchedulesPage> createState()=>_S();
}
class _S extends State<SchedulesPage> {
  DateTime _month=DateTime.now();
  bool _showCreateTurno=false;
  final _nCtrl=TextEditingController(), _eCtrl=TextEditingController(), _sCtrl=TextEditingController(), _dCtrl=TextEditingController();

  @override void initState(){ super.initState(); context.read<EmployeesCubit>().load(); }
  @override void dispose(){ _nCtrl.dispose();_eCtrl.dispose();_sCtrl.dispose();_dCtrl.dispose(); super.dispose(); }

  @override Widget build(BuildContext ctx)=>BlocBuilder<EmployeesCubit,EmployeesState>(
    builder:(ctx,s)=>Scaffold(backgroundColor:A.bg,body:SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Turnos y Horarios',style:GoogleFonts.syne(fontSize:24,fontWeight:FontWeight.w800,color:A.textHi)),Text('Gestión de turnos · conectado a D1',style:GoogleFonts.nunitoSans(fontSize:13,color:A.textMid))]),
        const Spacer(),
        ElevatedButton.icon(onPressed:()=>setState(()=>_showCreateTurno=true),icon:const Icon(Icons.add_rounded,size:18),label:const Text('Crear turno')),
      ]),
      const SizedBox(height:20),
      // Turnos actuales
      Text('Turnos disponibles',style:GoogleFonts.syne(fontSize:15,fontWeight:FontWeight.w700,color:A.textHi)),
      const SizedBox(height:10),
      if(s.loading) const CircularProgressIndicator(color:A.blue)
      else if(s.turnos.isEmpty) Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:A.surface,borderRadius:BorderRadius.circular(10),border:Border.all(color:A.border)),child:Center(child:Text('No hay turnos configurados',style:GoogleFonts.nunitoSans(color:A.textMid))))
      else Wrap(spacing:12,runSpacing:12,children:s.turnos.map((t)=>Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:A.surface,borderRadius:BorderRadius.circular(10),border:Border.all(color:A.border)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
        Row(children:[Text(t.nombre,style:GoogleFonts.syne(fontSize:14,fontWeight:FontWeight.w700,color:A.textHi)),const SizedBox(width:8),Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:3),decoration:BoxDecoration(color:A.blue.withOpacity(0.1),borderRadius:BorderRadius.circular(20)),child:Text('${s.all.where((e)=>e.turno==t.nombre&&e.isActive).length} empl.',style:GoogleFonts.nunitoSans(fontSize:10,color:A.blue,fontWeight:FontWeight.w700)))]),
        const SizedBox(height:4),
        Text(t.horario,style:GoogleFonts.ibmPlexMono(fontSize:13,color:A.green)),
        if(t.descripcion!=null)Text(t.descripcion!,style:GoogleFonts.nunitoSans(fontSize:11,color:A.textMid)),
      ]))).toList()),
      const SizedBox(height:24),
      // Empleados por turno
      Text('Empleados por turno',style:GoogleFonts.syne(fontSize:15,fontWeight:FontWeight.w700,color:A.textHi)),
      const SizedBox(height:12),
      ...['Flexible','Mañana','Tarde','Noche'].map((turno){
        final emps=s.all.where((e)=>e.turno==turno&&e.isActive).toList();
        if(emps.isEmpty) return const SizedBox();
        return Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:A.surface,borderRadius:BorderRadius.circular(10),border:Border.all(color:A.border)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Text(turno,style:GoogleFonts.syne(fontSize:14,fontWeight:FontWeight.w700,color:A.textHi)),const SizedBox(width:8),Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:3),decoration:BoxDecoration(color:A.blue.withOpacity(0.1),borderRadius:BorderRadius.circular(20)),child:Text('${emps.length}',style:GoogleFonts.nunitoSans(fontSize:10,color:A.blue,fontWeight:FontWeight.w700)))]),
          const SizedBox(height:10),
          Wrap(spacing:8,runSpacing:8,children:emps.map((e)=>Chip(label:Text(e.fullName,style:GoogleFonts.nunitoSans(fontSize:11,color:A.textHi)),backgroundColor:A.elevated,side:const BorderSide(color:A.border),avatar:CircleAvatar(backgroundColor:e.color,child:Text(e.initials,style:const TextStyle(fontSize:9,color:Colors.white))))).toList()),
        ]));
      }),
      if(_showCreateTurno)...[
        const SizedBox(height:20),
        Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:A.surface,borderRadius:BorderRadius.circular(12),border:Border.all(color:A.blue.withOpacity(0.3),width:1.5)),
          child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[Text('Nuevo turno',style:GoogleFonts.syne(fontSize:15,fontWeight:FontWeight.w700,color:A.textHi)),const Spacer(),IconButton(icon:const Icon(Icons.close_rounded,color:A.textMid),onPressed:()=>setState(()=>_showCreateTurno=false))]),
            const SizedBox(height:14),
            Row(children:[
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Nombre',style:GoogleFonts.nunitoSans(fontSize:11,fontWeight:FontWeight.w700,color:A.textMid)),const SizedBox(height:4),TextField(controller:_nCtrl,style:GoogleFonts.nunitoSans(fontSize:13,color:A.textHi),decoration:const InputDecoration(hintText:'Ej: Tarde 2'))])),
              const SizedBox(width:12),
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Entrada',style:GoogleFonts.nunitoSans(fontSize:11,fontWeight:FontWeight.w700,color:A.textMid)),const SizedBox(height:4),TextField(controller:_eCtrl,style:GoogleFonts.nunitoSans(fontSize:13,color:A.textHi),decoration:const InputDecoration(hintText:'08:00'))])),
              const SizedBox(width:12),
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Salida',style:GoogleFonts.nunitoSans(fontSize:11,fontWeight:FontWeight.w700,color:A.textMid)),const SizedBox(height:4),TextField(controller:_sCtrl,style:GoogleFonts.nunitoSans(fontSize:13,color:A.textHi),decoration:const InputDecoration(hintText:'16:00'))])),
            ]),
            const SizedBox(height:12),
            Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Descripción (opcional)',style:GoogleFonts.nunitoSans(fontSize:11,fontWeight:FontWeight.w700,color:A.textMid)),const SizedBox(height:4),TextField(controller:_dCtrl,style:GoogleFonts.nunitoSans(fontSize:13,color:A.textHi),decoration:const InputDecoration(hintText:'Descripción del turno...'))]),
            const SizedBox(height:16),
            SizedBox(width:double.infinity,child:ElevatedButton(
              onPressed:()async{
                if(_nCtrl.text.isEmpty||_eCtrl.text.isEmpty||_sCtrl.text.isEmpty) return;
                final ok=await ctx.read<EmployeesCubit>().crearTurno({'nombre':_nCtrl.text,'hora_entrada':_eCtrl.text,'hora_salida':_sCtrl.text,'descripcion':_dCtrl.text.isEmpty?null:_dCtrl.text});
                if(ok&&mounted){ setState(()=>_showCreateTurno=false); _nCtrl.clear();_eCtrl.clear();_sCtrl.clear();_dCtrl.clear(); ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text('✅ Turno creado'),backgroundColor:A.green.withOpacity(0.9),behavior:SnackBarBehavior.floating,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8)),margin:const EdgeInsets.all(16))); }
              },
              child:const Text('Crear turno'),
            )),
          ])),
      ],
    ]))));
}
