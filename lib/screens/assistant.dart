import 'package:flutter/material.dart';
import '../core/commands.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import '../ui/widgets.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _Msg {
  _Msg(this.me, this.text);
  final bool me;
  final String text;
}

class _AssistantScreenState extends State<AssistantScreen> {
  final msgs = <_Msg>[];
  final ctl = TextEditingController();
  final scroll = ScrollController();
  bool busy = false;

  @override
  void initState() {
    super.initState();
    msgs.add(_Msg(false, tr('أنا بصيرة. اضغط الميكروفون وقل أمرك، أو اكتب.', 'I am Basira. Press the microphone and speak, or type.')));
  }

  Future<void> _handle(String text) async {
    if (text.trim().isEmpty) return;
    setState(() => msgs.add(_Msg(true, text)));
    final reply = await Commands.run(text);
    if (reply.isNotEmpty) {
      setState(() => msgs.add(_Msg(false, reply)));
      await Voice.i.speak(reply);
    }
    await Future.delayed(const Duration(milliseconds: 100));
    if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
  }

  Future<void> _mic() async {
    if (busy) return;
    setState(() => busy = true);
    final t = await Voice.i.listenOnce();
    if (mounted) setState(() => busy = false);
    if (t != null) {
      await _handle(t);
    } else {
      await Voice.i.speak(tr('مسمعتش حاجة.', 'I did not hear anything.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: tr('المساعد الصوتي', 'Voice assistant'),
      child: Column(children: [
        Expanded(
          child: ListView.builder(
            controller: scroll,
            padding: const EdgeInsets.all(12),
            itemCount: msgs.length,
            itemBuilder: (c, i) {
              final m = msgs[i];
              return Align(
                alignment: m.me ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                child: Semantics(
                  label: '${m.me ? tr('أنت', 'You') : tr('بصيرة', 'Basira')}: ${m.text}',
                  excludeSemantics: true,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.all(14),
                    constraints: const BoxConstraints(maxWidth: 320),
                    decoration: BoxDecoration(color: m.me ? const Color(0xFF1E90FF) : const Color(0xFF14336F), borderRadius: BorderRadius.circular(18)),
                    child: Text(m.text, style: const TextStyle(fontSize: 18)),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: ctl,
                style: const TextStyle(fontSize: 18),
                decoration: InputDecoration(hintText: tr('اكتب أمراً', 'Type a command')),
                onSubmitted: (v) {
                  ctl.clear();
                  _handle(v);
                },
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: tr('تحدث', 'Speak'),
              excludeSemantics: true,
              onTap: _mic,
              child: SizedBox(
                width: 72,
                height: 72,
                child: FloatingActionButton(heroTag: 'mic', onPressed: _mic, child: Icon(busy ? Icons.hearing : Icons.mic, size: 34)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
