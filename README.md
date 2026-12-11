# Trading

A Flutter trading app for RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, and AXISBANK. Prices come from one in-app mock feed. Watchlists, the wallet, holdings, and orders stay on the device.

## Run

```bash
flutter pub get
flutter run
```

No backend, API keys, or code generation. `flutter test` runs the unit and widget tests.

The app opens with a ₹10,00,000.00 wallet and a watchlist named My Watchlist that already contains every stock.

## What you can do

- **Watchlist** — create, rename, and delete lists. Add stocks from the picker, press and hold a row and then drag to reorder, and remove a row. Tap a row to trade.
- **Market** — live prices for all 10 stocks. Each tick flashes green when that price rises and red when it falls. The speed icon sets the tick rate from 1 to 10 ticks per second per stock.
- **Ticket** — Buy or Sell, whole-share quantity, live last price, and a live estimate. Buy is checked against the wallet. Sell is checked against shares held. The fill is the last price at the moment you submit. Sale proceeds are added back to the wallet.
- **Holdings** — quantity, average cost, last price, value, and P&L. The default sort is P&L, high to low. The summary is the sum of the rows.
- **Orders** — fills newest first.

An empty watchlist, an empty portfolio, and an empty order list each have their own empty state.

## Money

Prices and cash are integer paise (₹1 = 100 paise). Order value is quantity × last price. A holding stores the exact cost basis. The average shown on screen is that cost divided by quantity, rounded half away from zero to the nearest paise. P&L uses the exact cost basis, so the summary matches the rows.
