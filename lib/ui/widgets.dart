import 'dart:async';

import 'package:flutter/material.dart';

import 'theme.dart';

/// সবুজ শিরোনামসহ একটি কার্ড (প্ল্যানারের বক্সের মতো)।
class SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final Color color;
  final Widget? trailing;
  const SectionCard({super.key, required this.title, required this.icon, required this.child, this.color = kGreen, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          color: color,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(children: [
            Icon(icon, color: Colors.white, size: 19),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16))),
            if (trailing != null) trailing!,
          ]),
        ),
        Padding(padding: const EdgeInsets.all(14), child: child),
      ]),
    );
  }
}

/// চেকবক্স + লেখা, পুরো সারিতে ক্লিক করা যায়।
class CheckRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const CheckRow({super.key, required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          SizedBox(
            width: 36,
            height: 32,
            child: Checkbox(value: value, onChanged: (v) => onChanged(v ?? false), activeColor: kGreen2),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(label,
                style: TextStyle(fontSize: 15, decoration: value ? TextDecoration.lineThrough : null, color: value ? kMuted : kInk)),
          ),
        ]),
      ),
    );
  }
}

/// আরবি লেখা (ডান থেকে বাঁয়ে)।
class ArabicText extends StatelessWidget {
  final String text;
  final double size;
  const ArabicText(this.text, {super.key, this.size = 22});

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: kArFont, fontSize: size, height: 1.9, color: const Color(0xFF10331F))),
      );
}

/// সোনালি রঙের ছোট নকশা: ——◆——
class Ornament extends StatelessWidget {
  const Ornament({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 40, height: 1, color: kGold),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.diamond, size: 10, color: kGold)),
          Container(width: 40, height: 1, color: kGold),
        ]),
      );
}

/// অগ্রগতির বার: শিরোনাম, মান/মোট আর রঙিন বার।
class ProgressRow extends StatelessWidget {
  final String label;
  final int value, total;
  final Color color;
  const ProgressRow({super.key, required this.label, required this.value, required this.total, this.color = kGreen2});

  @override
  Widget build(BuildContext context) {
    final p = total == 0 ? 0.0 : (value / total).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14.5))),
          Text('${bn(value)} / ${bn(total)}', style: const TextStyle(fontSize: 13.5, color: kMuted)),
        ]),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: p, minHeight: 9, backgroundColor: kTint, color: color),
        ),
      ]),
    );
  }
}

/// লেখার ঘর: টাইপ করার সাথে সাথে onChanged ডাকে।
class NoteField extends StatefulWidget {
  final String initial;
  final String hint;
  final int lines;
  final ValueChanged<String> onChanged;
  const NoteField({super.key, required this.initial, required this.onChanged, this.hint = '', this.lines = 3});

  @override
  State<NoteField> createState() => _NoteFieldState();
}

class _NoteFieldState extends State<NoteField> {
  late final TextEditingController _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: _c,
        minLines: widget.lines,
        maxLines: widget.lines + 4,
        maxLength: 2000,
        decoration: InputDecoration(hintText: widget.hint, counterText: ''),
        onChanged: widget.onChanged,
      );
}

/// পরিবর্তনের পর একটু অপেক্ষা করে সংরক্ষণ করে, আর অবস্থা জানায়।
class AutoSaver {
  final Future<void> Function() save;
  final void Function(SaveState) onState;
  Timer? _t;
  AutoSaver({required this.save, required this.onState});

  void schedule() {
    onState(SaveState.pending);
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 700), flush);
  }

  Future<void> flush() async {
    _t?.cancel();
    _t = null;
    onState(SaveState.saving);
    try {
      await save();
      onState(SaveState.saved);
    } catch (_) {
      onState(SaveState.error);
    }
  }

  bool get hasPending => _t != null;

  void dispose() {
    if (_t != null) flush();
  }
}

enum SaveState { idle, pending, saving, saved, error }

class SaveChip extends StatelessWidget {
  final SaveState state;
  const SaveChip(this.state, {super.key});

  @override
  Widget build(BuildContext context) {
    final (text, icon) = switch (state) {
      SaveState.idle => ('', null),
      SaveState.pending || SaveState.saving => ('সংরক্ষণ হচ্ছে...', Icons.sync),
      SaveState.saved => ('সংরক্ষিত', Icons.cloud_done),
      SaveState.error => ('সংরক্ষণ হয়নি, ইন্টারনেট দেখুন', Icons.error_outline),
    };
    if (icon == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 17, color: Colors.white),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(fontSize: 13, color: Colors.white)),
      ]),
    );
  }
}
