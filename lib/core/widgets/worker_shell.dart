import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/themes.dart';
import '../../features/auth/bloc/auth_cubit.dart';
import '../../features/worker/home/bloc/worker_cubit.dart';

class WorkerShell extends StatefulWidget {
  final Widget child;
  const WorkerShell({super.key,required this.child});
  @override State<WorkerShell> createState()=>_S();
}
class _S extends State<WorkerShell> {
  @override void initState(){
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_){
      final empId = context.read<AuthCubit>().state.session?.empleadoId;
      if(empId!=null) context.read<WorkerCubit>().load(empId);
    });
  }

  @override Widget build(BuildContext ctx) {
    final loc   = GoRouterState.of(ctx).matchedLocation;
    final auth  = ctx.watch<AuthCubit>().state;
    final nombre= auth.session?.nombre ?? 'Empleado';
    final ini   = nombre.split(' ').map((w)=>w.isNotEmpty?w[0]:'').take(2).join().toUpperCase();
    final unread= ctx.watch<WorkerCubit>().state.unread;

    return Scaffold(backgroundColor:W.bg,body:Column(children:[
      Container(height:60,padding:const EdgeInsets.symmetric(horizontal:20),
        decoration:BoxDecoration(color:W.surface,border:Border(bottom:BorderSide(color:W.border))),
        child:Row(children:[
          Container(width:32,height:32,decoration:BoxDecoration(color:W.blue,borderRadius:BorderRadius.circular(8)),child:const Icon(Icons.schedule_rounded,color:Colors.white,size:18)),
          const SizedBox(width:10),
          Text('Staff',style:GoogleFonts.inter(fontSize:17,fontWeight:FontWeight.w700,color:W.textHi)),
          const Spacer(),
          if(unread>0)Stack(children:[
            IconButton(icon:const Icon(Icons.notifications_outlined,color:W.textMid),onPressed:()=>ctx.go('/mi-portal')),
            Positioned(right:8,top:8,child:Container(width:8,height:8,decoration:BoxDecoration(color:W.red,shape:BoxShape.circle,border:Border.all(color:W.surface,width:1.5)))),
          ]),
          CircleAvatar(radius:16,backgroundColor:W.blue,child:Text(ini,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w600,color:Colors.white))),
          const SizedBox(width:8),
          Text(nombre.split(' ').first,style:GoogleFonts.inter(fontSize:13,fontWeight:FontWeight.w500,color:W.textHi)),
          const SizedBox(width:12),
          GestureDetector(onTap:(){ ctx.read<AuthCubit>().logout(); ctx.go('/login'); },
            child:Text('Salir',style:GoogleFonts.inter(fontSize:12,color:W.textMid))),
        ])),
      Expanded(child:widget.child),
      Container(decoration:BoxDecoration(color:W.surface,border:Border(top:BorderSide(color:W.border))),
        child:Row(children:[
          for(final n in [('/mi-portal','Inicio',Icons.home_outlined,Icons.home_rounded),('/mi-perfil',   'Mi perfil', Icons.person_outline_rounded,    Icons.person_rounded),
              ('/mi-historial','Historial',Icons.history_outlined,Icons.history_rounded),('/mi-ausencias','Ausencias',Icons.beach_access_outlined,Icons.beach_access_rounded),('/mi-chat',     'Chat',      Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded),
              ('/mi-horario','Mi turno',Icons.schedule_outlined,Icons.schedule_rounded)])
            Expanded(child:InkWell(onTap:()=>ctx.go(n.$1),child:Container(padding:const EdgeInsets.symmetric(vertical:10),child:Column(mainAxisSize:MainAxisSize.min,children:[
              Icon(loc==n.$1?n.$4:n.$3,size:22,color:loc==n.$1?W.blue:W.textLo),
              const SizedBox(height:2),
              Text(n.$2,style:GoogleFonts.inter(fontSize:10,fontWeight:FontWeight.w500,color:loc==n.$1?W.blue:W.textLo)),
            ])))),
        ])),
    ]));
  }
}
