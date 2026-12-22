import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import '../../../core/theme/themes.dart';
import '../../../features/auth/bloc/auth_cubit.dart';
import '../../../services/api_service.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _ctrl    = TextEditingController();
  final _scroll  = ScrollController();
  List<Map<String,dynamic>> _mensajes = [];
  Timer? _timer;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  @override void dispose() { _timer?.cancel(); _ctrl.dispose(); _scroll.dispose(); super.dispose(); }

  Future<void> _load() async {
    final data = await Api.getMensajes();
    if (mounted) setState(() => _mensajes = data);
    _scrollDown();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  Future<void> _send(BuildContext ctx) async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;

    final auth = ctx.read<AuthCubit>().state;
    final id     = auth.session?.id     ?? 'admin';
    final nombre = auth.session?.nombre ?? 'Admin';

    setState(() => _sending = true);
    _ctrl.clear();

    final msg = await Api.enviarMensaje(id, nombre, text);
    if (msg != null) {
      setState(() { _mensajes.add(msg); });
      _scrollDown();
    }
    setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth  = context.read<AuthCubit>().state;
    final myId  = auth.session?.id ?? 'admin';

    return Scaffold(
      backgroundColor: A.bg,
      body: Column(children: [
        // Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: const BoxDecoration(color: A.surface, border: Border(bottom: BorderSide(color: A.border))),
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Chat interno', style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w800, color: A.textHi)),
              Text('Mensajes en tiempo real — actualiza cada 5s', style: GoogleFonts.nunitoSans(fontSize: 12, color: A.textMid)),
            ]),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: A.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: A.green.withOpacity(0.3))),
              child: Row(children: [
                Container(width: 6, height: 6, decoration: const BoxDecoration(color: A.green, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text('${_mensajes.length} mensajes', style: GoogleFonts.nunitoSans(fontSize: 11, fontWeight: FontWeight.w600, color: A.green)),
              ]),
            ),
          ]),
        ),

        // Mensajes
        Expanded(child: _mensajes.isEmpty
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.chat_bubble_outline_rounded, size: 52, color: A.textLo),
              const SizedBox(height: 14),
              Text('No hay mensajes aún', style: GoogleFonts.nunitoSans(fontSize: 14, color: A.textMid)),
              Text('Sé el primero en escribir', style: GoogleFonts.nunitoSans(fontSize: 12, color: A.textLo)),
            ]))
          : ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(20),
              itemCount: _mensajes.length,
              itemBuilder: (_, i) {
                final m   = _mensajes[i];
                final isMe = m['de_id'] == myId;
                final nombre = m['de_nombre'] as String? ?? '?';
                final inicial = nombre.isNotEmpty ? nombre[0].toUpperCase() : '?';
                final ts = m['created_at'] as String? ?? '';
                final hora = ts.length >= 16 ? ts.substring(11,16) : '';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (!isMe) ...[
                        CircleAvatar(radius: 16, backgroundColor: A.purple, child: Text(inicial, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
                        const SizedBox(width: 8),
                      ],
                      Column(crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
                        if (!isMe) Padding(padding: const EdgeInsets.only(bottom: 3, left: 4), child: Text(nombre, style: GoogleFonts.nunitoSans(fontSize: 11, fontWeight: FontWeight.w700, color: A.textMid))),
                        Container(
                          constraints: const BoxConstraints(maxWidth: 400),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isMe ? A.blue : A.surface,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: Radius.circular(isMe ? 16 : 4),
                              bottomRight: Radius.circular(isMe ? 4 : 16),
                            ),
                            border: isMe ? null : Border.all(color: A.border),
                          ),
                          child: Text(m['mensaje'] ?? '', style: GoogleFonts.nunitoSans(fontSize: 13, color: isMe ? Colors.white : A.textHi)),
                        ),
                        Padding(padding: const EdgeInsets.only(top: 3, left: 4, right: 4), child: Text(hora, style: GoogleFonts.nunitoSans(fontSize: 10, color: A.textLo))),
                      ]),
                      if (isMe) ...[
                        const SizedBox(width: 8),
                        CircleAvatar(radius: 16, backgroundColor: A.blue, child: Text(inicial, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white))),
                      ],
                    ],
                  ).animate(delay: Duration(milliseconds: i * 20)).fadeIn(duration: 200.ms),
                );
              },
            ),
        ),

        // Input
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(color: A.surface, border: Border(top: BorderSide(color: A.border))),
          child: Row(children: [
            Expanded(child: TextField(
              controller: _ctrl,
              style: GoogleFonts.nunitoSans(fontSize: 14, color: A.textHi),
              onSubmitted: (_) => _send(context),
              decoration: InputDecoration(
                hintText: 'Escribe un mensaje...',
                hintStyle: GoogleFonts.nunitoSans(color: A.textLo),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: A.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: A.border)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: A.blue, width: 1.5)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                filled: true, fillColor: A.elevated,
              ),
            )),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => _send(context),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 46, height: 46,
                decoration: BoxDecoration(color: A.blue, shape: BoxShape.circle),
                child: _sending
                  ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
