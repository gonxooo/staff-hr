import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/themes.dart';
import '../../../../data/models/models.dart';
import '../bloc/ausencias_cubit.dart';

class AusenciasPage extends StatefulWidget {
  const AusenciasPage({super.key});
  @override State<AusenciasPage> createState()=>_S();
}
class _S extends State<AusenciasPage> {
  @override void initState(){ super.initState(); context.read<AusenciasCubit>().load(); }

  @override Widget build(BuildContext ctx)=>BlocConsumer<AusenciasCubit,AusenciasState>(
    listener:(ctx,s){
      if(s.success!=null) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(s.success!),backgroundColor:A.green.withOpacity(0.9),behavior:SnackBarBehavior.floating,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8)),margin:const EdgeInsets.all(16)));
      if(s.error!=null)   ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(s.error!),backgroundColor:A.red.withOpacity(0.9),behavior:SnackBarBehavior.floating,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8)),margin:const EdgeInsets.all(16)));
    },
    builder:(ctx,s)=>Scaffold(backgroundColor:A.bg,body:SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Gestión de Ausencias',style:GoogleFonts.syne(fontSize:24,fontWeight:FontWeight.w800,color:A.textHi)),
          Text('Aprueba o rechaza solicitudes · conectado a D1',style:GoogleFonts.nunitoSans(fontSize:13,color:A.textMid)),
        ]),
        const Spacer(),
        if(s.pendientes>0)Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:7),decoration:BoxDecoration(color:A.orange.withOpacity(0.1),borderRadius:BorderRadius.circular(20),border:Border.all(color:A.orange.withOpacity(0.3))),
          child:Row(children:[Container(width:7,height:7,decoration:const BoxDecoration(color:A.orange,shape:BoxShape.circle)),const SizedBox(width:7),Text('${s.pendientes} pendientes',style:GoogleFonts.nunitoSans(fontSize:12,fontWeight:FontWeight.w700,color:A.orange))])),
        const SizedBox(width:8),
        IconButton(icon:const Icon(Icons.refresh_rounded,color:A.textMid),onPressed:()=>ctx.read<AusenciasCubit>().load()),
      ]),
      const SizedBox(height:18),
      // KPIs
      Row(children:[
        _KPI('Total','${s.all.length}',A.blue),const SizedBox(width:10),
        _KPI('Pendientes','${s.pendientes}',A.orange),const SizedBox(width:10),
        _KPI('Aprobadas','${s.all.where((a)=>a.estado=="aprobada").length}',A.green),const SizedBox(width:10),
        _KPI('Rechazadas','${s.all.where((a)=>a.estado=="rechazada").length}',A.red),
      ]),
      const SizedBox(height:16),
      // Filtros
      Row(children:[
        for(final f in [('todos','Todas'),('pendiente','Pendientes'),('aprobada','Aprobadas'),('rechazada','Rechazadas')])
          Padding(padding:const EdgeInsets.only(right:8),child:GestureDetector(onTap:()=>ctx.read<AusenciasCubit>().setFiltro(f.$1),child:AnimatedContainer(duration:const Duration(milliseconds:150),padding:const EdgeInsets.symmetric(horizontal:14,vertical:8),decoration:BoxDecoration(color:s.filtro==f.$1?A.blue:A.elevated,borderRadius:BorderRadius.circular(20),border:Border.all(color:s.filtro==f.$1?A.blue:A.border)),child:Text(f.$2,style:GoogleFonts.nunitoSans(fontSize:12,fontWeight:FontWeight.w700,color:s.filtro==f.$1?Colors.white:A.textMid))))),
      ]),
      const SizedBox(height:14),
      if(s.loading) const Center(child:CircularProgressIndicator(color:A.blue))
      else if(s.filtered.isEmpty) Center(child:Padding(padding:const EdgeInsets.all(40),child:Column(children:[const Icon(Icons.event_available_outlined,size:48,color:A.textLo),const SizedBox(height:12),Text('Sin solicitudes',style:GoogleFonts.syne(fontSize:16,color:A.textMid))])))
      else ...s.filtered.asMap().entries.map((e)=>_Card(a:e.value).animate(delay:Duration(milliseconds:e.key*40)).fadeIn(duration:250.ms).slideY(begin:0.03)),
    ]))),
  );
}

class _KPI extends StatelessWidget {
  final String label,value; final Color color;
  const _KPI(this.label,this.value,this.color);
  @override Widget build(BuildContext ctx)=>Expanded(child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:A.surface,borderRadius:BorderRadius.circular(10),border:Border.all(color:A.border)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(value,style:GoogleFonts.syne(fontSize:24,fontWeight:FontWeight.w800,color:color)),Text(label,style:GoogleFonts.nunitoSans(fontSize:11,color:A.textMid))])));
}

class _Card extends StatelessWidget {
  final Absence a;
  const _Card({required this.a});

  @override Widget build(BuildContext ctx) {
    final sc = switch(a.estado){ 'aprobada'=>A.green, 'rechazada'=>A.red, _=>A.orange };
    final sl = switch(a.estado){ 'aprobada'=>'Aprobada', 'rechazada'=>'Rechazada', _=>'Pendiente' };
    final isPending = a.estado=='pendiente';

    return Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(16),
      decoration:BoxDecoration(color:A.surface,borderRadius:BorderRadius.circular(10),border:Border.all(color:isPending?A.orange.withOpacity(0.3):A.border,width:isPending?1.5:1)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[
          CircleAvatar(radius:18,backgroundColor:A.blue,child:Text((a.nombreEmpleado?.isNotEmpty==true?a.nombreEmpleado![0]:'?'),style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:Colors.white))),
          const SizedBox(width:12),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(a.nombreEmpleado??a.empleadoId,style:GoogleFonts.syne(fontSize:14,fontWeight:FontWeight.w700,color:A.textHi)),
            Text('${a.departamento??''} · ${a.tipoLabel}',style:GoogleFonts.nunitoSans(fontSize:12,color:A.textMid)),
          ])),
          Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),decoration:BoxDecoration(color:sc.withOpacity(0.1),borderRadius:BorderRadius.circular(20),border:Border.all(color:sc.withOpacity(0.3))),child:Text(sl,style:GoogleFonts.nunitoSans(fontSize:11,fontWeight:FontWeight.w700,color:sc))),
        ]),
        const SizedBox(height:12),
        Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:A.elevated,borderRadius:BorderRadius.circular(8)),
          child:Row(children:[
            _Chip(Icons.calendar_today_outlined,'${a.fechaInicio} → ${a.fechaFin}'),
            const SizedBox(width:14),
            _Chip(Icons.timelapse_outlined,'${a.dias} días'),
            if(a.motivo!=null)...[const SizedBox(width:14),Expanded(child:_Chip(Icons.notes_outlined,a.motivo!))],
          ])),
        if(a.aprobadoPor!=null)...[
          const SizedBox(height:8),
          Text('${a.estado=="aprobada"?"✅ Aprobado":"❌ Rechazado"} por ${a.aprobadoPor}',style:GoogleFonts.nunitoSans(fontSize:11,color:A.textMid)),
        ],
        if(isPending)...[
          const SizedBox(height:12),
          Row(children:[
            Expanded(child:OutlinedButton.icon(onPressed:()=>ctx.read<AusenciasCubit>().rechazar(a.id),icon:const Icon(Icons.close_rounded,size:16),label:const Text('Rechazar'),style:OutlinedButton.styleFrom(foregroundColor:A.red,side:BorderSide(color:A.red.withOpacity(0.5)),padding:const EdgeInsets.symmetric(vertical:11),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8))))),
            const SizedBox(width:10),
            Expanded(child:ElevatedButton.icon(onPressed:()=>ctx.read<AusenciasCubit>().aprobar(a.id),icon:const Icon(Icons.check_rounded,size:16),label:const Text('Aprobar'),style:ElevatedButton.styleFrom(backgroundColor:A.green,foregroundColor:Colors.black,padding:const EdgeInsets.symmetric(vertical:11),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8))))),
          ]),
        ],
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon; final String text;
  const _Chip(this.icon,this.text);
  @override Widget build(BuildContext ctx)=>Row(mainAxisSize:MainAxisSize.min,children:[Icon(icon,size:13,color:A.textMid),const SizedBox(width:4),Flexible(child:Text(text,style:GoogleFonts.nunitoSans(fontSize:11,color:A.textMid),overflow:TextOverflow.ellipsis))]);
}
