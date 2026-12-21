#!/usr/bin/env python3
"""Lädt echte Monatsschlusskurse (in EUR, inkl. Dividenden) für alle Katalogwerte.

Quelle: Yahoo Finance, "adjclose" (dividendenbereinigt = Gesamtrendite).
Kurse in Fremdwährung werden mit dem Wechselkurs desselben Monats in EUR umgerechnet.

Aufruf (aus dem Repo-Hauptordner):
    python3 tools/prices/fetch_monthly.py

Schreibt assets/prices/monthly.json:
    {"source": ..., "updated": "JJJJ-MM-TT", "months": ["2015-12", ...],
     "prices": {"IWDA": [12.34, ...], ...}}
Monate vor dem Börsengang eines Werts sind null. Der letzte Monat ist der laufende
(letzter verfügbarer Tageskurs).
"""
import concurrent.futures
import datetime as dt
import json
import pathlib
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[2]
CATALOG = ROOT / 'lib' / 'data' / 'catalog.dart'
OUT = ROOT / 'assets' / 'prices' / 'monthly.json'
MONTHS = 121  # 10 Jahre + Startmonat

SUFFIX = {
    'XETR': '.DE', 'XLON': '.L', 'XPAR': '.PA', 'XSWX': '.SW', 'XAMS': '.AS', 'XSTO': '.ST',
    'XMIL': '.MI', 'XCSE': '.CO', 'XMAD': '.MC', 'XOSL': '.OL', 'XHEL': '.HE', 'XWBO': '.VI',
    'XBRU': '.BR', 'XLIS': '.LS', 'XDUB': '.IR',
}
# Yahoo-Wechselkurs "EURxxx=X" = xxx pro 1 EUR. Teiler für Unterwährungen (Pence, Agorot).
FX = {'USD': ('EURUSD=X', 1), 'GBP': ('EURGBP=X', 1), 'GBp': ('EURGBP=X', 100), 'CHF': ('EURCHF=X', 1),
      'SEK': ('EURSEK=X', 1), 'DKK': ('EURDKK=X', 1), 'NOK': ('EURNOK=X', 1), 'JPY': ('EURJPY=X', 1),
      'CAD': ('EURCAD=X', 1), 'HKD': ('EURHKD=X', 1), 'AUD': ('EURAUD=X', 1)}


def catalog():
    text = CATALOG.read_text(encoding='utf-8')
    out = []
    for body in text.split('Asset(')[1:]:
        sym = re.search(r"symbol: '([^']*)'", body)
        cls = re.search(r"assetClass: AssetClass\.(\w+)", body)
        prov = re.search(r"providerSymbol: '([^']*)'", body)
        if sym and cls and prov:
            out.append((sym.group(1), cls.group(1), prov.group(1)))
    return out


def yahoo_ticker(sym, cls, prov):
    if cls == 'crypto':
        return f'{sym}-USD'
    if ':' in prov:
        t, ex = prov.split(':', 1)
        return t.replace('.', '-') + SUFFIX.get(ex, '')
    return prov.replace('.', '-')


def month_key(ts):
    d = dt.datetime.fromtimestamp(ts, dt.timezone.utc) + dt.timedelta(hours=14)  # Zeitzonen-Versatz abfangen
    return f'{d.year:04d}-{d.month:02d}'


def fetch(ticker, tries=4):
    url = f'https://query1.finance.yahoo.com/v8/finance/chart/{urllib.parse.quote(ticker)}?range=11y&interval=1mo&events=div,splits'
    for i in range(tries):
        try:
            req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
            with urllib.request.urlopen(req, timeout=30) as r:
                data = json.load(r)
            res = data['chart']['result'][0]
            cur = res['meta'].get('currency') or 'USD'
            ts = res.get('timestamp') or []
            ind = res['indicators']
            closes = (ind.get('adjclose') or [{}])[0].get('adjclose') or ind['quote'][0]['close']
            series = {}
            for t, c in zip(ts, closes):
                if c is not None and c > 0:
                    series[month_key(t)] = c  # letzter Eintrag des Monats gewinnt
            return cur, series
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None, {}
            time.sleep(2 ** i)
        except Exception:
            time.sleep(2 ** i)
    return None, {}


def month_list(n):
    today = dt.date.today()
    out = []
    y, m = today.year, today.month
    for _ in range(n):
        out.append(f'{y:04d}-{m:02d}')
        m -= 1
        if m == 0:
            y, m = y - 1, 12
    return out[::-1]


def sig(x, digits=6):
    return float(f'{x:.{digits}g}')


def main():
    assets = catalog()
    months = month_list(MONTHS)
    fx = {}
    for cur, (t, _) in FX.items():
        if t not in fx:
            fx[t] = fetch(t)[1]
    prices, missing = {}, []

    def one(a):
        sym, cls, prov = a
        return a, fetch(yahoo_ticker(sym, cls, prov))

    with concurrent.futures.ThreadPoolExecutor(6) as ex:
        for (sym, cls, prov), (cur, series) in ex.map(one, assets):
            if not series:
                missing.append(sym)
                continue
            if cur != 'EUR' and cur not in FX:
                missing.append(f'{sym}({cur})')
                continue
            row = []
            for mo in months:
                v = series.get(mo)
                if v is not None and cur != 'EUR':
                    t, div = FX[cur]
                    r = fx[t].get(mo)
                    v = v / div / r if r else None
                row.append(sig(v) if v is not None else None)
            # Lücken mitten in der Reihe mit dem Vormonat füllen (kein Handel = Kurs unverändert)
            first = next((i for i, v in enumerate(row) if v is not None), None)
            if first is None or row[-1] is None and row[-2] is None:
                missing.append(sym)
                continue
            for i in range(first + 1, len(row)):
                if row[i] is None:
                    row[i] = row[i - 1]
            prices[sym] = row
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({
        'source': 'Yahoo Finance (dividendenbereinigte Monatsschlusskurse, in EUR umgerechnet)',
        'updated': dt.date.today().isoformat(),
        'months': months,
        'prices': prices,
    }, separators=(',', ':')), encoding='utf-8')
    print(f'{len(prices)} von {len(assets)} Werten, fehlend: {len(missing)}', file=sys.stderr)
    print(' '.join(missing), file=sys.stderr)


if __name__ == '__main__':
    main()
