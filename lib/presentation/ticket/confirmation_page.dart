import 'package:flutter/material.dart';
import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme.dart';
import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';

class ConfirmationPage extends StatelessWidget {
  const ConfirmationPage({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolio;
    final order = portfolio.orderById(orderId);
    if (order == null) {
      return const Scaffold(body: Center(child: Text('Order not found')));
    }
    final buy = order.side == OrderSide.buy;
    final sideColor = buy ? AppTheme.up : AppTheme.down;
    final holding = portfolio.holdingFor(order.symbol);
    final position = holding == null
        ? 'Position closed'
        : 'Now holding ${holding.quantity} · avg ${formatMoney(holding.averageCost)}';
    return Scaffold(
      appBar: AppBar(title: const Text('Order placed')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: sideColor.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          color: sideColor,
                          size: 36,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${buy ? 'Bought' : 'Sold'} ${order.symbol}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      StockCatalog.nameOf(order.symbol),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTheme.muted),
                    ),
                    const SizedBox(height: 24),
                    _Line(
                      label: 'Side',
                      value: buy ? 'Buy' : 'Sell',
                      valueColor: sideColor,
                    ),
                    _Line(label: 'Quantity', value: '${order.quantity}'),
                    _Line(label: 'Fill price', value: formatMoney(order.price)),
                    _Line(
                      label: 'Order value',
                      value: formatMoney(order.value),
                    ),
                    _Line(
                      label: 'Wallet',
                      value: formatMoney(portfolio.balance),
                    ),
                    _Line(label: 'Position', value: position),
                    _Line(
                      label: 'Time',
                      value: formatTimestamp(order.executedAt),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: () {
                      AppScope.of(context).shell.select(2);
                      Navigator.of(context).pop();
                    },
                    child: const Text('View holdings'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () {
                      AppScope.of(context).shell.select(3);
                      Navigator.of(context).pop();
                    },
                    child: const Text('View orders'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: const TextStyle(color: AppTheme.muted)),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTheme.number.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppTheme.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
