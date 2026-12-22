import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import '../../../core/theme/themes.dart';
import '../../../features/auth/bloc/auth_cubit.dart';
import '../../../services/api_service.dart';

class WorkerChatPage extends StatefulWidget {
  const WorkerChatPage({super.key});
  @override State<WorkerChatPage> createState() => _WorkerChatPageState();
}

class _WorkerChatPageState extends State<WorkerChatPage> {
  final _ctrl   = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String,dynamic>> _mensajes = [];
  Timer? _timer;
  bool _sending = false;

  @override void initState() { super.initState(); _load(); _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load()); }
  @override void dispose() { _timer?.cancel(); _ctrl.dispose(); _scroll.dispose(); super.dispose(); }

  Future<void> _load() async {
    final data = await Api.getMensajes();
    if (mounted) setState(() => _mensajes = data);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  Future<void> _send(BuildContext ctx) async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    final auth   = ctx.read<AuthCubit>().state;
    final id     = auth.session?.empleadoId ?? auth.session?.id ?? 'worker';
    final nombre = auth.session?.nombre ?? 'Empleado';
    setState(() => _sending = true);
    _ctrl.clear();
    final msg = await Api.enviarMensaje(id, nombre, text);
    if (msg != null) setState(() => _mensajes.add(msg));
    setState(() => _sending = false);
  }

  @override Widget build(BuildContext context) {
    final auth = context.read<AuthCubit>().state;
    final myId = auth.session?.empleadoId ?? auth.session?.id ?? 'worker';

    return Scaffold(backgroundColor: W.bg, body: Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: W.surface, border: Border(bottom: BorderSide(color: W.border))),
        child: Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Chat del equipo', style: GoogleFonts.inter(fontSize: 17, fontWeight: FontWeight.w700, color: W.textHi)),
            Text('Mensajes en tiempo real', style: GoogleFonts.inter(fontSize: 11, color: W.textMid)),
          ]),
          const Spacer(),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: W.greenBg, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [Container(width: 5, height: 5, decoration: BoxDecoration(color: W.green, shape: BoxShape.circle)), const SizedBox(width: 5), Text('En vivo', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: W.green))])),
        ]),
      ),
      Expanded(child: _mensajes.isEmpty
        ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.chat_bubble_outline_rounded, size: 48, color: Color(0xFF9CA3AF)),
            const SizedBox(height: 12),
            Text('Sin mensajes aún', style: GoogleFonts.inter(fontSize: 14, color: W.textMid)),
          ]))
        : ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            itemCount: _mensajes.length,
            itemBuilder: (_, i) {
              final m   = _mensajes[i];
              final isMe = m['de_id'] == myId;
              final nombre = m['de_nombre'] as String? ?? '?';
              final ts = m['created_at'] as String? ?? '';
              final hora = ts.length >= 16 ? ts.substring(11,16) : '';
              return Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(
                mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (!isMe) ...[CircleAvatar(radius: 14, backgroundColor: W.blue, child: Text(nombre[0].toUpperCase(), style: const TextStyle(fontSize: 10, color: Colors.white))), const SizedBox(width: 6)],
                  Column(crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
                    if (!isMe) Padding(padding: const EdgeInsets.only(bottom: 2, left: 2), child: Text(nombre, style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: W.textMid))),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 280),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isMe ? W.blue : W.surface,
                        borderRadius: BorderRadius.only(topLeft: const Radius.circular(14), topRight: const Radius.circular(14), bottomLeft: Radius.circular(isMe ? 14 : 2), bottomRight: Radius.circular(isMe ? 2 : 14)),
                        border: isMe ? null : Border.all(color: W.border),
                      ),
                      child: Text(m['mensaje'] ?? '', style: GoogleFonts.inter(fontSize: 13, color: isMe ? Colors.white : W.textHi)),
                    ),
                    Padding(padding: const EdgeInsets.only(top: 2), child: Text(hora, style: GoogleFonts.inter(fontSize: 9, color: W.textLo))),
                  ]),
                  if (isMe) ...[const SizedBox(width: 6), CircleAvatar(radius: 14, backgroundColor: W.blue, child: Text(nombre[0].toUpperCase(), style: const TextStyle(fontSize: 10, color: Colors.white)))],
                ],
              ));
            },
          ),
      ),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: W.surface, border: Border(top: BorderSide(color: W.border))),
        child: Row(children: [
          Expanded(child: TextField(
            controller: _ctrl,
            style: GoogleFonts.inter(fontSize: 14, color: W.textHi),
            onSubmitted: (_) => _send(context),
            decoration: InputDecoration(
              hintText: 'Mensaje al equipo...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: W.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: W.border)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: W.blue, width: 1.5)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              filled: true, fillColor: W.elevated, isDense: true,
            ),
          )),
          const SizedBox(width: 8),
          GestureDetector(onTap: () => _send(context), child: Container(width: 40, height: 40, decoration: BoxDecoration(color: W.blue, shape: BoxShape.circle), child: _sending ? const Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded, color: Colors.white, size: 18))),
        ]),
      ),
    ]));
  }
}
