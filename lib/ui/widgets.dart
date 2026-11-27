import 'package:flutter/material.dart';
import '../core/settings.dart';
import '../core/voice.dart';
import 'theme.dart';

/// Large, TalkBack-friendly tile.
class BigTile extends StatelessWidget {
  const BigTile({super.key, required this.icon, required this.label, required this.hint, required this.onTap, this.color});
  final IconData icon;
  final String label;
  final String hint;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final hc = Settings.i.highContrast;
    final c = color ?? (hc ? const Color(0xFFFFE600) : electric);
    return Semantics(
      button: true,
      label: label,
      hint: hint,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: hc ? const Color(0xFF111111) : navy2,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {
            Voice.i.haptic();
            onTap();
          },
          onLongPress: () => Voice.i.speak(hint),
          child: Container(
            constraints: const BoxConstraints(minHeight: 120),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: c.withValues(alpha: 0.7), width: 2)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 44, color: c),
              const SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Full-width action button with min 56 height.
class WideButton extends StatelessWidget {
  const WideButton({super.key, required this.icon, required this.label, required this.onTap, this.danger = false, this.hint});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  final String? hint;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      hint: hint,
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox(
        width: double.infinity,
        height: 64,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: danger ? const Color(0xFFD32F2F) : null, textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
          onPressed: () {
            Voice.i.haptic();
            onTap();
          },
          icon: Icon(icon, size: 28),
          label: Text(label),
        ),
      ),
    );
  }
}

void toast(BuildContext c, String m) {
  ScaffoldMessenger.of(c).hideCurrentSnackBar();
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m, style: const TextStyle(fontSize: 17))));
}

/// Standard scaffold with an accessible back button.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.title, required this.child, this.actions, this.fab});
  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Widget? fab;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Semantics(header: true, child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))), actions: actions),
      floatingActionButton: fab,
      body: SafeArea(child: child),
    );
  }
}
