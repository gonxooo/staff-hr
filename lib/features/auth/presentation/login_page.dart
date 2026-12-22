import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/themes.dart';
import '../bloc/auth_cubit.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override State<LoginPage> createState()=>_S();
}
class _S extends State<LoginPage> {
  final _eCtrl=TextEditingController();
  final _pCtrl=TextEditingController();
  bool _obs=true, _isAdmin=true;

  @override void dispose(){ _eCtrl.dispose(); _pCtrl.dispose(); super.dispose(); }

  void _toggle(){ setState(()=>_isAdmin=!_isAdmin); }

  @override Widget build(BuildContext ctx) => BlocListener<AuthCubit,AuthState>(
    listener:(ctx,s){ if(s.isAuthenticated) ctx.go(s.session!.isAdmin?'/dashboard':'/mi-portal'); },
    child:Scaffold(
      backgroundColor:_isAdmin?A.bg:W.bg,
      body:Center(child:SingleChildScrollView(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),child:Padding(padding:const EdgeInsets.all(28),
        child:_isAdmin ? _AdminLogin(eCtrl:_eCtrl,pCtrl:_pCtrl,obs:_obs,toggleObs:()=>setState(()=>_obs=!_obs),onLogin:()=>ctx.read<AuthCubit>().login(_eCtrl.text,_pCtrl.text),toggle:_toggle)
                       : _WorkerLogin(eCtrl:_eCtrl,pCtrl:_pCtrl,obs:_obs,toggleObs:()=>setState(()=>_obs=!_obs),onLogin:()=>ctx.read<AuthCubit>().login(_eCtrl.text,_pCtrl.text),toggle:_toggle),
      )))),
    ),
  );
}

class _AdminLogin extends StatelessWidget {
  final TextEditingController eCtrl,pCtrl; final bool obs; final VoidCallback toggleObs,onLogin,toggle;
  const _AdminLogin({required this.eCtrl,required this.pCtrl,required this.obs,required this.toggleObs,required this.onLogin,required this.toggle});
  @override Widget build(BuildContext ctx)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Container(width:42,height:42,decoration:BoxDecoration(color:A.blue,borderRadius:BorderRadius.circular(10)),child:const Icon(Icons.schedule_rounded,color:Colors.white,size:22)),const SizedBox(width:12),Text('Staff',style:GoogleFonts.syne(fontSize:26,fontWeight:FontWeight.w800,color:A.textHi))]).animate().fadeIn(duration:300.ms),
    const SizedBox(height:28),
    Text('Panel de Administración',style:GoogleFonts.syne(fontSize:20,fontWeight:FontWeight.w700,color:A.textHi)),
    const SizedBox(height:4),
    Text('Accede con tu cuenta',style:GoogleFonts.nunitoSans(fontSize:13,color:A.textMid)),
    const SizedBox(height:24),
    _Label('Email',dark:true), const SizedBox(height:6),
    TextField(controller:eCtrl,style:GoogleFonts.nunitoSans(fontSize:14,color:A.textHi),decoration:InputDecoration(prefixIcon:const Icon(Icons.email_outlined,size:18,color:A.textMid),hintText:'admin@staff.com')),
    const SizedBox(height:14),
    _Label('Contraseña',dark:true), const SizedBox(height:6),
    TextField(controller:pCtrl,obscureText:obs,onSubmitted:(_)=>onLogin(),style:GoogleFonts.nunitoSans(fontSize:14,color:A.textHi),decoration:InputDecoration(prefixIcon:const Icon(Icons.lock_outline,size:18,color:A.textMid),hintText:'••••••••',suffixIcon:IconButton(icon:Icon(obs?Icons.visibility_outlined:Icons.visibility_off_outlined,size:18,color:A.textMid),onPressed:toggleObs))),
    const SizedBox(height:16),
    BlocBuilder<AuthCubit,AuthState>(builder:(ctx,s)=>Column(children:[
      if(s.error!=null)Container(width:double.infinity,padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:A.red.withOpacity(0.1),borderRadius:BorderRadius.circular(6),border:Border.all(color:A.red.withOpacity(0.3))),child:Text(s.error!,style:GoogleFonts.nunitoSans(fontSize:12,color:A.red))),
      if(s.error!=null)const SizedBox(height:10),
      SizedBox(width:double.infinity,child:ElevatedButton(onPressed:s.isLoading?null:onLogin,style:ElevatedButton.styleFrom(backgroundColor:A.blue,padding:const EdgeInsets.symmetric(vertical:14),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6))),
        child:s.isLoading?const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):Text('Entrar',style:GoogleFonts.syne(fontSize:14,fontWeight:FontWeight.w700,color:Colors.white)))),
    ])),
    const SizedBox(height:14),
    Center(child:GestureDetector(onTap:toggle,child:Text('¿Eres trabajador? Accede aquí →',style:GoogleFonts.nunitoSans(fontSize:13,color:A.blue,decoration:TextDecoration.underline)))),
  ]);
}

class _WorkerLogin extends StatelessWidget {
  final TextEditingController eCtrl,pCtrl; final bool obs; final VoidCallback toggleObs,onLogin,toggle;
  const _WorkerLogin({required this.eCtrl,required this.pCtrl,required this.obs,required this.toggleObs,required this.onLogin,required this.toggle});
  @override Widget build(BuildContext ctx)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Container(width:42,height:42,decoration:BoxDecoration(color:W.blue,borderRadius:BorderRadius.circular(10)),child:const Icon(Icons.schedule_rounded,color:Colors.white,size:22)),const SizedBox(width:12),Text('Staff',style:GoogleFonts.inter(fontSize:26,fontWeight:FontWeight.w700,color:W.textHi))]).animate().fadeIn(duration:300.ms),
    const SizedBox(height:28),
    Text('Mi portal',style:GoogleFonts.inter(fontSize:20,fontWeight:FontWeight.w700,color:W.textHi)),
    const SizedBox(height:4),
    Text('Accede a tu área personal',style:GoogleFonts.inter(fontSize:13,color:W.textMid)),
    const SizedBox(height:24),
    _Label('Email'), const SizedBox(height:6),
    TextField(controller:eCtrl,style:GoogleFonts.inter(fontSize:14),decoration:InputDecoration(prefixIcon:const Icon(Icons.email_outlined,size:18),hintText:'tu@staff.com')),
    const SizedBox(height:14),
    _Label('Contraseña'), const SizedBox(height:6),
    TextField(controller:pCtrl,obscureText:obs,onSubmitted:(_)=>onLogin(),style:GoogleFonts.inter(fontSize:14),decoration:InputDecoration(prefixIcon:const Icon(Icons.lock_outline,size:18),hintText:'••••••••',suffixIcon:IconButton(icon:Icon(obs?Icons.visibility_outlined:Icons.visibility_off_outlined,size:18),onPressed:toggleObs))),
    const SizedBox(height:16),
    BlocBuilder<AuthCubit,AuthState>(builder:(ctx,s)=>Column(children:[
      if(s.error!=null)Container(width:double.infinity,padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:W.red.withOpacity(0.08),borderRadius:BorderRadius.circular(8),border:Border.all(color:W.red.withOpacity(0.3))),child:Text(s.error!,style:GoogleFonts.inter(fontSize:12,color:W.red))),
      if(s.error!=null)const SizedBox(height:10),
      SizedBox(width:double.infinity,child:ElevatedButton(onPressed:s.isLoading?null:onLogin,style:ElevatedButton.styleFrom(backgroundColor:W.blue,padding:const EdgeInsets.symmetric(vertical:14),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8))),
        child:s.isLoading?const SizedBox(width:20,height:20,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):Text('Entrar',style:GoogleFonts.inter(fontSize:14,fontWeight:FontWeight.w600,color:Colors.white)))),
    ])),
    const SizedBox(height:14),
    Center(child:GestureDetector(onTap:toggle,child:Text('¿Eres administrador? Accede aquí →',style:GoogleFonts.inter(fontSize:13,color:W.textMid,decoration:TextDecoration.underline)))),
  ]);
}

class _Label extends StatelessWidget {
  final String t; final bool dark;
  const _Label(this.t,{this.dark=false});
  @override Widget build(BuildContext ctx)=>Text(t,style:dark?GoogleFonts.nunitoSans(fontSize:11,fontWeight:FontWeight.w700,color:A.textMid,letterSpacing:0.5):GoogleFonts.inter(fontSize:12,fontWeight:FontWeight.w500,color:W.textMid));
}
