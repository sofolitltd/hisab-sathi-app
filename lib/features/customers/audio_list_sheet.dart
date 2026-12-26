import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/core/voice/voice.dart';
import 'package:hisab_sathi/core/widgets/name_avatar.dart';
import 'package:hisab_sathi/features/customers/customer_filters.dart';
import 'package:hisab_sathi/features/customers/widgets/customer_card.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// তালিকার একজন একজন করে নাম আর বাকির টাকা পড়ে শোনায় — প্লে, পজ,
/// আগের-পরের আর যেকোনো নামে চাপ দিয়ে সেখান থেকে শোনা।
Future<void> showAudioListSheet(
  BuildContext context,
  List<Customer> customers,
) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _AudioListSheet(customers: customers),
);

class _AudioListSheet extends StatefulWidget {
  const _AudioListSheet({required this.customers});
  final List<Customer> customers;

  @override
  State<_AudioListSheet> createState() => _AudioListSheetState();
}

class _AudioListSheetState extends State<_AudioListSheet> {
  /// দূরের কার্ড এখনো তৈরি না হলে আনুমানিক এতটা নিচে খুঁজে নেওয়া হয়।
  static const _approxH = 96.0;

  final _scroll = ScrollController();
  final _keys = <int, GlobalKey>{};
  int _i = 0;
  bool _playing = false;

  /// প্রতিবার চালানো/থামানোয় বাড়ে — পুরোনো লুপ বুঝে নিজে থেমে যায়।
  int _run = 0;

  /// শেষ পর্যন্ত শোনা হয়ে গেলে আবার চাপলে শুরু থেকে।
  bool _finished = false;

  List<Customer> get _list => widget.customers;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  @override
  void dispose() {
    _run++;
    Voice.instance.stop();
    _scroll.dispose();
    super.dispose();
  }

  String _speech(Customer c) {
    final t = LedgerText.of(c.direction);
    final amount = c.hasDue
        ? '${takaWords(c.balance)} ${t.addTitle}'
        : 'কোনো ${t.addTitle} নেই';
    return '${banglaWords(_i + 1)}. ${c.name}, $amount।';
  }

  Future<void> _play() async {
    if (_list.isEmpty) return;
    if (_finished) _i = 0;
    _finished = false;
    final run = ++_run;
    setState(() => _playing = true);
    while (true) {
      _follow();
      final ok = await Voice.instance.speak(_speech(_list[_i]));
      if (!mounted || run != _run) return;
      if (!ok) {
        setState(() => _playing = false);
        toast(context, Voice.noVoiceMsg);
        return;
      }
      if (_i >= _list.length - 1) {
        setState(() {
          _playing = false;
          _finished = true;
        });
        return;
      }
      // দুজনের মাঝে একটু বিরতি
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted || run != _run) return;
      setState(() => _i++);
    }
  }

  void _pause() {
    _run++;
    Voice.instance.stop();
    setState(() => _playing = false);
  }

  void _jump(int i) {
    if (i < 0 || i >= _list.length) return;
    _run++;
    Voice.instance.stop();
    setState(() {
      _i = i;
      _finished = false;
    });
    _play();
  }

  /// এখন যার নাম পড়ছে সে যেন তালিকায় দেখা যায়।
  void _follow([int attempt = 0]) {
    if (!_scroll.hasClients) return;
    final ctx = _keys[_i]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: .25,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      return;
    }
    // কার্ড তালিকার অনেক নিচে, এখনো তৈরি হয়নি — আনুমানিক জায়গায় গিয়ে
    // পরের ফ্রেমে ঠিক করে নেয়; না মিললে প্রতিবার একটু বেশি নিচে, তিনবার
    if (attempt >= 3) return;
    _scroll.jumpTo(
      (_i * _approxH * (1 + attempt * .2)).clamp(
        0.0,
        _scroll.position.maxScrollExtent,
      ),
    );
    final i = _i;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && i == _i) _follow(attempt + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_list.isEmpty) {
      return const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(Space.x3l),
          child: Text('তালিকায় কেউ নেই', textAlign: TextAlign.center),
        ),
      );
    }
    final c = _list[_i];
    final t = LedgerText.of(c.direction);
    final (pabo, debo) = paboDebo(_list);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .75,
      child: Column(
        children: [
          // এখন যাকে পড়ছে
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, 0),
            child: Column(
              children: [
                Text(
                  [
                    '${bn(_i + 1)} / ${bn(_list.length)}',
                    if (pabo > 0) 'পাওনা ${taka(pabo)}',
                    if (debo > 0) 'দেনা ${taka(debo)}',
                  ].join(' • '),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: Space.md),
                NameAvatar(c, radius: 32),
                const SizedBox(height: Space.sm),
                Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: FontSize.title,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  c.hasDue ? taka(c.balance) : 'কোনো ${t.addTitle} নেই',
                  style: TextStyle(
                    fontSize: FontSize.title,
                    fontWeight: FontWeight.w700,
                    color: c.hasDue
                        ? ledgerAccent(
                            c.direction,
                            Theme.of(context).brightness,
                          )
                        : cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: Space.md),
                LinearProgressIndicator(
                  value: (_i + 1) / _list.length,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                const SizedBox(height: Space.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'আগের জন',
                      iconSize: 32,
                      onPressed: _i > 0 ? () => _jump(_i - 1) : null,
                      icon: const Icon(AppIcons.previous),
                    ),
                    const SizedBox(width: Space.lg),
                    IconButton.filled(
                      tooltip: _playing ? 'থামান' : 'শুনুন',
                      iconSize: 40,
                      style: IconButton.styleFrom(
                        fixedSize: const Size(68, 68),
                      ),
                      onPressed: _playing ? _pause : _play,
                      icon: Icon(_playing ? AppIcons.pause : AppIcons.play),
                    ),
                    const SizedBox(width: Space.lg),
                    IconButton(
                      tooltip: 'পরের জন',
                      iconSize: 32,
                      onPressed: _i < _list.length - 1
                          ? () => _jump(_i + 1)
                          : null,
                      icon: const Icon(AppIcons.next),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 16),
          // পুরো তালিকা — চাপলে সেখান থেকে শোনা
          Expanded(
            child: ListView.separated(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(
                Space.lg,
                0,
                Space.lg,
                Space.md + MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: _list.length,
              separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
              itemBuilder: (context, i) => CustomerCard(
                key: _keys.putIfAbsent(i, GlobalKey.new),
                customer: _list[i],
                highlighted: i == _i,
                speaking: i == _i && _playing,
                onTap: () => _jump(i),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
