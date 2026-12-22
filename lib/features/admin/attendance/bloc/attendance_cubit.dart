import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../data/models/models.dart';
import '../../../../services/api_service.dart';

class AttendanceState {
  final List<EmployeeStatus> statuses;
  final List<ClockIn> todayClocks;
  final bool loading;
  final String? error, success;
  const AttendanceState({this.statuses=const[],this.todayClocks=const[],this.loading=false,this.error,this.success});
  AttendanceState cw({List<EmployeeStatus>? statuses,List<ClockIn>? todayClocks,bool? loading,String? error,String? success}) =>
    AttendanceState(statuses:statuses??this.statuses,todayClocks:todayClocks??this.todayClocks,loading:loading??this.loading,error:error,success:success);
}

class AttendanceCubit extends Cubit<AttendanceState> {
  AttendanceCubit() : super(const AttendanceState());

  Future<void> load() async {
    emit(state.cw(loading:true));
    final results = await Future.wait([Api.getStatusHoy(), Api.getFichajes()]);
    final statuses = (results[0] as List<Map<String,dynamic>>).map(EmployeeStatus.fromJson).toList();
    final clocks   = (results[1] as List<Map<String,dynamic>>).map(ClockIn.fromJson).toList();
    emit(state.cw(loading:false, statuses:statuses, todayClocks:clocks));
  }

  Future<void> fichar(String empId, FichajeType type, {String? notas}) async {
    final r = await Api.fichar(empId, _typeStr(type), notas:notas);
    if (r['ok'] != true) { emit(state.cw(error:r['error']??'Error')); return; }
    final newStatuses = state.statuses.map((s) {
      if (s.empleadoId != empId) return s;
      return EmployeeStatus(empleadoId:s.empleadoId, nombre:s.nombre, departamento:s.departamento, turno:s.turno,
        status: switch(type){ FichajeType.entrada=>WorkerStatus.working, FichajeType.iniciopausa=>WorkerStatus.pause, FichajeType.finpausa=>WorkerStatus.working, FichajeType.salida=>WorkerStatus.left },
        entradaHoy: type==FichajeType.entrada ? DateTime.now() : s.entradaHoy,
        minutos: s.minutos,
      );
    }).toList();
    final d = r['data'] as Map<String,dynamic>? ?? {};
    final newClock = ClockIn(id:d['id']??'local-${DateTime.now().millisecondsSinceEpoch}', empleadoId:empId, type:type, timestamp:DateTime.now(), metodo:'web');
    emit(state.cw(statuses:newStatuses, todayClocks:[...state.todayClocks, newClock], success:'Fichaje registrado ✓'));
  }

  Future<bool> editarFichaje(String id, String ts) async {
    final ok = await Api.editarFichaje(id, ts);
    if (ok) await load();
    return ok;
  }

  Future<bool> eliminarFichaje(String id) async {
    final ok = await Api.eliminarFichaje(id);
    if (ok) await load();
    return ok;
  }

  String _typeStr(FichajeType t) => switch(t){ FichajeType.entrada=>'entrada', FichajeType.iniciopausa=>'iniciopausa', FichajeType.finpausa=>'finpausa', FichajeType.salida=>'salida' };
}

extension on int { int get ms => this; }
