# Trading

Flutter trading assignment. One mock market feed powers watchlists, live prices, a buy/sell ticket, and holdings for these 10 stocks: RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK.

Watchlists, the wallet, holdings, and orders stay on the device. There is no backend.

## Submission

- Source: this public repository.
- Run: `flutter pub get` then `flutter run`. No API keys, code generation, or other setup. Flutter stable is enough.
- Walkthrough: record the steps at the bottom of this file and attach that video to the submission. The video is not stored in the repo.

## Run

```bash
flutter pub get
flutter run
```

No backend, API keys, or code generation. `flutter test` runs the unit and widget tests.

The app opens with a **₹10,00,000.00** wallet and a watchlist named **My Watchlist** that already contains every stock.

| Symbol | Name | Opening price |
| --- | --- | --- |
| RELIANCE | Reliance Industries | ₹1,284.50 |
| TCS | Tata Consultancy Services | ₹4,125.75 |
| INFY | Infosys | ₹1,862.30 |
| HDFCBANK | HDFC Bank | ₹1,748.90 |
| ICICIBANK | ICICI Bank | ₹1,296.40 |
| SBIN | State Bank of India | ₹824.15 |
| ITC | ITC | ₹468.75 |
| LT | Larsen & Toubro | ₹3,621.50 |
| BHARTIARTL | Bharti Airtel | ₹1,618.20 |
| AXISBANK | Axis Bank | ₹1,135.60 |

Opening prices are illustrative. Change and change % are measured from that open. The feed keeps the last traded price across restarts.

## What you can do

- **Watchlist** — create, rename, and delete lists. Add stocks from the picker, press and hold a row (or the grip) and then drag to reorder, and remove a row (Undo brings it back). Tap a row to trade.
- **Market** — live prices for all 10 stocks. The speed icon sets the tick rate from 1 to 10 ticks per second **per stock** (10 to 100 ticks per second overall). 5 and 10 are the stress rates.
- **Ticket** — Buy or Sell, whole-share quantity, live last price, and a live estimate. Buy is checked against the wallet. Sell is checked against shares held. The fill is the last price at the moment you submit. Sale proceeds are added back to the wallet.
- **Holdings** — quantity, average cost, last price, value, and P&L. The default sort is P&L, high to low, and the order moves when prices cross. The summary is the sum of the rows.
- **Orders** — fills newest first.

An empty watchlist, an empty portfolio, and an empty order list each have their own empty state.

## Money

Prices and cash are integer **paise** (₹1 = 100 paise). Order value is `quantity × last price` with no `double` math. A holding stores the exact cost basis. The average shown on screen is that cost divided by quantity, rounded half away from zero to the nearest paise. P&L uses the exact cost basis, so the summary matches the rows.

## Layout

`lib/domain` is the book: catalog, orders, P&L, and sorting. `lib/data` is the mock feed, repositories, and `shared_preferences` snapshot. `lib/presentation` is the UI. The feed gives each symbol its own `ValueNotifier`. A tick rebuilds only the widgets listening to that symbol, including after a drag reorder, because the row is keyed and subscribed by symbol rather than by list index.

## Walkthrough

Record one screen capture, about 4–6 minutes, on a phone or a narrow window. Restart the app once before you begin so the wallet is ₹10,00,000 and **My Watchlist** holds all 10 stocks. Say which feature you are showing before each step.

1. **Watchlist.** Show the live price, rupee change, and percent. Press and hold RELIANCE, drag it below TCS, and release. Point out that the price stayed with RELIANCE. Remove ITC, tap Undo, then remove it again. Open the menu, create **Banks**, and add HDFCBANK from the picker. Switch back to **My Watchlist** and show HDFCBANK has the same price in both lists. Delete **Banks** or leave it empty and show the empty state.
2. **Market.** Open Market. Prices should already be current. Open the speed icon, set **Stress 10**, and scroll the list. Prices stay green above the open and red below it. Set the rate back to **2**.
3. **Buy / Sell.** Tap RELIANCE. With the ticket open, show the last price and the estimated value change as the feed ticks. Enter `1.5`, then `0`, and show submit stays blocked. Enter `2` and place a buy. On the confirmation, open Holdings. Try to sell `5` and show the quantity error. Sell `2` and show the holding disappear and the cash return.
4. **Holdings.** Buy 1 RELIANCE and 1 TCS first if you sold them. Show quantity, average cost, last price, value, and P&L. Show the summary matches the rows. Leave the sort on P&L and wait until one row crosses the other, or switch the sort to Symbol and back. Tap a holding and show the ticket opens on that stock.
5. **Restart.** Force-quit the app and open it again. The watchlist order, the removed stock, the cash balance, and the order list should all still be there.

Attach that recording to the submission. The public repo link is the source.
