// ignore_for_file: avoid_web_libraries_in_flutter
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/theme/themes.dart';
import '../../../../services/api_service.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});
  @override State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  String _mes = DateTime.now().toIso8601String().substring(0,7);
  Map<String,dynamic> _data = {};
  bool _loading = true;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final d = await Api.getAnalytics(mes: _mes);
    setState(() { _data = d; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final topEmps   = List<Map<String,dynamic>>.from(_data['top_empleados']      ?? []);
    final tendencia = List<Map<String,dynamic>>.from(_data['tendencia_mensual']   ?? []);
    final heatmap   = List<Map<String,dynamic>>.from(_data['heatmap_horas']       ?? []);
    final semana    = List<Map<String,dynamic>>.from(_data['asistencia_semanal']  ?? []);
    const dias = ['Dom','Lun','Mar','Mié','Jue','Vie','Sáb'];

    return Scaffold(
      backgroundColor: A.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Analytics', style: GoogleFonts.syne(fontSize: 24, fontWeight: FontWeight.w800, color: A.textHi)),
              Text('Análisis profundo de productividad y asistencia', style: GoogleFonts.nunitoSans(fontSize: 13, color: A.textMid)),
            ]),
            const Spacer(),
            Container(
              decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(8), border: Border.all(color: A.border)),
              child: Row(children: [
                for (final m in _lastMonths())
                  GestureDetector(
                    onTap: () { setState(() => _mes = m.$1); _load(); },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: _mes == m.$1 ? A.blue : Colors.transparent, borderRadius: BorderRadius.circular(6)),
                      child: Text(m.$2, style: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w600, color: _mes == m.$1 ? Colors.white : A.textMid)),
                    ),
                  ),
              ]),
            ),
            const SizedBox(width: 8),
            IconButton(icon: const Icon(Icons.refresh_rounded, color: A.textMid), onPressed: _load),
          ]),
          const SizedBox(height: 24),

          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: A.blue)))
          else ...[
            // Fila 1: Tendencia + Top empleados
            LayoutBuilder(builder: (ctx, c) {
              if (c.maxWidth > 700) return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 3, child: _TendenciaChart(data: tendencia)),
                const SizedBox(width: 16),
                Expanded(flex: 2, child: _TopEmpleados(data: topEmps)),
              ]);
              return Column(children: [_TendenciaChart(data: tendencia), const SizedBox(height: 16), _TopEmpleados(data: topEmps)]);
            }),
            const SizedBox(height: 16),

            // Fila 2: Asistencia por día semana + Heatmap horas
            LayoutBuilder(builder: (ctx, c) {
              if (c.maxWidth > 700) return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _SemanaChart(data: semana, dias: dias)),
                const SizedBox(width: 16),
                Expanded(child: _HeatmapHoras(data: heatmap)),
              ]);
              return Column(children: [_SemanaChart(data: semana, dias: dias), const SizedBox(height: 16), _HeatmapHoras(data: heatmap)]);
            }),
          ],
        ]),
      ),
    );
  }

  List<(String, String)> _lastMonths() {
    final now = DateTime.now();
    return List.generate(4, (i) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = '${d.year}-${d.month.toString().padLeft(2,'0')}';
      const names = ['Ene','Feb','Mar','Abr','May','Jun','Jul','Ago','Sep','Oct','Nov','Dic'];
      return (key, names[d.month-1]);
    });
  }
}

class _TendenciaChart extends StatelessWidget {
  final List<Map<String,dynamic>> data;
  const _TendenciaChart({required this.data});
  @override Widget build(BuildContext ctx) => Container(
    height: 260, padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Empleados activos — últimos 6 meses', style: GoogleFonts.syne(fontSize: 13, fontWeight: FontWeight.w700, color: A.textHi)),
      const SizedBox(height: 14),
      Expanded(child: data.isEmpty
        ? Center(child: Text('Sin datos', style: GoogleFonts.nunitoSans(color: A.textMid)))
        : LineChart(LineChartData(
          gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: A.border, strokeWidth: 1)),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v,_) {
              final i = v.toInt(); if (i < 0 || i >= data.length) return const SizedBox();
              final mes = data[i]['mes'] as String? ?? '';
              const names = ['','Ene','Feb','Mar','Abr','May','Jun','Jul','Ago','Sep','Oct','Nov','Dic'];
              final m = int.tryParse(mes.split('-').last) ?? 0;
              return Text(names[m], style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid));
            })),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, getTitlesWidget: (v,_) => Text('${v.toInt()}', style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textLo)))),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [LineChartBarData(
            spots: data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), (e.value['activos'] as num?)?.toDouble() ?? 0)).toList(),
            isCurved: true, color: A.blue, barWidth: 3,
            dotData: FlDotData(show: true, getDotPainter: (_,__,___,____) => FlDotCirclePainter(radius: 4, color: A.blue, strokeWidth: 0)),
            belowBarData: BarAreaData(show: true, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [A.blue.withOpacity(0.2), A.blue.withOpacity(0)])),
          )],
        )),
      ),
    ]),
  ).animate().fadeIn(duration: 300.ms);
}

class _TopEmpleados extends StatelessWidget {
  final List<Map<String,dynamic>> data;
  const _TopEmpleados({required this.data});
  @override Widget build(BuildContext ctx) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Top asistencia este mes', style: GoogleFonts.syne(fontSize: 13, fontWeight: FontWeight.w700, color: A.textHi)),
      const SizedBox(height: 14),
      if (data.isEmpty) Center(child: Padding(padding: const EdgeInsets.all(20), child: Text('Sin datos', style: GoogleFonts.nunitoSans(color: A.textMid))))
      else ...data.take(8).toList().asMap().entries.map((e) {
        final r = e.value;
        final dias = (r['dias_trabajados'] as num?)?.toInt() ?? 0;
        const medals = ['🥇','🥈','🥉'];
        final medal = e.key < 3 ? medals[e.key] : '${e.key+1}.';
        return Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
          SizedBox(width: 28, child: Text(medal, style: const TextStyle(fontSize: 16))),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r['nombre'] ?? '', style: GoogleFonts.nunitoSans(fontSize: 12, fontWeight: FontWeight.w700, color: A.textHi), overflow: TextOverflow.ellipsis),
            Text(r['departamento'] ?? '', style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid)),
          ])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: A.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
            child: Text('$dias días', style: GoogleFonts.ibmPlexMono(fontSize: 10, fontWeight: FontWeight.w700, color: A.green))),
        ]));
      }),
    ]),
  ).animate().fadeIn(delay: 100.ms);
}

class _SemanaChart extends StatelessWidget {
  final List<Map<String,dynamic>> data; final List<String> dias;
  const _SemanaChart({required this.data, required this.dias});
  @override Widget build(BuildContext ctx) => Container(
    height: 220, padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Asistencia por día de la semana', style: GoogleFonts.syne(fontSize: 13, fontWeight: FontWeight.w700, color: A.textHi)),
      const SizedBox(height: 12),
      Expanded(child: data.isEmpty
        ? Center(child: Text('Sin datos', style: GoogleFonts.nunitoSans(color: A.textMid)))
        : BarChart(BarChartData(
          alignment: BarChartAlignment.spaceAround,
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 22, getTitlesWidget: (v,_) {
              final idx = v.toInt(); if (idx < 0 || idx >= data.length) return const SizedBox();
              final diaNum = int.tryParse(data[idx]['dia_semana']?.toString() ?? '0') ?? 0;
              return Text(dias[diaNum], style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid));
            })),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v,_) => Text('${v.toInt()}', style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textLo)))),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: A.border, strokeWidth: 1)),
          borderData: FlBorderData(show: false),
          barGroups: data.asMap().entries.map((e) => BarChartGroupData(x: e.key, barRods: [
            BarChartRodData(toY: (e.value['total'] as num?)?.toDouble() ?? 0, color: A.purple, width: 18, borderRadius: BorderRadius.circular(4)),
          ])).toList(),
        )),
      ),
    ]),
  ).animate().fadeIn(delay: 150.ms);
}

class _HeatmapHoras extends StatelessWidget {
  final List<Map<String,dynamic>> data;
  const _HeatmapHoras({required this.data});
  @override Widget build(BuildContext ctx) {
    final maxVal = data.isEmpty ? 1.0 : data.map((d) => (d['total'] as num?)?.toDouble() ?? 0).reduce((a,b) => a > b ? a : b);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: A.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: A.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Horas de fichaje más frecuentes', style: GoogleFonts.syne(fontSize: 13, fontWeight: FontWeight.w700, color: A.textHi)),
        const SizedBox(height: 14),
        if (data.isEmpty) Center(child: Padding(padding: const EdgeInsets.all(20), child: Text('Sin datos', style: GoogleFonts.nunitoSans(color: A.textMid))))
        else Wrap(spacing: 4, runSpacing: 4, children: List.generate(24, (hora) {
          final d = data.firstWhere((d) => int.tryParse(d['hora']?.toString() ?? '') == hora, orElse: () => {'total': 0});
          final val = (d['total'] as num?)?.toDouble() ?? 0;
          final intensity = maxVal > 0 ? val / maxVal : 0.0;
          final color = Color.lerp(A.elevated, A.blue, intensity)!;
          return Tooltip(
            message: '${hora.toString().padLeft(2,'0')}:00 — ${val.toInt()} fichajes',
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
              child: Center(child: Text(hora.toString().padLeft(2,'0'), style: GoogleFonts.ibmPlexMono(fontSize: 9, color: intensity > 0.5 ? Colors.white : A.textMid))),
            ),
          );
        })),
        const SizedBox(height: 10),
        Row(children: [
          Text('Poco', style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid)),
          const SizedBox(width: 6),
          ...List.generate(5, (i) => Container(width: 16, height: 10, margin: const EdgeInsets.only(right: 2), decoration: BoxDecoration(color: Color.lerp(A.elevated, A.blue, i / 4)!, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(width: 4),
          Text('Mucho', style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textMid)),
        ]),
      ]),
    ).animate().fadeIn(delay: 200.ms);
  }
}
