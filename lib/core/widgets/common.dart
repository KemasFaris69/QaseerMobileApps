import 'package:flutter/material.dart';

import '../error/failure.dart';
import '../theme/app_colors.dart';

void showMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? StatusTone.danger.foreground : null,
    ));
}

/// Menjalankan aksi ke API: pesan sukses atau pesan error dari [Failure]. `true` bila berhasil.
Future<bool> runAction(BuildContext context, Future<void> Function() action, {String? success}) async {
  try {
    await action();
    if (success != null && context.mounted) showMessage(context, success);
    return true;
  } on Failure catch (f) {
    if (context.mounted) showMessage(context, f.message, error: true);
    return false;
  }
}

enum ButtonKind { filled, tonal }

/// Tombol yang nonaktif + menampilkan loading selama aksi berjalan, aman dari klik ganda.
class BusyButton extends StatefulWidget {
  const BusyButton({super.key, required this.label, required this.onPressed, this.icon, this.kind = ButtonKind.filled});

  final String label;
  final IconData? icon;
  final Future<void> Function()? onPressed;
  final ButtonKind kind;

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed == null || _busy ? null : _run;
    final label = _busy
        ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
        : Text(widget.label);
    final icon = widget.icon == null || _busy ? null : Icon(widget.icon);
    return switch (widget.kind) {
      ButtonKind.filled => icon == null
          ? FilledButton(onPressed: onPressed, child: label)
          : FilledButton.icon(onPressed: onPressed, icon: icon, label: label),
      ButtonKind.tonal => icon == null
          ? FilledButton.tonal(onPressed: onPressed, child: label)
          : FilledButton.tonalIcon(onPressed: onPressed, icon: icon, label: label),
    };
  }
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(16), this.color});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      fontSize: bold ? 16 : 14,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      // Keduanya Flexible + spaceBetween: nilai menempel ke kanan, teks panjang membungkus di setengah lebar.
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(child: Text(label, style: const TextStyle(color: AppColors.ink600))),
          const SizedBox(width: 12),
          Flexible(child: Text(value, textAlign: TextAlign.right, style: style)),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Row(
        children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Kerangka halaman tab bawah: judul + subjudul + aksi, isi di bawahnya.
class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.title, required this.child, this.subtitle, this.actions = const [], this.fab});

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget child;
  final Widget? fab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: fab,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Row(
                children: [
                  // Tab yang dibuka dari Akses cepat (bukan dari bottom nav) mendapat tombol kembali.
                  if (Navigator.of(context).canPop()) const BackButton(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                        if (subtitle != null) Text(subtitle!, style: const TextStyle(color: AppColors.ink600)),
                      ],
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Baris chip filter yang bisa di-scroll horizontal.
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(children: [for (final c in children) Padding(padding: const EdgeInsets.only(right: 8), child: c)]),
    );
  }
}

Future<bool> confirmDialog(BuildContext context, {required String title, required String message, required String confirm}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(confirm)),
      ],
    ),
  );
  return result ?? false;
}

/// Dialog isian wajib (contoh alasan batal/tolak). `null` bila dibatalkan.
Future<String?> askText(BuildContext context, {required String title, required String label, required String confirm}) {
  return showDialog<String>(context: context, builder: (_) => _AskTextDialog(title: title, label: label, confirm: confirm));
}

class _AskTextDialog extends StatefulWidget {
  const _AskTextDialog({required this.title, required this.label, required this.confirm});

  final String title;
  final String label;
  final String confirm;

  @override
  State<_AskTextDialog> createState() => _AskTextDialogState();
}

class _AskTextDialogState extends State<_AskTextDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return setState(() => _error = '${widget.label} wajib diisi.');
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 2,
        decoration: InputDecoration(labelText: widget.label, errorText: _error),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _submit, child: Text(widget.confirm)),
      ],
    );
  }
}
