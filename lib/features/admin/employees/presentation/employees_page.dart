import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/themes.dart';
import '../../../../data/models/models.dart';
import '../bloc/employees_cubit.dart';

class EmployeesPage extends StatefulWidget {
  const EmployeesPage({super.key});
  @override State<EmployeesPage> createState()=>_S();
}
class _S extends State<EmployeesPage> {
  final _q=TextEditingController();
  String _dpto='',_estado='';
  Employee? _selected;
  bool _showCreate=false;

  @override void initState(){ super.initState(); context.read<EmployeesCubit>().load(); }
  @override void dispose(){ _q.dispose(); super.dispose(); }

  @override Widget build(BuildContext ctx)=>BlocConsumer<EmployeesCubit,EmployeesState>(
    listener:(ctx,s){
      if(s.success!=null) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(s.success!),backgroundColor:A.green.withOpacity(0.9),behavior:SnackBarBehavior.floating,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8)),margin:const EdgeInsets.all(16)));
      if(s.error!=null)   ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(s.error!),backgroundColor:A.red.withOpacity(0.9),behavior:SnackBarBehavior.floating,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8)),margin:const EdgeInsets.all(16)));
    },
    builder:(ctx,s)=>Scaffold(backgroundColor:A.bg,body:Stack(children:[
      SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[
          Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('Empleados',style:GoogleFonts.syne(fontSize:24,fontWeight:FontWeight.w800,color:A.textHi)),
            Text('${s.filtered.length} empleados · conectado a D1',style:GoogleFonts.nunitoSans(fontSize:13,color:A.textMid)),
          ]),
          const Spacer(),
          ElevatedButton.icon(onPressed:()=>setState(()=>_showCreate=true),icon:const Icon(Icons.add_rounded,size:18),label:const Text('Nuevo empleado')),
        ]),
        const SizedBox(height:18),
        Row(children:[
          Expanded(flex:3,child:TextField(controller:_q,onChanged:(v)=>ctx.read<EmployeesCubit>().filter(search:v,dpto:_dpto,estado:_estado),decoration:const InputDecoration(hintText:'Buscar por nombre, DNI...',prefixIcon:Icon(Icons.search_rounded,size:18)),style:GoogleFonts.nunitoSans(fontSize:13))),
          const SizedBox(width:10),
          Expanded(child:_DropFilter(label:'Dpto.',items:const ['','Desarrollo','Marketing','Ventas','Operaciones'],value:_dpto,onChanged:(v){setState(()=>_dpto=v??'');ctx.read<EmployeesCubit>().filter(search:_q.text,dpto:v,estado:_estado);})),
          const SizedBox(width:10),
          Expanded(child:_DropFilter(label:'Estado',items:const ['','activo','inactivo','vacaciones'],value:_estado,onChanged:(v){setState(()=>_estado=v??'');ctx.read<EmployeesCubit>().filter(search:_q.text,dpto:_dpto,estado:v);})),
          const SizedBox(width:10),
          IconButton(icon:const Icon(Icons.refresh_rounded,color:A.textMid),onPressed:()=>ctx.read<EmployeesCubit>().load()),
        ]),
        const SizedBox(height:16),
        if(s.loading) const Center(child:CircularProgressIndicator(color:A.blue))
        else if(s.filtered.isEmpty) Center(child:Column(children:[const SizedBox(height:60),const Icon(Icons.search_off_rounded,size:48,color:A.textLo),const SizedBox(height:12),Text('Sin resultados',style:GoogleFonts.syne(fontSize:16,color:A.textMid))]))
        else _Table(emps:s.filtered,turnos:s.turnos,onSelect:(e)=>setState(()=>_selected=e)),
      ])),
      if(_selected!=null)...[
        GestureDetector(onTap:()=>setState(()=>_selected=null),child:Container(color:Colors.black54)),
        Positioned(top:0,right:0,bottom:0,width:580,child:_Drawer(emp:_selected!,turnos:s.turnos,onClose:()=>setState(()=>_selected=null)).animate().slideX(begin:0.05,duration:280.ms,curve:Curves.easeOut)),
      ],
      if(_showCreate)...[
        GestureDetector(onTap:()=>setState(()=>_showCreate=false),child:Container(color:Colors.black54)),
        Positioned(top:0,right:0,bottom:0,width:520,child:_CreateForm(turnos:s.turnos,onClose:()=>setState(()=>_showCreate=false)).animate().slideX(begin:0.05,duration:280.ms,curve:Curves.easeOut)),
      ],
    ])),
  );
}

class _DropFilter extends StatelessWidget {
  final String label,value; final List<String> items; final ValueChanged<String?> onChanged;
  const _DropFilter({required this.label,required this.items,required this.value,required this.onChanged});
  @override Widget build(BuildContext ctx)=>DropdownButtonFormField<String>(
    value:value.isEmpty?null:value, isExpanded:true,
    decoration:InputDecoration(hintText:label),
    dropdownColor:A.elevated,
    style:GoogleFonts.nunitoSans(fontSize:13,color:A.textHi),
    items:items.map((i)=>DropdownMenuItem(value:i.isEmpty?null:i,child:Text(i.isEmpty?'Todos':i,style:GoogleFonts.nunitoSans(color:i.isEmpty?A.textMid:A.textHi)))).toList(),
    onChanged:onChanged,
  );
}

class _Table extends StatelessWidget {
  final List<Employee> emps; final List<Turno> turnos; final ValueChanged<Employee> onSelect;
  const _Table({required this.emps,required this.turnos,required this.onSelect});
  @override Widget build(BuildContext ctx)=>Container(decoration:BoxDecoration(color:A.surface,borderRadius:BorderRadius.circular(10),border:Border.all(color:A.border)),
    child:Column(children:[
      Container(padding:const EdgeInsets.symmetric(horizontal:16,vertical:12),decoration:BoxDecoration(color:A.elevated,borderRadius:const BorderRadius.only(topLeft:Radius.circular(10),topRight:Radius.circular(10))),
        child:Row(children:[
          for(final h in [('Empleado',3),('Dpto.',2),('Puesto',2),('Turno',1),('Estado',1),('',1)])
            Expanded(flex:h.$2,child:Text(h.$1,style:GoogleFonts.nunitoSans(fontSize:11,fontWeight:FontWeight.w700,color:A.textMid))),
        ])),
      ...emps.asMap().entries.map((e){
        final emp=e.value;
        final (sc,sb,sl)=switch(emp.estado){ 'activo'=>(A.green,A.green.withOpacity(0.1),'Activo'), 'vacaciones'=>(A.purple,A.purple.withOpacity(0.1),'Vacaciones'), _=>(A.red,A.red.withOpacity(0.1),'Inactivo') };
        return Container(decoration:BoxDecoration(border:Border(bottom:BorderSide(color:A.border))),
          child:InkWell(onTap:()=>onSelect(emp),child:Row(children:[
            Expanded(flex:3,child:Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:12),child:Row(children:[
              CircleAvatar(radius:16,backgroundColor:emp.color,child:Text(emp.initials,style:const TextStyle(fontSize:10,fontWeight:FontWeight.w700,color:Colors.white))),
              const SizedBox(width:10),
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(emp.fullName,style:GoogleFonts.nunitoSans(fontSize:13,fontWeight:FontWeight.w700,color:A.textHi),overflow:TextOverflow.ellipsis),
                Text(emp.email,style:GoogleFonts.nunitoSans(fontSize:11,color:A.textLo),overflow:TextOverflow.ellipsis),
              ])),
            ]))),
            Expanded(flex:2,child:Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Text(emp.departamento,style:GoogleFonts.nunitoSans(fontSize:12,color:A.textMid)))),
            Expanded(flex:2,child:Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Text(emp.puesto,style:GoogleFonts.nunitoSans(fontSize:12,color:A.textMid),overflow:TextOverflow.ellipsis))),
            Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Text(emp.turno,style:GoogleFonts.nunitoSans(fontSize:12,fontWeight:FontWeight.w700,color:A.blue)))),
            Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),decoration:BoxDecoration(color:sb,borderRadius:BorderRadius.circular(20)),child:Text(sl,style:GoogleFonts.nunitoSans(fontSize:10,fontWeight:FontWeight.w700,color:sc),textAlign:TextAlign.center)))),
            Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Icon(Icons.chevron_right_rounded,color:A.textMid,size:20))),
          ]))).animate(delay:Duration(milliseconds:e.key*20)).fadeIn(duration:200.ms);
      }),
    ]),
  );
}

class _Drawer extends StatefulWidget {
  final Employee emp; final List<Turno> turnos; final VoidCallback onClose;
  const _Drawer({required this.emp,required this.turnos,required this.onClose});
  @override State<_Drawer> createState()=>_DS();
}
class _DS extends State<_Drawer> {
  int _tab=0;
  String? _selectedTurnoId;

  @override Widget build(BuildContext ctx)=>Container(
    decoration:const BoxDecoration(color:A.surface,border:Border(left:BorderSide(color:A.border))),
    child:Column(children:[
      Container(padding:const EdgeInsets.symmetric(horizontal:20,vertical:16),decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:A.border))),
        child:Row(children:[
          CircleAvatar(radius:24,backgroundColor:widget.emp.color,child:Text(widget.emp.initials,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w700,color:Colors.white))),
          const SizedBox(width:14),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(widget.emp.fullName,style:GoogleFonts.syne(fontSize:17,fontWeight:FontWeight.w700,color:A.textHi)),
            Text('${widget.emp.puesto} · ${widget.emp.departamento}',style:GoogleFonts.nunitoSans(fontSize:12,color:A.blue)),
          ])),
          IconButton(icon:const Icon(Icons.close_rounded,color:A.textMid),onPressed:widget.onClose),
        ])),
      Row(children:[
        for(final t in ['Info','Turno','Acciones'])
          Expanded(child:InkWell(onTap:()=>setState(()=>_tab=['Info','Turno','Acciones'].indexOf(t)),child:Container(padding:const EdgeInsets.symmetric(vertical:12),decoration:BoxDecoration(border:Border(bottom:BorderSide(color:_tab==['Info','Turno','Acciones'].indexOf(t)?A.blue:Colors.transparent,width:2))),child:Text(t,textAlign:TextAlign.center,style:GoogleFonts.nunitoSans(fontSize:13,fontWeight:FontWeight.w600,color:_tab==['Info','Turno','Acciones'].indexOf(t)?A.blue:A.textMid))))),
      ]),
      Expanded(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:_tab==0?_InfoTab(emp:widget.emp):_tab==1?_TurnoTab(emp:widget.emp,turnos:widget.turnos):_AccionesTab(emp:widget.emp))),
    ]),
  );
}

class _InfoTab extends StatelessWidget {
  final Employee emp;
  const _InfoTab({required this.emp});
  @override Widget build(BuildContext ctx)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Wrap(spacing:16,runSpacing:14,children:[
      for(final f in [('DNI',emp.dni,true),('Email',emp.email,false),('Teléfono',emp.telefono,true),('Fecha alta',emp.fechaAlta,false),('Contrato',emp.tipoContrato,false),('H/semana','${emp.horasSemanales}h',true)])
        SizedBox(width:260,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(f.$1,style:GoogleFonts.nunitoSans(fontSize:10,fontWeight:FontWeight.w700,color:A.textMid,letterSpacing:0.8)),
          const SizedBox(height:4),
          Text(f.$2,style:f.$3?GoogleFonts.ibmPlexMono(fontSize:13,color:A.textHi):GoogleFonts.nunitoSans(fontSize:13,fontWeight:FontWeight.w600,color:A.textHi)),
        ])),
    ]),
  ]);
}

class _TurnoTab extends StatefulWidget {
  final Employee emp; final List<Turno> turnos;
  const _TurnoTab({required this.emp,required this.turnos});
  @override State<_TurnoTab> createState()=>_TT();
}
class _TT extends State<_TurnoTab> {
  String? _sel;
  @override Widget build(BuildContext ctx){
    _sel??= widget.turnos.where((t)=>t.nombre==widget.emp.turno).firstOrNull?.id;
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('Turno actual: ${widget.emp.turno}',style:GoogleFonts.nunitoSans(fontSize:13,color:A.textMid)),
      const SizedBox(height:16),
      Text('Cambiar turno',style:GoogleFonts.syne(fontSize:14,fontWeight:FontWeight.w700,color:A.textHi)),
      const SizedBox(height:12),
      ...widget.turnos.map((t)=>GestureDetector(onTap:()=>setState(()=>_sel=t.id),child:Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:_sel==t.id?A.blue.withOpacity(0.1):A.elevated,borderRadius:BorderRadius.circular(8),border:Border.all(color:_sel==t.id?A.blue:A.border,width:_sel==t.id?1.5:1)),child:Row(children:[
        Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(t.nombre,style:GoogleFonts.nunitoSans(fontSize:13,fontWeight:FontWeight.w700,color:_sel==t.id?A.blue:A.textHi)),Text(t.horario,style:GoogleFonts.ibmPlexMono(fontSize:12,color:A.textMid))]),
        const Spacer(),
        if(_sel==t.id)const Icon(Icons.check_circle_rounded,color:A.blue,size:20),
      ])))),
      const SizedBox(height:16),
      BlocBuilder<EmployeesCubit,EmployeesState>(builder:(ctx,s)=>SizedBox(width:double.infinity,child:ElevatedButton(
        onPressed:s.saving||_sel==null?null:()async{
          final t=widget.turnos.firstWhere((t)=>t.id==_sel);
          await ctx.read<EmployeesCubit>().asignarTurno(widget.emp.id,_sel!,t.nombre);
        },
        child:s.saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Text('Guardar turno'),
      ))),
    ]);
  }
}

class _AccionesTab extends StatelessWidget {
  final Employee emp;
  const _AccionesTab({required this.emp});
  @override Widget build(BuildContext ctx)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text('Acciones del empleado',style:GoogleFonts.syne(fontSize:14,fontWeight:FontWeight.w700,color:A.textHi)),
    const SizedBox(height:16),
    _ActionBtn('Enviar notificación',Icons.send_outlined,A.blue,(){
      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content:Text('Notificación enviada')));
    }),
    const SizedBox(height:8),
    _ActionBtn('Descargar informe',Icons.download_outlined,A.green,(){
      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content:Text('Informe generado')));
    }),
    const SizedBox(height:8),
    BlocBuilder<EmployeesCubit,EmployeesState>(builder:(ctx,s)=>_ActionBtn(
      emp.isActive?'Desactivar empleado':'Activar empleado',
      emp.isActive?Icons.block_rounded:Icons.check_circle_outline,
      emp.isActive?A.red:A.green,
      s.saving?null:()=>ctx.read<EmployeesCubit>().editar(emp.id,{'estado':emp.isActive?'inactivo':'activo'}),
    )),
  ]);
}

class _ActionBtn extends StatelessWidget {
  final String label; final IconData icon; final Color color; final VoidCallback? onTap;
  const _ActionBtn(this.label,this.icon,this.color,this.onTap);
  @override Widget build(BuildContext ctx)=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(8),child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(border:Border.all(color:color.withOpacity(0.4)),borderRadius:BorderRadius.circular(8)),child:Row(children:[Icon(icon,color:color,size:18),const SizedBox(width:10),Text(label,style:GoogleFonts.nunitoSans(fontSize:13,fontWeight:FontWeight.w600,color:color))])));
}

class _CreateForm extends StatefulWidget {
  final List<Turno> turnos; final VoidCallback onClose;
  const _CreateForm({required this.turnos,required this.onClose});
  @override State<_CreateForm> createState()=>_CF();
}
class _CF extends State<_CreateForm> {
  final _f=GlobalKey<FormState>();
  final _nombre=TextEditingController(), _apellidos=TextEditingController(), _dni=TextEditingController();
  final _email=TextEditingController(), _tel=TextEditingController(), _puesto=TextEditingController();
  String _dpto='Desarrollo', _turno='Flexible', _contrato='indefinido';

  @override void dispose(){ _nombre.dispose();_apellidos.dispose();_dni.dispose();_email.dispose();_tel.dispose();_puesto.dispose(); super.dispose(); }

  @override Widget build(BuildContext ctx)=>Container(
    decoration:const BoxDecoration(color:A.surface,border:Border(left:BorderSide(color:A.border))),
    child:Column(children:[
      Container(padding:const EdgeInsets.symmetric(horizontal:20,vertical:16),decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:A.border))),
        child:Row(children:[Text('Nuevo empleado',style:GoogleFonts.syne(fontSize:16,fontWeight:FontWeight.w700,color:A.textHi)),const Spacer(),IconButton(icon:const Icon(Icons.close_rounded,color:A.textMid),onPressed:widget.onClose)])),
      Expanded(child:SingleChildScrollView(padding:const EdgeInsets.all(20),child:Form(key:_f,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        _FRow([_FField('Nombre',_nombre,req:true),_FField('Apellidos',_apellidos,req:true)]),
        const SizedBox(height:12),
        _FRow([_FField('DNI/NIE',_dni,req:true),_FField('Teléfono',_tel)]),
        const SizedBox(height:12),
        _FField('Email corporativo',_email,req:true,full:true),
        const SizedBox(height:12),
        _FField('Puesto',_puesto,req:true,full:true),
        const SizedBox(height:12),
        _FDropdown('Departamento',['Desarrollo','Marketing','Ventas','Operaciones'],_dpto,(v)=>setState(()=>_dpto=v!)),
        const SizedBox(height:12),
        _FDropdown('Turno',['Flexible','Mañana','Tarde','Noche'],_turno,(v)=>setState(()=>_turno=v!)),
        const SizedBox(height:12),
        _FDropdown('Tipo contrato',['indefinido','temporal','prácticas'],_contrato,(v)=>setState(()=>_contrato=v!)),
        const SizedBox(height:20),
        Container(width:double.infinity,padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:A.blue.withOpacity(0.08),borderRadius:BorderRadius.circular(8),border:Border.all(color:A.blue.withOpacity(0.2))),
          child:Text('Al crearlo se mostrará su contraseña una sola vez. Cópiala para dársela.',style:GoogleFonts.nunitoSans(fontSize:12,color:A.blue))),
        const SizedBox(height:16),
        BlocBuilder<EmployeesCubit,EmployeesState>(builder:(ctx,s)=>SizedBox(width:double.infinity,child:ElevatedButton(
          onPressed:s.saving?null:()async{
            if(!(_f.currentState?.validate()??false)) return;
            final r=await ctx.read<EmployeesCubit>().crear({'nombre':_nombre.text,'apellidos':_apellidos.text,'dni':_dni.text,'email':_email.text,'telefono':_tel.text,'puesto':_puesto.text,'departamento':_dpto,'turno':_turno,'tipo_contrato':_contrato,'fecha_alta':DateTime.now().toIso8601String().substring(0,10)});
            if(r==null||!ctx.mounted) return;
            await showDialog<void>(context:ctx,barrierDismissible:false,builder:(d)=>AlertDialog(
              title:const Text('Empleado creado'),
              content:SelectableText(r['password_inicial']==null?'Ya existía un usuario con ese email: conserva su contraseña.':'Email: ${r['email']}\nContraseña: ${r['password_inicial']}\n\nNo se volverá a mostrar.'),
              actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Ya la he copiado'))],
            ));
            if(mounted) widget.onClose();
          },
          style:ElevatedButton.styleFrom(padding:const EdgeInsets.symmetric(vertical:14),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6))),
          child:s.saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Text('Crear empleado'),
        ))),
      ])))),
    ]),
  );
}

class _FRow extends StatelessWidget {
  final List<Widget> children;
  const _FRow(this.children);
  @override Widget build(BuildContext ctx)=>Row(children:children.map((c)=>Expanded(child:Padding(padding:const EdgeInsets.only(right:8),child:c))).toList());
}

class _FField extends StatelessWidget {
  final String label; final TextEditingController ctrl; final bool req,full;
  const _FField(this.label,this.ctrl,{this.req=false,this.full=false});
  @override Widget build(BuildContext ctx)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:GoogleFonts.nunitoSans(fontSize:11,fontWeight:FontWeight.w700,color:A.textMid)),const SizedBox(height:5),TextFormField(controller:ctrl,style:GoogleFonts.nunitoSans(fontSize:13,color:A.textHi),validator:req?(v)=>v==null||v.isEmpty?'Requerido':null:null,decoration:const InputDecoration())]);
}

class _FDropdown extends StatelessWidget {
  final String label; final List<String> items; final String value; final ValueChanged<String?> onChanged;
  const _FDropdown(this.label,this.items,this.value,this.onChanged);
  @override Widget build(BuildContext ctx)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:GoogleFonts.nunitoSans(fontSize:11,fontWeight:FontWeight.w700,color:A.textMid)),const SizedBox(height:5),DropdownButtonFormField<String>(value:value,isExpanded:true,decoration:const InputDecoration(),dropdownColor:A.elevated,style:GoogleFonts.nunitoSans(fontSize:13,color:A.textHi),items:items.map((i)=>DropdownMenuItem(value:i,child:Text(i))).toList(),onChanged:onChanged)]);
}
