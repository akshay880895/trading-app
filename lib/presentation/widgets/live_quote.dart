import 'dart:async';

import 'package:flutter/material.dart';
import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme.dart';
import 'package:trading_app/domain/models.dart';

typedef QuoteWidgetBuilder =
    Widget Function(BuildContext context, StockQuote quote);

class LiveSymbolBuilder extends StatelessWidget {
  const LiveSymbolBuilder({
    super.key,
    required this.symbol,
    required this.builder,
  });

  final String symbol;
  final QuoteWidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    return ValueListenableBuilder<StockQuote>(
      valueListenable: feed.watch(symbol),
      builder: (context, quote, child) => builder(context, quote),
    );
  }
}

/// Brief green or red wash on the last price. Green means this tick rose,
/// red means it fell. The text color stays tied to the move from the open.
class TickFlash extends StatefulWidget {
  const TickFlash({super.key, required this.paise, required this.child});

  final int paise;
  final Widget child;

  @override
  State<TickFlash> createState() => _TickFlashState();
}

class _TickFlashState extends State<TickFlash> {
  static const _hold = Duration(milliseconds: 240);
  Color _color = Colors.transparent;
  Timer? _timer;

  @override
  void didUpdateWidget(TickFlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paise == widget.paise) return;
    _timer?.cancel();
    _color = widget.paise > oldWidget.paise
        ? AppTheme.upFlash
        : AppTheme.downFlash;
    _timer = Timer(_hold, () {
      if (!mounted) return;
      setState(() => _color = Colors.transparent);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: _color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: widget.child,
    );
  }
}

class LiveQuoteTile extends StatelessWidget {
  const LiveQuoteTile({
    super.key,
    required this.symbol,
    this.onTap,
    this.leading,
    this.trailing,
  });

  final String symbol;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ?leading,
        Expanded(
          child: _RowTap(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 8, 10),
              child: LiveSymbolBuilder(
                symbol: symbol,
                builder: (context, quote) {
                  final color = AppTheme.signColor(quote.change.paise);
                  return Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              quote.symbol,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${formatMoney(quote.change, signed: true)}  ${formatPercent(quote.changePercentHundredths)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: color,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TickFlash(
                        paise: quote.ltp.paise,
                        child: Text(
                          formatMoney(quote.ltp),
                          style: AppTheme.number.copyWith(
                            fontSize: 15,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class _RowTap extends StatefulWidget {
  const _RowTap({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<_RowTap> createState() => _RowTapState();
}

class _RowTapState extends State<_RowTap> {
  Offset? _down;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) => _down = event.position,
      onPointerCancel: (event) => _down = null,
      onPointerUp: (event) {
        final down = _down;
        _down = null;
        if (down != null && (event.position - down).distance < 18) {
          widget.onTap?.call();
        }
      },
      child: widget.child,
    );
  }
}

class LivePriceLabel extends StatelessWidget {
  const LivePriceLabel({super.key, required this.symbol, this.style});

  final String symbol;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    return ValueListenableBuilder<StockQuote>(
      valueListenable: feed.watch(symbol),
      builder: (context, quote, child) {
        final color = AppTheme.signColor(quote.change.paise);
        return Text(
          formatMoney(quote.ltp),
          style: (style ?? AppTheme.number.copyWith(fontSize: 13)).copyWith(
            color: color,
          ),
        );
      },
    );
  }
}
