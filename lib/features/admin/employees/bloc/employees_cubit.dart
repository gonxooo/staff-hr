import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../data/models/models.dart';
import '../../../../services/api_service.dart';

class EmployeesState {
  final List<Employee> all, filtered;
  final List<Turno> turnos;
  final bool loading, saving;
  final String search, dptoFilter, estadoFilter;
  final String? error, success;
  const EmployeesState({this.all=const[],this.filtered=const[],this.turnos=const[],this.loading=false,this.saving=false,this.search='',this.dptoFilter='',this.estadoFilter='',this.error,this.success});
  EmployeesState cw({List<Employee>? all,List<Employee>? filtered,List<Turno>? turnos,bool? loading,bool? saving,String? search,String? dptoFilter,String? estadoFilter,String? error,String? success}) =>
    EmployeesState(all:all??this.all,filtered:filtered??this.filtered,turnos:turnos??this.turnos,loading:loading??this.loading,saving:saving??this.saving,search:search??this.search,dptoFilter:dptoFilter??this.dptoFilter,estadoFilter:estadoFilter??this.estadoFilter,error:error,success:success);
}

class EmployeesCubit extends Cubit<EmployeesState> {
  EmployeesCubit() : super(const EmployeesState());

  Future<void> load() async {
    emit(state.cw(loading:true));
    final results = await Future.wait([Api.getEmpleados(), Api.getTurnos()]);
    final emps   = (results[0] as List<Map<String,dynamic>>).map(Employee.fromJson).toList();
    final turnos = (results[1] as List<Map<String,dynamic>>).map(Turno.fromJson).toList();
    emit(state.cw(loading:false, all:emps, filtered:emps, turnos:turnos));
  }

  void filter({String? search, String? dpto, String? estado}) {
    final q = (search ?? state.search).toLowerCase();
    final d = dpto   ?? state.dptoFilter;
    final e = estado ?? state.estadoFilter;
    final f = state.all.where((emp) {
      final mQ = q.isEmpty || emp.fullName.toLowerCase().contains(q) || emp.dni.contains(q) || emp.email.contains(q);
      final mD = d.isEmpty || emp.departamento == d;
      final mE = e.isEmpty || emp.estado == e;
      return mQ && mD && mE;
    }).toList();
    emit(state.cw(filtered:f, search:search??state.search, dptoFilter:d, estadoFilter:e));
  }

  /// Devuelve el empleado creado (con su contraseña inicial) o null si falla.
  Future<Map<String,dynamic>?> crear(Map<String,dynamic> data) async {
    emit(state.cw(saving:true));
    final r = await Api.createEmpleado(data);
    if (r == null) { emit(state.cw(saving:false, error:'Error al crear empleado')); return null; }
    await load();
    emit(state.cw(saving:false, success:'✅ Empleado creado'));
    return r;
  }

  Future<bool> editar(String id, Map<String,dynamic> data) async {
    emit(state.cw(saving:true));
    final ok = await Api.updateEmpleado(id, data);
    if (!ok) { emit(state.cw(saving:false, error:'Error al actualizar')); return false; }
    await load();
    emit(state.cw(saving:false, success:'✅ Empleado actualizado'));
    return true;
  }

  Future<bool> asignarTurno(String empId, String turnoId, String turnoNombre) async {
    emit(state.cw(saving:true));
    final ok = await Api.asignarTurno(empId, turnoId, turnoNombre);
    if (!ok) { emit(state.cw(saving:false, error:'Error al asignar turno')); return false; }
    await load();
    emit(state.cw(saving:false, success:'✅ Turno "$turnoNombre" asignado'));
    return true;
  }

  Future<bool> crearTurno(Map<String,dynamic> data) async {
    final ok = await Api.crearTurno(data);
    if (ok) await load();
    return ok;
  }

  Future<bool> editarTurno(String id, Map<String,dynamic> data) async {
    final ok = await Api.editarTurno(id, data);
    if (ok) await load();
    return ok;
  }
}
