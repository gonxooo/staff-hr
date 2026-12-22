import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../data/models/models.dart';
import '../../../../services/api_service.dart';

class AusenciasState {
  final List<Absence> all;
  final bool loading, saving;
  final String filtro;
  final String? error, success;
  const AusenciasState({this.all=const[],this.loading=false,this.saving=false,this.filtro='todos',this.error,this.success});
  List<Absence> get filtered => filtro=='todos' ? all : all.where((a)=>a.estado==filtro).toList();
  int get pendientes => all.where((a)=>a.estado=='pendiente').length;
  AusenciasState cw({List<Absence>? all,bool? loading,bool? saving,String? filtro,String? error,String? success}) =>
    AusenciasState(all:all??this.all,loading:loading??this.loading,saving:saving??this.saving,filtro:filtro??this.filtro,error:error,success:success);
}

class AusenciasCubit extends Cubit<AusenciasState> {
  AusenciasCubit() : super(const AusenciasState());

  Future<void> load() async {
    emit(state.cw(loading:true));
    final rows = await Api.getAusencias();
    emit(state.cw(loading:false, all:rows.map(Absence.fromJson).toList()));
  }

  void setFiltro(String f) => emit(state.cw(filtro:f));

  Future<void> aprobar(String id) async {
    emit(state.cw(saving:true));
    final ok = await Api.aprobarAusencia(id);
    if (!ok) { emit(state.cw(saving:false, error:'Error al aprobar')); return; }
    final updated = state.all.map((a) => a.id==id ? Absence(id:a.id,empleadoId:a.empleadoId,tipo:a.tipo,fechaInicio:a.fechaInicio,fechaFin:a.fechaFin,estado:'aprobada',motivo:a.motivo,aprobadoPor:'Admin',nombreEmpleado:a.nombreEmpleado,departamento:a.departamento,createdAt:a.createdAt) : a).toList();
    emit(state.cw(saving:false, all:updated, success:'✅ Ausencia aprobada. Empleado notificado.'));
  }

  Future<void> rechazar(String id, {String? motivo}) async {
    emit(state.cw(saving:true));
    final ok = await Api.rechazarAusencia(id, motivo:motivo);
    if (!ok) { emit(state.cw(saving:false, error:'Error al rechazar')); return; }
    final updated = state.all.map((a) => a.id==id ? Absence(id:a.id,empleadoId:a.empleadoId,tipo:a.tipo,fechaInicio:a.fechaInicio,fechaFin:a.fechaFin,estado:'rechazada',motivo:a.motivo,aprobadoPor:'Admin',nombreEmpleado:a.nombreEmpleado,departamento:a.departamento,createdAt:a.createdAt) : a).toList();
    emit(state.cw(saving:false, all:updated, success:'❌ Ausencia rechazada. Empleado notificado.'));
  }

  Future<void> eliminar(String id) async {
    await Api.eliminarAusencia(id);
    emit(state.cw(all:state.all.where((a)=>a.id!=id).toList()));
  }
}
