import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../data/models/models.dart';
import '../../../../services/api_service.dart';

class WorkerState {
  final Employee? employee;
  final EmployeeStatus? status;
  final List<ClockIn> todayClocks;
  final List<Absence> absences;
  final List<AppNotification> notifs;
  final Map<String,dynamic> calendarData;
  final bool loading, clocking, saving;
  final String? error, success;

  const WorkerState({this.employee,this.status,this.todayClocks=const[],this.absences=const[],this.notifs=const[],this.calendarData=const{},this.loading=false,this.clocking=false,this.saving=false,this.error,this.success});

  int get unread => notifs.where((n)=>!n.leida).length;

  WorkerState cw({Employee? employee,EmployeeStatus? status,List<ClockIn>? todayClocks,List<Absence>? absences,List<AppNotification>? notifs,Map<String,dynamic>? calendarData,bool? loading,bool? clocking,bool? saving,String? error,String? success}) =>
    WorkerState(employee:employee??this.employee,status:status??this.status,todayClocks:todayClocks??this.todayClocks,absences:absences??this.absences,notifs:notifs??this.notifs,calendarData:calendarData??this.calendarData,loading:loading??this.loading,clocking:clocking??this.clocking,saving:saving??this.saving,error:error,success:success);
}

class WorkerCubit extends Cubit<WorkerState> {
  String? _empId;
  WorkerCubit() : super(const WorkerState());

  Future<void> load(String empId) async {
    _empId = empId;
    emit(state.cw(loading:true));
    final mes = DateTime.now().toIso8601String().substring(0,7);
    final results = await Future.wait([
      Api.getEmpleado(empId),
      Api.getFichajes(empId:empId),
      Api.getAusencias(empId:empId),
      Api.getNotifs(destId:empId),
      Api.getStatusHoy(),
      Api.getCalendario(empId, mes),
    ]);

    final empData  = results[0] as Map<String,dynamic>?;
    if (empData == null) { emit(state.cw(loading:false, error:'No se pudo cargar el perfil')); return; }

    final emp      = Employee.fromJson(empData);
    final clocks   = (results[1] as List<Map<String,dynamic>>).map(ClockIn.fromJson).toList();
    final absences = (results[2] as List<Map<String,dynamic>>).map(Absence.fromJson).toList();
    final notifs   = (results[3] as List<Map<String,dynamic>>).map(AppNotification.fromJson).toList();
    final statRows = results[4] as List<Map<String,dynamic>>;
    final calData  = results[5] as Map<String,dynamic>;

    final stRow = statRows.cast<Map<String,dynamic>?>().firstWhere((r)=>r?['empleado_id']==empId, orElse:()=>null);
    final status = stRow != null ? EmployeeStatus.fromJson(stRow) : EmployeeStatus(empleadoId:empId, nombre:emp.fullName, departamento:emp.departamento, turno:emp.turno, status:WorkerStatus.notClocked);

    emit(state.cw(loading:false, employee:emp, status:status, todayClocks:clocks, absences:absences, notifs:notifs, calendarData:calData));
  }

  Future<void> fichar(FichajeType type) async {
    if (_empId == null || state.clocking) return;
    emit(state.cw(clocking:true, error:null));
    final typeStr = switch(type){ FichajeType.entrada=>'entrada', FichajeType.iniciopausa=>'iniciopausa', FichajeType.finpausa=>'finpausa', FichajeType.salida=>'salida' };
    final r = await Api.fichar(_empId!, typeStr);
    if (r['ok'] != true) { emit(state.cw(clocking:false, error:r['error']??'Error al fichar')); return; }

    final newStatus = EmployeeStatus(empleadoId:_empId!, nombre:state.employee?.fullName??'', departamento:state.employee?.departamento??'', turno:state.employee?.turno??'',
      status: switch(type){ FichajeType.entrada=>WorkerStatus.working, FichajeType.iniciopausa=>WorkerStatus.pause, FichajeType.finpausa=>WorkerStatus.working, FichajeType.salida=>WorkerStatus.left },
      entradaHoy: type==FichajeType.entrada ? DateTime.now() : state.status?.entradaHoy,
      minutos: state.status?.minutos ?? 0,
    );
    final d = r['data'] as Map<String,dynamic>? ?? {};
    final nc = ClockIn(id:d['id']??'local-${DateTime.now().millisecondsSinceEpoch}', empleadoId:_empId!, type:type, timestamp:DateTime.now(), metodo:'web');
    final typeLabel = switch(type){ FichajeType.entrada=>'Entrada', FichajeType.iniciopausa=>'Inicio pausa', FichajeType.finpausa=>'Fin pausa', FichajeType.salida=>'Salida' };
    emit(state.cw(clocking:false, status:newStatus, todayClocks:[...state.todayClocks, nc], success:'$typeLabel registrada ✓'));
  }

  Future<void> solicitarAusencia({required String tipo, required String fechaInicio, required String fechaFin, required String motivo}) async {
    if (_empId == null) return;
    emit(state.cw(saving:true, error:null));
    final r = await Api.crearAusencia({'empleado_id':_empId, 'tipo':tipo, 'fecha_inicio':fechaInicio, 'fecha_fin':fechaFin, 'motivo':motivo});
    if (r['ok'] != true) { emit(state.cw(saving:false, error:r['error']??'Error')); return; }
    final d = r['data'] as Map<String,dynamic>? ?? {};
    final nueva = Absence(id:d['id']??'local-${DateTime.now().millisecondsSinceEpoch}', empleadoId:_empId!, tipo:tipo, fechaInicio:fechaInicio, fechaFin:fechaFin, estado:'pendiente', motivo:motivo, createdAt:DateTime.now().toIso8601String());
    emit(state.cw(saving:false, absences:[...state.absences, nueva], success:'✅ Solicitud enviada. El admin la revisará pronto.'));
  }

  Future<void> reloadNotifs() async {
    if (_empId == null) return;
    final rows = await Api.getNotifs(destId:_empId);
    emit(state.cw(notifs:rows.map(AppNotification.fromJson).toList()));
  }

  Future<void> marcarLeida(String id) async {
    await Api.marcarLeida(id);
    emit(state.cw(notifs:state.notifs.map((n)=>n.id==id?n.markRead():n).toList()));
  }

  Future<void> marcarTodasLeidas() async {
    if (_empId == null) return;
    await Api.marcarTodasLeidas(_empId!);
    emit(state.cw(notifs:state.notifs.map((n)=>n.markRead()).toList()));
  }
}
