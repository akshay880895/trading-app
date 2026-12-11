import 'package:flutter/material.dart';
import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/theme.dart';
import 'package:trading_app/domain/repositories.dart';
import 'package:trading_app/presentation/ticket/ticket_page.dart';
import 'package:trading_app/presentation/widgets/balance_strip.dart';
import 'package:trading_app/presentation/widgets/live_quote.dart';

class MarketPage extends StatelessWidget {
  const MarketPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          IconButton(
            tooltip: 'Tick rate',
            onPressed: () => showTickRateSheet(context),
            icon: const Icon(Icons.speed),
          ),
        ],
      ),
      body: const Column(
        children: [
          MarketHeader(),
          Divider(height: 1, color: AppTheme.line),
          Expanded(child: MarketList()),
        ],
      ),
    );
  }
}

class MarketHeader extends StatefulWidget {
  const MarketHeader({super.key});

  @override
  State<MarketHeader> createState() => _MarketHeaderState();
}

class _MarketHeaderState extends State<MarketHeader> {
  final List<VoidCallback> _detach = [];
  MarketRepository? _feed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final feed = AppScope.of(context).feed;
    if (identical(feed, _feed)) return;
    _unbind();
    _feed = feed;
    feed.addListener(_rebuild);
    _detach.add(() => feed.removeListener(_rebuild));
    for (final symbol in feed.symbols) {
      final quote = feed.watch(symbol);
      quote.addListener(_rebuild);
      _detach.add(() => quote.removeListener(_rebuild));
    }
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _unbind() {
    for (final cancel in _detach) {
      cancel();
    }
    _detach.clear();
  }

  @override
  void dispose() {
    _unbind();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    var up = 0;
    var down = 0;
    for (final symbol in feed.symbols) {
      final change = feed.current(symbol).change.paise;
      if (change > 0) {
        up += 1;
      } else if (change < 0) {
        down += 1;
      }
    }
    final total = feed.tickRate * feed.symbols.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '$up up',
                    style: const TextStyle(
                      color: AppTheme.up,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Text('·', style: TextStyle(color: AppTheme.muted)),
                  Text(
                    '$down down',
                    style: const TextStyle(
                      color: AppTheme.down,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${feed.tickRate}/s each',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '$total ticks/s feed',
                style: const TextStyle(color: AppTheme.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const BalanceStrip(),
      ],
    );
  }
}

class MarketList extends StatelessWidget {
  const MarketList({super.key});

  @override
  Widget build(BuildContext context) {
    final symbols = AppScope.of(context).feed.symbols;
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: symbols.length,
      itemBuilder: (context, index) {
        final symbol = symbols[index];
        return Column(
          key: ValueKey(symbol),
          mainAxisSize: MainAxisSize.min,
          children: [
            LiveQuoteTile(
              symbol: symbol,
              onTap: () => openTicket(context, symbol),
            ),
            const Divider(height: 1, thickness: 1, color: AppTheme.line),
          ],
        );
      },
    );
  }
}

Future<void> showTickRateSheet(BuildContext context) {
  final feed = AppScope.of(context).feed;
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) {
      return ListenableBuilder(
        listenable: feed,
        builder: (context, child) {
          final rate = feed.tickRate;
          final total = rate * feed.symbols.length;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tick rate',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '$rate ticks/sec per stock · $total ticks/sec overall',
                  style: const TextStyle(color: AppTheme.muted),
                ),
                Slider(
                  min: 1,
                  max: 10,
                  divisions: 9,
                  value: rate.toDouble(),
                  label: '$rate',
                  onChanged: (value) => feed.setTickRate(value.round()),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final preset in const [1, 2, 5, 10])
                      ChoiceChip(
                        label: Text(_presetLabel(preset)),
                        selected: rate == preset,
                        onSelected: (selected) {
                          if (selected) feed.setTickRate(preset);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  '5 and 10 are stress rates. Prices stay on this feed everywhere in the app.',
                  style: TextStyle(color: AppTheme.muted, fontSize: 12),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

String _presetLabel(int rate) {
  return switch (rate) {
    1 => 'Calm 1',
    2 => 'Normal 2',
    5 => 'Fast 5',
    _ => 'Stress 10',
  };
}
