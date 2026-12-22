#!/usr/bin/env python3
"""Prüft jeden Katalogwert gegen Yahoo Finance: gibt es ihn, wird er noch gehandelt, passt der Name?

Aufruf (aus dem Repo-Hauptordner): python3 tools/catalog/check_live.py
Meldet Werte ohne Kurs, ohne Handel seit mehr als 7 Tagen und Namen ohne gemeinsames Wort mit dem
echten Produkt. Abkürzungen (BMW, TSMC ...) tauchen bei den Namen auf und sind von Hand zu beurteilen.
"""
import concurrent.futures
import json
import pathlib
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / 'prices'))
from fetch_monthly import CATALOG, _rule_ticker  # noqa: E402
from mapping import SAME  # noqa: E402

MAX_AGE = 7 * 86400


def assets():
    text = CATALOG.read_text(encoding='utf-8').split('const retiredAssets')[0]
    for body in text.split('Asset(')[1:]:
        def field(k):
            m = re.search(k + r": (?:'((?:[^'\\]|\\.)*)'|\"([^\"]*)\")", body)
            return (m.group(1) or m.group(2)).replace('\\', '') if m else ''
        cls = re.search(r'assetClass: AssetClass\.(\w+)', body)
        if cls and field('symbol'):
            yield field('symbol'), field('name'), cls.group(1), field('providerSymbol')


def words(s):
    s = unicodedata.normalize('NFKD', s.lower()).encode('ascii', 'ignore').decode()
    return set(re.findall(r'[a-z0-9]{2,}', s))


def check(a):
    sym, name, cls, prov = a
    t = SAME.get(sym) or _rule_ticker(sym, cls, prov)  # bewusst ohne PROXY: das Produkt selbst muss existieren
    url = f'https://query1.finance.yahoo.com/v8/finance/chart/{urllib.parse.quote(t)}?range=1mo&interval=1d'
    err = ''
    for i in range(5):
        try:
            req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
            with urllib.request.urlopen(req, timeout=30) as r:
                res = json.load(r)['chart']['result'][0]
            meta = res['meta']
            real = f"{meta.get('longName') or ''} {meta.get('shortName') or ''}".strip()
            if time.time() - (meta.get('regularMarketTime') or 0) > MAX_AGE:
                return f'NICHT GEHANDELT  {sym} ({t}) {name} / {real}'
            if not words(name) & words(real):
                return f'NAME PRÜFEN      {sym} ({t}) {name} / {real}'
            return None
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return f'GIBT ES NICHT    {sym} ({t}) {name}'
            err = str(e)
        except Exception as e:  # noqa: BLE001
            err = str(e)
        time.sleep(2 ** i)
    return f'NICHT PRÜFBAR    {sym} ({t}) {name}: {err}'


if __name__ == '__main__':
    alle = list(assets())
    with concurrent.futures.ThreadPoolExecutor(8) as ex:
        funde = [f for f in ex.map(check, alle) if f]
    print('\n'.join(sorted(funde)))
    print(f'{len(alle)} Werte geprüft, {len(funde)} Meldungen')
