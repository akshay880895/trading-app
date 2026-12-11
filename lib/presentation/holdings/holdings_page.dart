import 'package:flutter/material.dart';
import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme.dart';
import 'package:trading_app/domain/models.dart';
import 'package:trading_app/domain/repositories.dart';
import 'package:trading_app/domain/trading.dart';
import 'package:trading_app/presentation/ticket/ticket_page.dart';
import 'package:trading_app/presentation/widgets/empty_view.dart';
import 'package:trading_app/presentation/widgets/live_quote.dart';

class HoldingsPage extends StatefulWidget {
  const HoldingsPage({super.key});

  @override
  State<HoldingsPage> createState() => _HoldingsPageState();
}

class _HoldingsPageState extends State<HoldingsPage> {
  HoldingSort _sort = HoldingSort.pnl;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.portfolio,
      builder: (context, child) {
        final holdings = scope.portfolio.holdings;
        return Scaffold(
          appBar: AppBar(title: const Text('Holdings')),
          body: holdings.isEmpty
              ? _EmptyHoldings(balance: scope.portfolio.balance)
              : Column(
                  children: [
                    PortfolioSummary(holdings: holdings),
                    _SortBar(
                      sort: _sort,
                      onChanged: (sort) => setState(() => _sort = sort),
                    ),
                    Expanded(
                      child: HoldingsList(
                        holdings: holdings,
                        sort: _sort,
                        onOpen: (symbol) => openTicket(context, symbol),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _EmptyHoldings extends StatelessWidget {
  const _EmptyHoldings({required this.balance});

  final Money balance;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 12),
        Text('Available', style: const TextStyle(color: AppTheme.muted)),
        const SizedBox(height: 4),
        Text(
          formatMoney(balance),
          style: AppTheme.number.copyWith(fontSize: 28),
        ),
        const Expanded(
          child: EmptyView(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No holdings yet',
            message:
                'Buy a stock from your watchlist. Quantity, average cost, and live P&L will show here.',
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => AppScope.of(context).shell.select(0),
              child: const Text('Browse watchlist'),
            ),
          ),
        ),
      ],
    );
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({required this.sort, required this.onChanged});

  final HoldingSort sort;
  final ValueChanged<HoldingSort> onChanged;

  @override
  Widget build(BuildContext context) {
    final hint = switch (sort) {
      HoldingSort.pnl => 'P&L, high to low',
      HoldingSort.symbol => 'Symbol, A to Z',
      HoldingSort.value => 'Current value, high to low',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in HoldingSort.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_sortLabel(item)),
                      selected: item == sort,
                      onSelected: (selected) {
                        if (selected) onChanged(item);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            style: const TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _sortLabel(HoldingSort item) {
    return switch (item) {
      HoldingSort.pnl => 'P&L',
      HoldingSort.symbol => 'Symbol',
      HoldingSort.value => 'Value',
    };
  }
}

class PortfolioSummary extends StatefulWidget {
  const PortfolioSummary({super.key, required this.holdings});

  final List<Holding> holdings;

  @override
  State<PortfolioSummary> createState() => _PortfolioSummaryState();
}

class _PortfolioSummaryState extends State<PortfolioSummary> {
  final List<VoidCallback> _detach = [];
  MarketRepository? _feed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final feed = AppScope.of(context).feed;
    if (identical(feed, _feed)) return;
    _feed = feed;
    _bind();
  }

  @override
  void didUpdateWidget(PortfolioSummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameHoldings(oldWidget.holdings, widget.holdings)) _bind();
  }

  void _bind() {
    _unbind();
    final feed = _feed;
    if (feed == null) return;
    for (final holding in widget.holdings) {
      final quote = feed.watch(holding.symbol);
      void listener() {
        if (mounted) setState(() {});
      }

      quote.addListener(listener);
      _detach.add(() => quote.removeListener(listener));
    }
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
    final portfolio = AppScope.of(context).portfolio;
    final feed = AppScope.of(context).feed;
    final totals = PositionMath.rollup(
      widget.holdings,
      (symbol) => feed.current(symbol).ltp,
    );
    final pnlColor = AppTheme.signColor(totals.pnl);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _SummaryLine(
                label: 'Available',
                value: formatMoney(portfolio.balance),
              ),
              const SizedBox(height: 8),
              _SummaryLine(
                label: 'Invested',
                value: formatMoney(Money(totals.invested)),
              ),
              const SizedBox(height: 8),
              _SummaryLine(
                label: 'Current value',
                value: formatMoney(Money(totals.current)),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total P&L',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatMoney(Money(totals.pnl), signed: true),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: AppTheme.number.copyWith(
                            fontSize: 20,
                            color: pnlColor,
                          ),
                        ),
                        Text(
                          formatPercent(totals.percent),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: pnlColor,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: AppTheme.muted)),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.number.copyWith(fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class HoldingsList extends StatefulWidget {
  const HoldingsList({
    super.key,
    required this.holdings,
    required this.sort,
    required this.onOpen,
  });

  final List<Holding> holdings;
  final HoldingSort sort;
  final ValueChanged<String> onOpen;

  @override
  State<HoldingsList> createState() => _HoldingsListState();
}

class _HoldingsListState extends State<HoldingsList> {
  final List<VoidCallback> _detach = [];
  MarketRepository? _feed;
  List<String> _order = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final feed = AppScope.of(context).feed;
    if (identical(feed, _feed)) return;
    _feed = feed;
    _bind();
    _order = _sorted();
  }

  @override
  void didUpdateWidget(HoldingsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed = !_sameHoldings(oldWidget.holdings, widget.holdings);
    if (changed) _bind();
    if (changed || oldWidget.sort != widget.sort) _order = _sorted();
  }

  void _bind() {
    _unbind();
    final feed = _feed;
    if (feed == null) return;
    for (final holding in widget.holdings) {
      final quote = feed.watch(holding.symbol);
      quote.addListener(_onQuote);
      _detach.add(() => quote.removeListener(_onQuote));
    }
  }

  void _unbind() {
    for (final cancel in _detach) {
      cancel();
    }
    _detach.clear();
  }

  void _onQuote() {
    if (!mounted) return;
    final next = _sorted();
    if (_sameOrder(_order, next)) return;
    setState(() => _order = next);
  }

  List<String> _sorted() {
    final feed = _feed;
    if (feed == null) {
      return [for (final holding in widget.holdings) holding.symbol];
    }
    return [
      for (final holding in sortHoldings(
        widget.holdings,
        (symbol) => feed.current(symbol).ltp,
        widget.sort,
      ))
        holding.symbol,
    ];
  }

  @override
  void dispose() {
    _unbind();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bySymbol = {
      for (final holding in widget.holdings) holding.symbol: holding,
    };
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _order.length,
      itemBuilder: (context, index) {
        final symbol = _order[index];
        final holding = bySymbol[symbol];
        if (holding == null) return const SizedBox.shrink();
        return HoldingRow(
          key: ValueKey(symbol),
          holding: holding,
          onTap: () => widget.onOpen(symbol),
        );
      },
    );
  }
}

class HoldingRow extends StatelessWidget {
  const HoldingRow({super.key, required this.holding, required this.onTap});

  final Holding holding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final position = holding;
    return LiveSymbolBuilder(
      symbol: position.symbol,
      builder: (context, quote) {
        final current = PositionMath.currentValuePaise(position, quote.ltp);
        final pnl = PositionMath.pnlPaise(position, quote.ltp);
        final percent = PositionMath.pnlPercentHundredths(position, quote.ltp);
        final pnlColor = AppTheme.signColor(pnl);
        final meta = TextStyle(
          color: AppTheme.muted,
          fontSize: 12,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
        return RepaintBoundary(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          position.symbol,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          formatMoney(Money(pnl), signed: true),
                          style: AppTheme.number.copyWith(
                            color: pnlColor,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${position.quantity} × ${formatMoney(position.averageCost)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: meta,
                          ),
                        ),
                        Text(
                          formatPercent(percent),
                          style: meta.copyWith(color: pnlColor),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              text: 'LTP ',
                              style: meta,
                              children: [
                                TextSpan(
                                  text: formatMoney(quote.ltp),
                                  style: meta.copyWith(
                                    color: AppTheme.signColor(
                                      quote.change.paise,
                                    ),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            'Value ${formatMoney(Money(current))}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: meta,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1, color: AppTheme.line),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

bool _sameHoldings(List<Holding> a, List<Holding> b) {
  if (a.length != b.length) return false;
  final bySymbol = {for (final holding in b) holding.symbol: holding};
  for (final holding in a) {
    final other = bySymbol[holding.symbol];
    if (other == null ||
        other.quantity != holding.quantity ||
        other.totalCostPaise != holding.totalCostPaise) {
      return false;
    }
  }
  return true;
}

bool _sameOrder(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
