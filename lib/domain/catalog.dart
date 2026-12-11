class StockDefinition {
  const StockDefinition(this.symbol, this.name, this.openPaise);

  final String symbol;
  final String name;
  final int openPaise;
}

const initialBalancePaise = 100000000;
const defaultTickRate = 2;
const maxOrderQuantity = 1000000;
const maxWatchlists = 20;

class StockCatalog {
  static const all = <StockDefinition>[
    StockDefinition('RELIANCE', 'Reliance Industries', 128450),
    StockDefinition('TCS', 'Tata Consultancy Services', 412575),
    StockDefinition('INFY', 'Infosys', 186230),
    StockDefinition('HDFCBANK', 'HDFC Bank', 174890),
    StockDefinition('ICICIBANK', 'ICICI Bank', 129640),
    StockDefinition('SBIN', 'State Bank of India', 82415),
    StockDefinition('ITC', 'ITC', 46875),
    StockDefinition('LT', 'Larsen & Toubro', 362150),
    StockDefinition('BHARTIARTL', 'Bharti Airtel', 161820),
    StockDefinition('AXISBANK', 'Axis Bank', 113560),
  ];

  static final Map<String, StockDefinition> bySymbol = {
    for (final stock in all) stock.symbol: stock,
  };

  static List<String> get symbols => [for (final stock in all) stock.symbol];

  static bool contains(String symbol) => bySymbol.containsKey(symbol);

  static String nameOf(String symbol) => bySymbol[symbol]?.name ?? symbol;

  static int openPaiseOf(String symbol) => bySymbol[symbol]?.openPaise ?? 0;
}
