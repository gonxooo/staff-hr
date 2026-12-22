import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/theme/themes.dart';
import '../../../../services/api_service.dart';
import '../bloc/dashboard_cubit.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Map<String,dynamic> _comp = {};
  List<Map<String,dynamic>> _alertas = [];
  bool _loadingExtra = true;

  @override void initState() { super.initState(); context.read<DashboardCubit>().load(); _loadExtra(); }

  Future<void> _loadExtra() async {
    setState(() => _loadingExtra = true);
    final r1 = await Api.getComparativas();
    final r2 = await Api.getAlertas();
    setState(() {
      _comp = r1;
      _alertas = r2['alertas'] is List ? List<Map<String,dynamic>>.from(r2['alertas']) : [];
      _loadingExtra = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (ctx, s) {
        return Scaffold(
          backgroundColor: A.bg,
          body: s.isLoading
            ? const Center(child: CircularProgressIndicator(color: A.blue))
            : RefreshIndicator(
                onRefresh: () async { ctx.read<DashboardCubit>().load(); await _loadExtra(); },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _header(ctx),
                    const SizedBox(height: 20),
                    _kpis(s).animate().fadeIn(duration: 300.ms),
                    const SizedBox(height: 14),
                    if (!_loadingExtra && _comp.isNotEmpty) ...[
                      _comparativas().animate().fadeIn(delay: 100.ms),
                      const SizedBox(height: 14),
                    ],
                    LayoutBuilder(builder: (_, c) {
                      if (c.maxWidth > 700) return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(flex: 3, child: _horasChart(s.horasSemana)),
                        const SizedBox(width: 14),
                        Expanded(flex: 2, child: _alertasPanel()),
                      ]);
                      return Column(children: [_horasChart(s.horasSemana), const SizedBox(height: 14), _alertasPanel()]);
                    }).animate().fadeIn(delay: 150.ms),
                    const SizedBox(height: 14),
                    LayoutBuilder(builder: (_, c) {
                      if (c.maxWidth > 700) return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(flex: 2, child: _dptoChart(s.puntualidadDpto)),
                        const SizedBox(width: 14),
                        Expanded(flex: 1, child: _topPuntual()),
                      ]);
                      return Column(children: [_dptoChart(s.puntualidadDpto), const SizedBox(height: 14), _topPuntual()]);
                    }).animate().fadeIn(delay: 200.ms),
                    const SizedBox(height: 14),
                    _trabajando(s.statusList).animate().fadeIn(delay: 250.ms),
                  ]),
                ),
              ),
        );
      },
    );
  }

  Widget _header(BuildContext ctx) => Row(children: [
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Dashboard', style: GoogleFonts.syne(fontSize: 26, fontWeight: FontWeight.w800, color: A.textHi)),
      Text('Datos en tiempo real de Cloudflare D1', style: GoogleFonts.nunitoSans(fontSize: 13, color: A.textMid)),
    ]),
    const Spacer(),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: A.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: A.green.withOpacity(0.3))),
      child: Row(children: [
        Container(width: 7, height: 7, decoration: const BoxDecoration(color: A.green, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text('EN VIVO', style: GoogleFonts.ibmPlexMono(fontSize: 11, fontWeight: FontWeight.w700, color: A.green, letterSpacing: 1)),
      ]),
    ),
    const SizedBox(width: 8),
    IconButton(icon: const Icon(Icons.refresh_rounded, color: A.textMid), onPressed: () { ctx.read<DashboardCubit>().load(); _loadExtra(); }),
  ]);

  Widget _kpis(DashboardState s) {
    final items = [
      ('Activos hoy',   '${s.activosHoy}',   'de ${s.totalActivos}', A.green,  Icons.people_outline_rounded),
      ('Horas hoy',     '${s.horasHoy}h',    '100% puntualidad',      A.blue,   Icons.schedule_rounded),
      ('Ausencias hoy', '${s.ausenciasHoy}', 'aprobadas',              A.red,    Icons.event_busy_outlined),
      ('No fichados',   '${s.noFichados}',   'de ${s.totalActivos}',  A.orange, Icons.warning_amber_outlined),
    ];
    return Row(children: items.asMap().entries.map((e) {
      final it = e.value;
      final color = it.$4;
      return Expanded(child: Container(
        margin: EdgeInsets.only(left: e.key > 0 ? 10 : 0),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 32, height: 32, decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Icon(it.$5, color: color, size: 17)),
            const Spacer(),
            Text(it.$3, style: GoogleFonts.nunitoSans(fontSize: 10, color: color)),
          ]),
          const SizedBox(height: 8),
          Text(it.$2, style: GoogleFonts.syne(fontSize: 26, fontWeight: FontWeight.w800, color: A.textHi)),
          Text(it.$1, style: GoogleFonts.nunitoSans(fontSize: 11, color: A.textMid)),
        ]),
      ));
    }).toList());
  }

  Widget _comparativas() {
    final cambio = (_comp['cambio_porcentaje'] as num?)?.toInt() ?? 0;
    final dias   = (_comp['dias_activos']      as num?)?.toInt() ?? 0;
    final top    = _comp['top_puntual']        as Map<String,dynamic>?;
    final masAus = _comp['mas_ausencias_dpto'] as Map<String,dynamic>?;
    final isUp   = cambio >= 0;
    return Row(children: [
      Expanded(child: _CompCard(
        icon:  Icon(isUp ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: isUp ? A.green : A.red, size: 22),
        title: '${isUp ? "+" : ""}$cambio% actividad',
        sub:   'vs mes anterior',
        color: isUp ? A.green : A.red,
      )),
      const SizedBox(width: 10),
      Expanded(child: _CompCard(icon: const Icon(Icons.calendar_today_outlined, color: A.blue, size: 20), title: '$dias días activos', sub: 'este mes', color: A.blue)),
      if (top != null) ...[
        const SizedBox(width: 10),
        Expanded(child: _CompCard(icon: const Text('🏆', style: TextStyle(fontSize: 22)), title: '${top['nombre'] ?? ''} ${top['apellidos'] ?? ''}', sub: '${top['dias'] ?? 0} días · más puntual', color: A.green)),
      ],
      if (masAus != null) ...[
        const SizedBox(width: 10),
        Expanded(child: _CompCard(icon: const Icon(Icons.business_outlined, color: A.red, size: 20), title: masAus['departamento'] as String? ?? '', sub: '${masAus['total_ausencias'] ?? 0} ausencias', color: A.red)),
      ],
    ]);
  }

  Widget _horasChart(List<Map<String,dynamic>> data) => Container(
    height: 220, padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Horas trabajadas esta semana', style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: A.textHi)),
      const SizedBox(height: 10),
      Expanded(child: data.isEmpty
        ? Center(child: Text('Sin datos', style: GoogleFonts.nunitoSans(color: A.textMid)))
        : LineChart(LineChartData(
          gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: A.border, strokeWidth: 1)),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 22, getTitlesWidget: (v, _) {
              final i = v.toInt(); if (i < 0 || i >= data.length) return const SizedBox();
              return Text(data[i]['dia'] as String? ?? '', style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid));
            })),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, getTitlesWidget: (v, _) => Text('${v.toInt()}h', style: GoogleFonts.nunitoSans(fontSize: 9, color: A.textLo)))),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [LineChartBarData(
            spots: data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), (e.value['horas'] as num?)?.toDouble() ?? 0)).toList(),
            isCurved: true, color: A.blue, barWidth: 3,
            dotData: FlDotData(show: true, getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(radius: 4, color: A.blue, strokeWidth: 0)),
            belowBarData: BarAreaData(show: true, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [A.blue.withOpacity(0.2), A.blue.withOpacity(0)])),
          )],
        )),
      ),
    ]),
  );

  Widget _alertasPanel() => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Alertas', style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: A.textHi)),
        const Spacer(),
        if (_alertas.isNotEmpty) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: A.red.withOpacity(0.1), borderRadius: BorderRadius.circular(20)), child: Text('${_alertas.length}', style: GoogleFonts.nunitoSans(fontSize: 11, fontWeight: FontWeight.w700, color: A.red))),
      ]),
      const SizedBox(height: 10),
      if (_loadingExtra) const Center(child: CircularProgressIndicator(color: A.blue, strokeWidth: 2))
      else if (_alertas.isEmpty)
        Row(children: [const Icon(Icons.check_circle_outline_rounded, color: A.green, size: 18), const SizedBox(width: 8), Text('Todo en orden', style: GoogleFonts.nunitoSans(fontSize: 12, color: A.green))])
      else
        Column(children: _alertas.take(5).map((a) {
          final nivel = a['nivel'] as String? ?? 'info';
          final color = switch(nivel) { 'danger' => A.red, 'warning' => A.orange, _ => A.blue };
          final tipo  = a['tipo']  as String? ?? '';
          final icon  = switch(tipo) { 'sin_fichar' => Icons.person_off_outlined, 'ausencias_pendientes' => Icons.pending_actions_outlined, 'horas_extra' => Icons.timer_outlined, _ => Icons.info_outline_rounded };
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withOpacity(0.06), borderRadius: BorderRadius.circular(8), border: Border.all(color: color.withOpacity(0.2))),
            child: Row(children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a['titulo'] as String? ?? '', style: GoogleFonts.nunitoSans(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
                Text(a['descripcion'] as String? ?? '', style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid), maxLines: 2, overflow: TextOverflow.ellipsis),
              ])),
            ]),
          );
        }).toList()),
    ]),
  );

  Widget _dptoChart(List<Map<String,dynamic>> data) => Container(
    height: 200, padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Puntualidad por departamento', style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: A.textHi)),
      const SizedBox(height: 10),
      Expanded(child: data.isEmpty
        ? Center(child: Text('Sin datos', style: GoogleFonts.nunitoSans(color: A.textMid)))
        : BarChart(BarChartData(
          alignment: BarChartAlignment.spaceAround,
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 20, getTitlesWidget: (v, _) {
              final i = v.toInt(); if (i < 0 || i >= data.length) return const SizedBox();
              final d = (data[i]['dpto'] ?? data[i]['departamento'] ?? '') as String;
              return Text(d.length > 4 ? d.substring(0, 4) : d, style: GoogleFonts.nunitoSans(fontSize: 9, color: A.textMid));
            })),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 22, getTitlesWidget: (v, _) => Text('${v.toInt()}', style: GoogleFonts.nunitoSans(fontSize: 9, color: A.textLo)))),
            topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: A.border, strokeWidth: 1)),
          borderData: FlBorderData(show: false),
          barGroups: data.asMap().entries.map((e) {
            const cols = [A.blue, A.green, A.purple, A.orange, Color(0xFF06B6D4)];
            final val  = ((e.value['puntualidad'] ?? e.value['total'] ?? e.value['activos'] ?? 0) as num).toDouble();
            return BarChartGroupData(x: e.key, barRods: [BarChartRodData(toY: val, color: cols[e.key % cols.length], width: 20, borderRadius: BorderRadius.circular(4))]);
          }).toList(),
        )),
      ),
    ]),
  );

  Widget _topPuntual() {
    final top = _comp['top_puntual'] as Map<String,dynamic>?;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
      child: Column(children: [
        Text('Empleado del mes', style: GoogleFonts.syne(fontSize: 13, fontWeight: FontWeight.w700, color: A.textHi)),
        const SizedBox(height: 14),
        if (top == null) Text('Sin datos', style: GoogleFonts.nunitoSans(color: A.textMid))
        else ...[
          const Text('🏆', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 8),
          Text('${top['nombre'] ?? ''} ${top['apellidos'] ?? ''}', style: GoogleFonts.syne(fontSize: 13, fontWeight: FontWeight.w700, color: A.textHi), textAlign: TextAlign.center),
          Text(top['departamento'] as String? ?? '', style: GoogleFonts.nunitoSans(fontSize: 11, color: A.textMid)),
          const SizedBox(height: 10),
          Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5), decoration: BoxDecoration(color: A.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: A.green.withOpacity(0.3))),
            child: Text('${top['dias'] ?? 0} días', style: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, color: A.green))),
        ],
      ]),
    );
  }

  Widget _trabajando(List<Map<String,dynamic>> emps) => Container(
    decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
    child: Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(color: A.elevated, borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12))),
        child: Row(children: [
          Text('Trabajando ahora', style: GoogleFonts.syne(fontSize: 14, fontWeight: FontWeight.w700, color: A.textHi)),
          const Spacer(),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: A.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: A.green.withOpacity(0.3))),
            child: Text('${emps.length} activos', style: GoogleFonts.nunitoSans(fontSize: 11, fontWeight: FontWeight.w600, color: A.green))),
        ]),
      ),
      if (emps.isEmpty)
        const Padding(padding: EdgeInsets.all(24), child: Text('Nadie trabajando ahora mismo', style: TextStyle(color: Color(0xFF6B7280))))
      else
        ...emps.take(8).toList().asMap().entries.map((e) {
          final emp = e.value;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: A.border))),
            child: Row(children: [
              CircleAvatar(radius: 16, backgroundColor: A.blue, child: Text((emp['nombre'] as String? ?? '?')[0], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${emp['nombre'] ?? ''} ${emp['apellidos'] ?? ''}', style: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, color: A.textHi)),
                Text('${emp['departamento'] ?? ''} · ${emp['puesto'] ?? ''}', style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid)),
              ])),
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: A.green, shape: BoxShape.circle)),
            ]),
          ).animate(delay: Duration(milliseconds: e.key * 30)).fadeIn();
        }),
    ]),
  );
}

class _CompCard extends StatelessWidget {
  final Widget icon; final String title, sub; final Color color;
  const _CompCard({required this.icon, required this.title, required this.sub, required this.color});
  @override Widget build(BuildContext ctx) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: A.border)),
    child: Row(children: [
      Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Center(child: icon)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, color: color), overflow: TextOverflow.ellipsis),
        Text(sub,   style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid), overflow: TextOverflow.ellipsis),
      ])),
    ]),
  );
}
