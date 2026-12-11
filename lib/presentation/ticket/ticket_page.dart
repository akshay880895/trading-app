import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme.dart';
import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';
import 'package:trading_app/domain/trading.dart';
import 'package:trading_app/presentation/ticket/confirmation_page.dart';
import 'package:trading_app/presentation/widgets/live_quote.dart';

void openTicket(BuildContext context, String symbol) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (context) => TicketPage(symbol: symbol)),
  );
}

class TicketPage extends StatefulWidget {
  const TicketPage({super.key, required this.symbol});

  final String symbol;

  @override
  State<TicketPage> createState() => _TicketPageState();
}

class _TicketPageState extends State<TicketPage> {
  final TextEditingController _quantity = TextEditingController();
  OrderSide _side = OrderSide.buy;
  bool _dirty = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _quantity.addListener(() => _dirty = true);
  }

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _submit() {
    if (_busy) return;
    _dirty = true;
    final parsed = QuantityParser.parse(_quantity.text);
    if (parsed.quantity == null) {
      setState(() {});
      return;
    }
    _busy = true;
    final result = AppScope.of(context).portfolio.placeOrder(
      symbol: widget.symbol,
      side: _side,
      quantity: parsed.quantity!,
    );
    if (!mounted) return;
    if (result is! TradeSuccess) {
      setState(() => _busy = false);
      return;
    }
    final orderId = result.order.id;
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) => ConfirmationPage(orderId: orderId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!StockCatalog.contains(widget.symbol)) {
      return const Scaffold(body: Center(child: Text('Unknown stock')));
    }
    final scope = AppScope.of(context);
    final quoteListenable = scope.feed.watch(widget.symbol);
    return Scaffold(
      appBar: AppBar(title: Text(widget.symbol)),
      body: ListenableBuilder(
        listenable: Listenable.merge([quoteListenable, _quantity]),
        builder: (context, child) {
          final quote = quoteListenable.value;
          final holding = scope.portfolio.holdingFor(widget.symbol);
          final parsed = QuantityParser.parse(_quantity.text);
          final error =
              parsed.message ??
              OrderExecutor.rejection(
                balancePaise: scope.portfolio.balance.paise,
                holding: holding,
                quote: quote,
                side: _side,
                quantity: parsed.quantity!,
              );
          final showError = _dirty && error != null;
          final projected = parsed.quantity == null
              ? null
              : quote.ltp * parsed.quantity!;
          final canSubmit = error == null && !_busy;
          final changeColor = AppTheme.signColor(quote.change.paise);
          return Column(
            children: [
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  children: [
                    Text(
                      StockCatalog.nameOf(widget.symbol),
                      style: const TextStyle(color: AppTheme.muted),
                    ),
                    const SizedBox(height: 8),
                    LiveSymbolBuilder(
                      symbol: widget.symbol,
                      builder: (context, live) {
                        return TickFlash(
                          paise: live.ltp.paise,
                          child: Text(
                            formatMoney(live.ltp),
                            style: AppTheme.number.copyWith(
                              fontSize: 32,
                              color: AppTheme.signColor(live.change.paise),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatMoney(quote.change, signed: true)}  ${formatPercent(quote.changePercentHundredths)}',
                      style: TextStyle(
                        color: changeColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SegmentedButton<OrderSide>(
                      segments: const [
                        ButtonSegment(value: OrderSide.buy, label: Text('Buy')),
                        ButtonSegment(
                          value: OrderSide.sell,
                          label: Text('Sell'),
                        ),
                      ],
                      selected: {_side},
                      onSelectionChanged: (selection) =>
                          setState(() => _side = selection.first),
                      style: ButtonStyle(
                        foregroundColor: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          if (!states.contains(WidgetState.selected)) {
                            return AppTheme.text;
                          }
                          return _side == OrderSide.buy
                              ? AppTheme.up
                              : AppTheme.down;
                        }),
                        backgroundColor: WidgetStateProperty.resolveWith((
                          states,
                        ) {
                          if (!states.contains(WidgetState.selected)) {
                            return AppTheme.surfaceAlt;
                          }
                          return (_side == OrderSide.buy
                                  ? AppTheme.up
                                  : AppTheme.down)
                              .withValues(alpha: 0.16);
                        }),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const ValueKey('quantity'),
                      controller: _quantity,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
                        LengthLimitingTextInputFormatter(10),
                      ],
                      onSubmitted: (value) => _submit(),
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        helperText: 'Whole number of shares',
                      ),
                    ),
                    const SizedBox(height: 16),
                    _InfoRow(
                      label: 'Available',
                      value: formatMoney(scope.portfolio.balance),
                    ),
                    const SizedBox(height: 6),
                    _InfoRow(
                      label: 'Held',
                      value: '${holding?.quantity ?? 0} shares',
                    ),
                    const SizedBox(height: 6),
                    _InfoRow(
                      label: _side == OrderSide.buy
                          ? 'Estimated debit'
                          : 'Estimated credit',
                      value: projected == null ? '—' : formatMoney(projected),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  4,
                  20,
                  12 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (showError) ...[
                      Text(
                        error,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.down,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    FilledButton(
                      onPressed: canSubmit ? _submit : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: _side == OrderSide.buy
                            ? AppTheme.up
                            : AppTheme.down,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppTheme.surfaceAlt,
                        disabledForegroundColor: AppTheme.muted,
                      ),
                      child: Text(
                        _side == OrderSide.buy
                            ? 'Buy ${widget.symbol}'
                            : 'Sell ${widget.symbol}',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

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
            textAlign: TextAlign.end,
            style: AppTheme.number.copyWith(fontSize: 14),
          ),
        ),
      ],
    );
  }
}
