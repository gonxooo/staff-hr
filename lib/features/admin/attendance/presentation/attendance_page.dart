import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import '../../../../core/theme/themes.dart';
import '../../../../data/models/models.dart';
import '../bloc/attendance_cubit.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});
  @override State<AttendancePage> createState()=>_S();
}
class _S extends State<AttendancePage> {
  Timer? _t; String _clock=''; Employee? _sel;
  final _qCtrl=TextEditingController();
  List<Employee> _empList=[];

  @override void initState(){
    super.initState();
    _tick(); _t=Timer.periodic(const Duration(seconds:1),(_)=>_tick());
    context.read<AttendanceCubit>().load();
    _loadEmps();
  }

  Future<void> _loadEmps() async {
    // Cargar empleados desde la API para el buscador
    final rows = await Future.value(<Employee>[]);
    // Usamos los statuses como fuente de empleados
  }

  @override void dispose(){ _t?.cancel(); _qCtrl.dispose(); super.dispose(); }
  void _tick(){ final n=DateTime.now(); setState(()=>_clock='${n.hour.toString().padLeft(2,'0')}:${n.minute.toString().padLeft(2,'0')}:${n.second.toString().padLeft(2,'0')}'); }

  void _fichar(BuildContext ctx, FichajeType type){
    final s=ctx.read<AttendanceCubit>().state;
    String empId;
    if(_sel!=null) empId=_sel!.id;
    else if(s.statuses.isNotEmpty) empId=s.statuses.first.empleadoId;
    else return;
    ctx.read<AttendanceCubit>().fichar(empId,type);
    final label=switch(type){FichajeType.entrada=>'✅ Entrada',FichajeType.iniciopausa=>'⏸ Inicio pausa',FichajeType.finpausa=>'▶ Fin pausa',FichajeType.salida=>'🔴 Salida'};
    ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text('$label · $_clock'),backgroundColor:A.green.withOpacity(0.9),behavior:SnackBarBehavior.floating,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8)),margin:const EdgeInsets.all(16),duration:const Duration(seconds:3)));
  }

  @override Widget build(BuildContext ctx)=>BlocBuilder<AttendanceCubit,AttendanceState>(
    builder:(ctx,s)=>Scaffold(backgroundColor:A.bg,body:SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Control Horario',style:GoogleFonts.syne(fontSize:24,fontWeight:FontWeight.w800,color:A.textHi)),Text('Fichajes en tiempo real · D1',style:GoogleFonts.nunitoSans(fontSize:13,color:A.textMid))]),
        const Spacer(),
        ElevatedButton.icon(onPressed:()=>ctx.go('/kiosk'),icon:const Icon(Icons.tv_outlined,size:18),label:const Text('Kiosco'),style:ElevatedButton.styleFrom(backgroundColor:A.elevated,foregroundColor:A.textHi,side:const BorderSide(color:A.border))),
        const SizedBox(width:8),
        IconButton(icon:const Icon(Icons.refresh_rounded,color:A.textMid),onPressed:()=>ctx.read<AttendanceCubit>().load()),
      ]),
      const SizedBox(height:20),
      // Panel fichaje manual
      Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:A.surface,borderRadius:BorderRadius.circular(12),border:Border.all(color:A.border)),
        child:Column(children:[
          Text(_clock,style:GoogleFonts.ibmPlexMono(fontSize:56,fontWeight:FontWeight.w300,color:A.textHi,letterSpacing:3)).animate(onPlay:(c)=>c.repeat()).shimmer(delay:4000.ms,duration:1800.ms,color:A.blue.withOpacity(0.3)),
          const SizedBox(height:16),
          // Buscador empleado
          SizedBox(width:380,child:Autocomplete<EmployeeStatus>(
            displayStringForOption:(e)=>'${e.nombre} (${e.departamento})',
            optionsBuilder:(v)=>v.text.isEmpty?const []:s.statuses.where((e)=>e.nombre.toLowerCase().contains(v.text.toLowerCase())).take(5),
            onSelected:(e){ final emp=Employee(id:e.empleadoId,nombre:e.nombre.split(' ').first,apellidos:e.nombre.split(' ').skip(1).join(' '),dni:'',email:'',departamento:e.departamento,puesto:'',turno:e.turno,fechaAlta:''); setState(()=>_sel=emp); },
            fieldViewBuilder:(ctx2,ctrl,node,onSub)=>TextField(controller:ctrl,focusNode:node,style:GoogleFonts.nunitoSans(fontSize:14,color:A.textHi),decoration:const InputDecoration(prefixIcon:Icon(Icons.search_rounded,size:18),hintText:'Buscar empleado...')),
            optionsViewBuilder:(ctx2,onSel,opts)=>Align(alignment:Alignment.topLeft,child:Material(color:A.elevated,borderRadius:BorderRadius.circular(8),elevation:8,child:SizedBox(width:380,child:ListView.builder(padding:const EdgeInsets.all(4),shrinkWrap:true,itemCount:opts.length,itemBuilder:(_,i){final e=opts.elementAt(i);return ListTile(dense:true,leading:CircleAvatar(radius:14,backgroundColor:A.blue,child:Text(e.nombre[0],style:const TextStyle(fontSize:10,color:Colors.white))),title:Text(e.nombre,style:GoogleFonts.nunitoSans(fontSize:12,fontWeight:FontWeight.w700,color:A.textHi)),subtitle:Text('${e.departamento} · ${e.statusLabel}',style:GoogleFonts.nunitoSans(fontSize:10,color:A.textMid)),onTap:()=>onSel(e));})))),
          )),
          if(_sel!=null)...[const SizedBox(height:8),Chip(label:Text(_sel!.fullName,style:GoogleFonts.nunitoSans(fontSize:12,color:A.textHi)),backgroundColor:A.elevated,side:const BorderSide(color:A.blue),deleteIcon:const Icon(Icons.close,size:14,color:A.textMid),onDeleted:()=>setState(()=>_sel=null))],
          const SizedBox(height:20),
          Wrap(spacing:14,runSpacing:14,alignment:WrapAlignment.center,children:[
            _FichajeBtn('ENTRADA',Icons.login_rounded,A.green,()=>_fichar(ctx,FichajeType.entrada)),
            _FichajeBtn('INICIO PAUSA',Icons.pause_circle_outline_rounded,A.orange,()=>_fichar(ctx,FichajeType.iniciopausa)),
            _FichajeBtn('FIN PAUSA',Icons.play_circle_outline_rounded,const Color(0xFFE09500),()=>_fichar(ctx,FichajeType.finpausa)),
            _FichajeBtn('SALIDA',Icons.logout_rounded,A.red,()=>_fichar(ctx,FichajeType.salida)),
          ]),
        ])),
      const SizedBox(height:20),
      Text('Estado actual de empleados',style:GoogleFonts.syne(fontSize:16,fontWeight:FontWeight.w700,color:A.textHi)),
      const SizedBox(height:12),
      if(s.loading) const Center(child:CircularProgressIndicator(color:A.blue))
      else _StatusGrid(statuses:s.statuses),
    ]))));
}

class _FichajeBtn extends StatefulWidget {
  final String label; final IconData icon; final Color color; final VoidCallback onTap;
  const _FichajeBtn(this.label,this.icon,this.color,this.onTap);
  @override State<_FichajeBtn> createState()=>_FB();
}
class _FB extends State<_FichajeBtn> {
  bool _p=false;
  @override Widget build(BuildContext ctx)=>GestureDetector(
    onTapDown:(_)=>setState(()=>_p=true),
    onTapUp:(_){setState(()=>_p=false);widget.onTap();},
    onTapCancel:()=>setState(()=>_p=false),
    child:AnimatedContainer(duration:const Duration(milliseconds:100),width:140,height:110,
      decoration:BoxDecoration(color:widget.color.withOpacity(_p?0.2:0.08),borderRadius:BorderRadius.circular(10),border:Border.all(color:widget.color.withOpacity(_p?0.8:0.35),width:_p?2:1.5),boxShadow:_p?[BoxShadow(color:widget.color.withOpacity(0.25),blurRadius:16,spreadRadius:2)]:const []),
      child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(widget.icon,color:widget.color,size:32),const SizedBox(height:8),Text(widget.label,style:GoogleFonts.nunitoSans(fontSize:10,fontWeight:FontWeight.w800,color:widget.color,letterSpacing:0.8),textAlign:TextAlign.center)])),
  );
}

class _StatusGrid extends StatelessWidget {
  final List<EmployeeStatus> statuses;
  const _StatusGrid({required this.statuses});
  @override Widget build(BuildContext ctx)=>GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),
    gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:220,childAspectRatio:1.7,crossAxisSpacing:10,mainAxisSpacing:10),
    itemCount:statuses.length,
    itemBuilder:(_,i){
      final s=statuses[i];
      return Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:A.surface,borderRadius:BorderRadius.circular(10),border:Border.all(color:A.border)),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          Row(children:[
            Stack(children:[
              CircleAvatar(radius:16,backgroundColor:A.blue,child:Text(s.nombre.isNotEmpty?s.nombre[0]:'?',style:const TextStyle(fontSize:12,color:Colors.white))),
              Positioned(right:0,bottom:0,child:Container(width:9,height:9,decoration:BoxDecoration(color:s.statusColor,shape:BoxShape.circle,border:Border.all(color:A.surface,width:1.5)))),
            ]),
            const SizedBox(width:8),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(s.nombre.split(' ').first,style:GoogleFonts.nunitoSans(fontSize:12,fontWeight:FontWeight.w700,color:A.textHi),overflow:TextOverflow.ellipsis),Text(s.departamento,style:GoogleFonts.nunitoSans(fontSize:10,color:A.textMid))]))
          ]),
          Row(children:[
            Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:2),decoration:BoxDecoration(color:s.statusColor.withOpacity(0.1),borderRadius:BorderRadius.circular(20),border:Border.all(color:s.statusColor.withOpacity(0.3))),child:Text(s.statusLabel,style:GoogleFonts.nunitoSans(fontSize:9,fontWeight:FontWeight.w700,color:s.statusColor))),
            const Spacer(),
            if(s.minutos>0)Text(s.timeWorked,style:GoogleFonts.ibmPlexMono(fontSize:9,color:A.textMid)),
          ]),
        ]));
    });
}
