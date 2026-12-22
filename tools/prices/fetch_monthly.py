#!/usr/bin/env python3
"""Lädt echte Monatsschlusskurse (in EUR, inkl. Dividenden) für alle Katalogwerte.

Quelle: Yahoo Finance, "adjclose" (dividendenbereinigt = Gesamtrendite).
Kurse in Fremdwährung werden mit dem Wechselkurs desselben Monats in EUR umgerechnet.

Aufruf (aus dem Repo-Hauptordner):
    python3 tools/prices/fetch_monthly.py             # alles neu
    python3 tools/prices/fetch_monthly.py TSL3 3AMD   # nur diese Werte in der vorhandenen Datei ersetzen

Schreibt assets/prices/monthly.json:
    {"source": ..., "updated": "JJJJ-MM-TT", "months": ["2015-12", ...],
     "prices": {"IWDA": [12.34, ...], ...}}
Monate vor dem Börsengang eines Werts sind null. Der letzte Monat ist der laufende
(letzter verfügbarer Tageskurs).
"proxies" nennt Werte, die über einen vergleichbaren echten ETF/Index angenähert sind
(siehe mapping.py), mit dessen Kürzel.
"""
import bisect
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

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from mapping import PROXY, SAME, SPLITS  # noqa: E402

ROOT = pathlib.Path(__file__).resolve().parents[2]
CATALOG = ROOT / 'lib' / 'data' / 'catalog.dart'
OUT = ROOT / 'assets' / 'prices' / 'monthly.json'
MONTHS = 121  # 10 Jahre + Startmonat

SUFFIX = {
    'XETR': '.DE', 'XLON': '.L', 'XPAR': '.PA', 'XSWX': '.SW', 'XAMS': '.AS', 'XSTO': '.ST',
    'XMIL': '.MI', 'XCSE': '.CO', 'XMAD': '.MC', 'XOSL': '.OL', 'XHEL': '.HE', 'XWBO': '.VI',
    'XBRU': '.BR', 'XLIS': '.LS', 'XDUB': '.IR',
}
ASIA_ETC = ('.HK', '.KS', '.T', '.AX', '.NS', '.TO', '.WA')
# Yahoo-Wechselkurs "EURxxx=X" = xxx pro 1 EUR. Teiler für Unterwährungen (Pence, Agorot).
FX = {'USD': ('EURUSD=X', 1), 'GBP': ('EURGBP=X', 1), 'GBp': ('EURGBP=X', 100), 'CHF': ('EURCHF=X', 1),
      'SEK': ('EURSEK=X', 1), 'DKK': ('EURDKK=X', 1), 'NOK': ('EURNOK=X', 1), 'JPY': ('EURJPY=X', 1),
      'CAD': ('EURCAD=X', 1), 'HKD': ('EURHKD=X', 1), 'AUD': ('EURAUD=X', 1), 'KRW': ('EURKRW=X', 1),
      'INR': ('EURINR=X', 1), 'ILA': ('EURILS=X', 100), 'ZAc': ('EURZAR=X', 100), 'PLN': ('EURPLN=X', 1)}


def catalog():
    text = CATALOG.read_text(encoding='utf-8').split('const retiredAssets')[0]  # ohne nicht mehr gehandelte Werte
    out = []
    for body in text.split('Asset(')[1:]:
        sym = re.search(r"symbol: '([^']*)'", body)
        cls = re.search(r"assetClass: AssetClass\.(\w+)", body)
        prov = re.search(r"providerSymbol: '([^']*)'", body)
        if sym and cls and prov:
            out.append((sym.group(1), cls.group(1), prov.group(1)))
    return out


def yahoo_ticker(sym, cls, prov):
    """(Yahoo-Kürzel, Hebel, angenähert?)"""
    if sym in SAME:
        return SAME[sym], 1, False
    if sym in PROXY:
        p = PROXY[sym]
        t, k = p if isinstance(p, tuple) else (p, 1)
        return t, k, True
    return _rule_ticker(sym, cls, prov), 1, False


def _rule_ticker(sym, cls, prov):
    if cls == 'crypto':
        return f'{sym}-USD'
    if ':' in prov:
        t, ex = prov.split(':', 1)
        return t.replace('.', '-') + SUFFIX.get(ex, '')
    if prov.endswith(ASIA_ETC):  # schon mit Yahoo-Endung, z. B. 9992.HK
        return prov
    return prov.replace('.', '-')


def month_key(ts):
    d = dt.datetime.fromtimestamp(ts, dt.timezone.utc) + dt.timedelta(hours=14)  # Zeitzonen-Versatz abfangen
    return f'{d.year:04d}-{d.month:02d}'


def fetch(ticker, tries=6, interval='1mo'):
    url = f'https://query1.finance.yahoo.com/v8/finance/chart/{urllib.parse.quote(ticker)}?range=11y&interval={interval}&events=div,splits'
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
            if interval != '1mo':
                return cur, [(t, c) for t, c in zip(ts, closes) if c is not None and c > 0]
            series = {}
            for t, c in zip(ts, closes):
                if c is not None and c > 0:
                    series[month_key(t)] = c  # letzter Eintrag des Monats gewinnt
            return cur, series
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None, {}
            time.sleep(5 * 2 ** i)  # 429: zu viele Anfragen
        except Exception:
            time.sleep(2 ** i)
    return None, {}


def fetch_leveraged(ticker, k):
    """Hebel-/Short-Produkt: tägliche Rendite × k, täglich neu gewichtet, Monatsende."""
    cur, days = fetch(ticker, interval='1d')
    if not days:
        return None, {}
    v, series = 100.0, {}
    series[month_key(days[0][0])] = v
    for (_, a), (t, b) in zip(days, days[1:]):
        v *= max(1 + k * (b / a - 1), 0.0001)
        series[month_key(t)] = v
    return cur, series


def fetch_split_adjusted(ticker, base, k):
    """Echte Tageskurse eines Hebel-/Short-Produkts, Splits bereinigt, Monatsende.

    Ein Tagessprung, der mehr als das 8-Fache von Hebel × Basiswert abweicht, ist ein Split oder ein
    falscher Kurs. Für diesen einen Tag zählt die erwartete Rendite, sonst immer der echte Kurs.
    Nach einer Lücke von mehr als 30 Tagen beginnt die Reihe neu. Der letzte Wert ist der echte Kurs.
    """
    cur, days = fetch(ticker, interval='1d')
    _, bdays = fetch(base, interval='1d')
    if not days or not bdays:
        return None, {}
    bt = [t for t, _ in bdays]

    def base_at(t):  # Schlusskurs am selben Handelstag oder davor
        day = t // 86400
        return bdays[max(bisect.bisect_left(bt, (day + 1) * 86400) - 1, 0)][1]

    v, out = 1.0, [(days[0][0], 1.0)]
    for (ta, a), (tb, b) in zip(days, days[1:]):
        if tb - ta > 30 * 86400:
            v, out = 1.0, [(tb, 1.0)]
            continue
        q = b / a
        expected = max(1 + k * (base_at(tb) / base_at(ta) - 1), 0.02)
        v *= expected if not 1 / 8 < q / expected < 8 else q
        out.append((tb, v))
    scale = days[-1][1] / v
    return cur, {month_key(t): x * scale for t, x in out}


def clean(row, crypto):
    """Offensichtliche Datenfehler bei Yahoo beheben.

    - Aktien/ETFs: Sprung um Faktor ~100 = Pence/Pfund- bzw. Einheitenwechsel -> Rest umrechnen.
    - Aktien/ETFs: einzelner Ausreißer, der im Folgemonat zurückspringt -> Mittelwert der Nachbarn.
    - Krypto: Sprung um mehr als Faktor 20 = Kurse eines anderen Tokens vor dem Start -> davor verwerfen.
    """
    r = list(row)
    idx = [i for i, v in enumerate(r) if v is not None]
    if crypto:
        for a, b in zip(idx, idx[1:]):
            q = r[b] / r[a]
            if q > 20 or q < 1 / 20:
                for j in range(b):
                    r[j] = None
        return r
    for a, b in zip(idx, idx[1:]):
        q = r[b] / r[a]
        for f in (100, 1 / 100):
            if 0.5 * f < q < 2 * f:
                for j in range(b, len(r)):
                    if r[j] is not None:
                        r[j] /= f
    for i in range(1, len(r) - 1):
        a, b, c = r[i - 1], r[i], r[i + 1]
        if a and b and c and ((b / a > 3 and c / b < 1 / 3) or (b / a < 1 / 3 and c / b > 3)):
            r[i] = (a * c) ** 0.5
    return r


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
    only = set(sys.argv[1:])
    old = json.loads(OUT.read_text(encoding='utf-8')) if only else None
    if only:
        assets = [a for a in assets if a[0] in only]
        if old['months'] != months:
            sys.exit('Die vorhandene Datei hat andere Monate, bitte alles neu laden.')
    fx = {}
    for cur, (t, _) in FX.items():
        if t not in fx:
            fx[t] = fetch(t)[1]
    prices, missing, proxies = {}, [], {}
    cache = {}

    def series_for(t, k):
        if (t, k) not in cache:
            if k != 1:
                cache[(t, k)] = fetch_leveraged(t, k)
            else:
                cur, ser = fetch(t)
                if len(ser) < 13:
                    # Yahoo liefert für manche Kürzel nur den letzten Monat: Tageskurse zum Monatsende verdichten
                    c2, days = fetch(t, interval='1d')
                    alt = {month_key(ts): c for ts, c in days} if days else {}
                    if len(alt) > len(ser):
                        cur, ser = c2, alt
                cache[(t, k)] = (cur, ser)
        return cache[(t, k)]

    def one(a):
        sym, cls, prov = a
        if sym in SPLITS:
            return a, SPLITS[sym][0], 1, False, fetch_split_adjusted(*SPLITS[sym])
        t, k, approx = yahoo_ticker(sym, cls, prov)
        return a, t, k, approx, series_for(t, k)

    with concurrent.futures.ThreadPoolExecutor(8) as ex:
        results = list(ex.map(one, assets))
    for (sym, cls, prov), t, k, approx, (cur, series) in results:
        if not series:
            missing.append(f'{sym}->{t}')
            continue
        if cur != 'EUR' and cur not in FX:
            missing.append(f'{sym}({cur})')
            continue
        row = []
        for mo in months:
            v = series.get(mo)
            if v is not None and cur != 'EUR':
                ft, div = FX[cur]
                r = fx[ft].get(mo)
                v = v / div / r if r else None
            row.append(sig(v) if v is not None else None)
        row = [sig(v) if v is not None else None for v in clean(row, cls == 'crypto')]
        # Lücken mitten in der Reihe mit dem Vormonat füllen (kein Handel = Kurs unverändert)
        first = next((i for i, v in enumerate(row) if v is not None), None)
        if first is None or row[-1] is None and row[-2] is None:
            missing.append(f'{sym}->{t}')
            continue
        for i in range(first + 1, len(row)):
            if row[i] is None:
                row[i] = row[i - 1]
        prices[sym] = row
        if approx:
            proxies[sym] = t if k == 1 else f'{t} ×{k}'
    if only:
        for sym in prices:
            old['proxies'].pop(sym, None)
        prices = {**old['prices'], **prices}
        proxies = {**old['proxies'], **proxies}
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({
        'source': 'Yahoo Finance (dividendenbereinigte Monatsschlusskurse, in EUR umgerechnet)',
        'updated': dt.date.today().isoformat(),
        'months': months,
        'prices': prices,
        'proxies': proxies,
    }, separators=(',', ':')), encoding='utf-8')
    print(f'{len(prices)} Werte ({len(proxies)} angenähert), fehlend: {len(missing)}', file=sys.stderr)
    print(' '.join(missing), file=sys.stderr)


if __name__ == '__main__':
    main()
