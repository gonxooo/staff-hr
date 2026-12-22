import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../services/api_service.dart';

class DashboardState {
  final bool isLoading;
  final int activosHoy, ausenciasHoy, totalActivos, noFichados, puntualidad;
  final double horasHoy, horasExtra;
  final List<Map<String,dynamic>> horasSemana, puntualidadDpto, statusList;
  const DashboardState({this.isLoading=true,this.activosHoy=0,this.ausenciasHoy=0,this.totalActivos=0,this.noFichados=0,this.puntualidad=0,this.horasHoy=0,this.horasExtra=0,this.horasSemana=const[],this.puntualidadDpto=const[],this.statusList=const[]});
  DashboardState copyWith({bool? isLoading,int? activosHoy,int? ausenciasHoy,int? totalActivos,int? noFichados,int? puntualidad,double? horasHoy,double? horasExtra,List<Map<String,dynamic>>? horasSemana,List<Map<String,dynamic>>? puntualidadDpto,List<Map<String,dynamic>>? statusList}) =>
    DashboardState(isLoading:isLoading??this.isLoading,activosHoy:activosHoy??this.activosHoy,ausenciasHoy:ausenciasHoy??this.ausenciasHoy,totalActivos:totalActivos??this.totalActivos,noFichados:noFichados??this.noFichados,puntualidad:puntualidad??this.puntualidad,horasHoy:horasHoy??this.horasHoy,horasExtra:horasExtra??this.horasExtra,horasSemana:horasSemana??this.horasSemana,puntualidadDpto:puntualidadDpto??this.puntualidadDpto,statusList:statusList??this.statusList);
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit() : super(const DashboardState());
  Future<void> load() async {
    emit(state.copyWith(isLoading:true));
    final r = await Future.wait([Api.getKPIs(),Api.getHorasSemana(),Api.getPuntualidad(),Api.getStatusHoy()]);
    final k = r[0] as Map<String,dynamic>;
    emit(state.copyWith(
      isLoading:false,
      activosHoy:   k['activos_hoy']       as int?    ?? 0,
      ausenciasHoy: k['ausencias_hoy']      as int?    ?? 0,
      totalActivos: k['total_activos']       as int?    ?? 0,
      noFichados:   k['no_fichados']         as int?    ?? 0,
      puntualidad:  k['puntualidad_hoy']    as int?    ?? 0,
      horasHoy:     double.tryParse(k['horas_hoy']?.toString()??'0')??0,
      horasExtra:   (k['horas_extra_semana'] as num?)?.toDouble()??0,
      horasSemana:  r[1] as List<Map<String,dynamic>>,
      puntualidadDpto: r[2] as List<Map<String,dynamic>>,
      statusList:   r[3] as List<Map<String,dynamic>>,
    ));
  }
}
