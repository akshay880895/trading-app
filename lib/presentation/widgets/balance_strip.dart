import 'package:flutter/material.dart';
import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme.dart';

class BalanceStrip extends StatelessWidget {
  const BalanceStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolio;
    return ListenableBuilder(
      listenable: portfolio,
      builder: (context, child) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: Row(
            children: [
              const Text(
                'Available',
                style: TextStyle(color: AppTheme.muted, fontSize: 12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  formatMoney(portfolio.balance),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTheme.number.copyWith(fontSize: 14),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
