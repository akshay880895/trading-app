import 'package:flutter/material.dart';
import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/core/theme.dart';
import 'package:trading_app/domain/catalog.dart';
import 'package:trading_app/domain/models.dart';
import 'package:trading_app/domain/repositories.dart';
import 'package:trading_app/presentation/ticket/ticket_page.dart';
import 'package:trading_app/presentation/widgets/balance_strip.dart';
import 'package:trading_app/presentation/widgets/empty_view.dart';
import 'package:trading_app/presentation/widgets/live_quote.dart';

enum WatchMenuAction { create, rename, delete }

class WatchlistPage extends StatelessWidget {
  const WatchlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    final watchlists = AppScope.of(context).watchlists;
    return ListenableBuilder(
      listenable: watchlists,
      builder: (context, child) {
        final active = watchlists.active;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlist'),
            actions: [
              if (active != null)
                IconButton(
                  tooltip: 'Add stocks',
                  onPressed: () => _showPicker(context, active.id),
                  icon: const Icon(Icons.add),
                ),
              PopupMenuButton<WatchMenuAction>(
                tooltip: 'Watchlist actions',
                onSelected: (action) {
                  _onMenu(context, active, action);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: WatchMenuAction.create,
                    child: Text('New watchlist'),
                  ),
                  if (active != null)
                    const PopupMenuItem(
                      value: WatchMenuAction.rename,
                      child: Text('Rename'),
                    ),
                  if (active != null)
                    const PopupMenuItem(
                      value: WatchMenuAction.delete,
                      child: Text('Delete'),
                    ),
                ],
              ),
            ],
          ),
          body: active == null
              ? EmptyView(
                  icon: Icons.bookmark_border,
                  title: 'No watchlists',
                  message:
                      'Create a watchlist to follow prices and place orders.',
                  actionLabel: 'Create watchlist',
                  onAction: () {
                    _create(context);
                  },
                )
              : Column(
                  children: [
                    const BalanceStrip(),
                    _WatchlistChips(
                      repository: watchlists,
                      activeId: active.id,
                    ),
                    const Divider(height: 1, color: AppTheme.line),
                    Expanded(
                      child: active.symbols.isEmpty
                          ? EmptyView(
                              icon: Icons.playlist_add,
                              title: 'This watchlist is empty',
                              message:
                                  'Add any of the 10 listed stocks. Prices update live.',
                              actionLabel: 'Add stocks',
                              onAction: () => _showPicker(context, active.id),
                            )
                          : _WatchlistBoard(watchlist: active),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Future<void> _onMenu(
    BuildContext context,
    Watchlist? active,
    WatchMenuAction action,
  ) {
    return switch (action) {
      WatchMenuAction.create => _create(context),
      WatchMenuAction.rename => _rename(context, active!),
      WatchMenuAction.delete => _delete(context, active!),
    };
  }

  Future<void> _create(BuildContext context) async {
    final repository = AppScope.of(context).watchlists;
    final name = await _askName(
      context,
      title: 'New watchlist',
      confirm: 'Create',
      initial: '',
      validate: repository.validateName,
    );
    if (name == null) return;
    final error = repository.create(name);
    if (error != null && context.mounted) _toast(context, error);
  }

  Future<void> _rename(BuildContext context, Watchlist watchlist) async {
    final repository = AppScope.of(context).watchlists;
    final name = await _askName(
      context,
      title: 'Rename watchlist',
      confirm: 'Save',
      initial: watchlist.name,
      validate: (value) =>
          repository.validateName(value, ignoreId: watchlist.id),
    );
    if (name == null) return;
    final error = repository.rename(watchlist.id, name);
    if (error != null && context.mounted) _toast(context, error);
  }

  Future<void> _delete(BuildContext context, Watchlist watchlist) async {
    final repository = AppScope.of(context).watchlists;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete watchlist?'),
          content: Text(
            '${watchlist.name} will be removed. Holdings and prices stay as they are.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed == true) repository.delete(watchlist.id);
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _WatchlistChips extends StatelessWidget {
  const _WatchlistChips({required this.repository, required this.activeId});

  final WatchlistRepository repository;
  final String activeId;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        itemCount: repository.watchlists.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final watchlist = repository.watchlists[index];
          return ChoiceChip(
            key: ValueKey(watchlist.id),
            label: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                watchlist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            selected: watchlist.id == activeId,
            onSelected: (selected) => repository.select(watchlist.id),
          );
        },
      ),
    );
  }
}

class _WatchlistBoard extends StatelessWidget {
  const _WatchlistBoard({required this.watchlist});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context).watchlists;
    final symbols = watchlist.symbols;
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: symbols.length,
      onReorder: (oldIndex, newIndex) =>
          repository.reorder(watchlist.id, oldIndex, newIndex),
      proxyDecorator: (child, index, animation) {
        return AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            return Material(
              elevation: 6 * animation.value,
              color: AppTheme.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              child: child,
            );
          },
          child: child,
        );
      },
      itemBuilder: (context, index) {
        final symbol = symbols[index];
        return ReorderableDelayedDragStartListener(
          key: ValueKey(symbol),
          index: index,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LiveQuoteTile(
                symbol: symbol,
                onTap: () => openTicket(context, symbol),
                leading: ReorderableDragStartListener(
                  index: index,
                  child: const MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: SizedBox(
                      width: 44,
                      height: 48,
                      child: Icon(
                        Icons.drag_handle,
                        color: AppTheme.muted,
                        semanticLabel: 'Reorder',
                      ),
                    ),
                  ),
                ),
                trailing: IconButton(
                  tooltip: 'Remove',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _remove(context, repository, symbol, index),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ),
              const Divider(height: 1, thickness: 1, color: AppTheme.line),
            ],
          ),
        );
      },
    );
  }

  void _remove(
    BuildContext context,
    WatchlistRepository repository,
    String symbol,
    int index,
  ) {
    repository.removeSymbol(watchlist.id, symbol);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$symbol removed'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => repository.insertSymbol(watchlist.id, symbol, index),
        ),
      ),
    );
  }
}

Future<void> _showPicker(BuildContext context, String watchlistId) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => StockPickerSheet(watchlistId: watchlistId),
  );
}

class StockPickerSheet extends StatelessWidget {
  const StockPickerSheet({super.key, required this.watchlistId});

  final String watchlistId;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context).watchlists;
    final height = MediaQuery.sizeOf(context).height * 0.72;
    return ListenableBuilder(
      listenable: repository,
      builder: (context, child) {
        final symbols = _symbolsOf(repository);
        return SizedBox(
          height: height,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Add stocks',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: StockCatalog.all.length,
                  itemBuilder: (context, index) {
                    final stock = StockCatalog.all[index];
                    final added = symbols.contains(stock.symbol);
                    return InkWell(
                      onTap: added
                          ? null
                          : () =>
                                repository.addSymbol(watchlistId, stock.symbol),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stock.symbol,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    stock.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTheme.muted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                LivePriceLabel(symbol: stock.symbol),
                                const SizedBox(height: 2),
                                Text(
                                  added ? 'Added' : 'Add',
                                  style: TextStyle(
                                    color: added
                                        ? AppTheme.muted
                                        : AppTheme.accent,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Set<String> _symbolsOf(WatchlistRepository repository) {
    for (final watchlist in repository.watchlists) {
      if (watchlist.id == watchlistId) return watchlist.symbols.toSet();
    }
    return const {};
  }
}

Future<String?> _askName(
  BuildContext context, {
  required String title,
  required String confirm,
  required String initial,
  required String? Function(String name) validate,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _NameDialog(
      title: title,
      confirm: confirm,
      initial: initial,
      validate: validate,
    ),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.confirm,
    required this.initial,
    required this.validate,
  });

  final String title;
  final String confirm;
  final String initial;
  final String? Function(String name) validate;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final error = widget.validate(_controller.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, _controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        maxLength: 32,
        onSubmitted: (value) => _submit(),
        decoration: InputDecoration(
          labelText: 'Name',
          errorText: _error,
          counterText: '',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: Text(widget.confirm)),
      ],
    );
  }
}
