"""Zuordnung von Katalogwerten zu Yahoo-Finance-Kürzeln, wo die einfache Regel
(Kürzel + Börsenendung) nicht trifft. Wird von fetch_monthly.py gelesen.

SAME:  derselbe Wert unter anderem Kürzel/Börsenplatz (echte Kurse des Produkts).
PROXY: echte Produkte ohne brauchbare Kursreihe, aus dem Basiswert nachgerechnet.
       Die App kennzeichnet sie als "nachgerechnet aus ...".
Im Katalog stehen nur Werte, die es wirklich gibt (frühere Spiel-ETFs wurden ersetzt,
alte Kürzel leiten lib/data/symbol_aliases.dart um).
"""

SAME = {
    # Aktien (Börsenkürzel bei Yahoo anders)
    'ROG': 'ROP.SW', 'SHA': 'SHA0.DE',
    'FER': 'FER.MC', 'BP': 'BP.L', 'RR': 'RR.L', 'BA.L': 'BA.L', 'NG': 'NG.L', 'AV': 'AV.L', 'JD': 'JD.L',
    'TOELY': '8035.T', 'O2D': 'TELDY',
    # Krypto (Yahoo hängt bei Namensgleichheit eine Nummer an)
    'SUI': 'SUI20947-USD', 'HYPE': 'HYPE32196-USD', 'UNI': 'UNI7083-USD',
    'APT': 'APT21794-USD', 'PEPE': 'PEPE24478-USD', 'TAO': 'TAO22974-USD', 'IMX': 'IMX10603-USD',
    'STX.X': 'STX4847-USD', 'GRT': 'GRT6719-USD', 'LDO.X': 'LDO-USD', 'SAND.X': 'SAND-USD',
    'DASH.X': 'DASH-USD', 'COMP': 'COMP5692-USD', 'TRUMP': 'TRUMP35336-USD', 'PENGU': 'PENGU34466-USD',
    'ZRO': 'ZRO26997-USD', 'MNT': 'MNT27075-USD', 'POL': 'POL28321-USD', 'SONIC': 'S32684-USD',
    'GMX': 'GMX11857-USD', 'ZK': 'ZK24091-USD', 'POPCAT': 'POPCAT28782-USD', 'BRETT': 'BRETT29743-USD',
    'MORPHO': 'MORPHO34104-USD', 'HOLO': 'HOT2682-USD', 'CFON': 'CVX-USD', 'FXS': 'FRAX6953-USD',
    'MASK': 'MASK8536-USD', 'MAGIC': 'MAGIC14783-USD', 'GMT': 'GMT18069-USD', 'AXL': 'AXL17799-USD',
    'PRIME': 'PRIME23711-USD', 'RON': 'RON14101-USD', 'IO': 'IO29835-USD',
    'ATH': 'ATH30083-USD', 'GRASS': 'GRASS32956-USD', 'DRIFT': 'DRIFT31278-USD', 'DOGS': 'DOGS32698-USD',
    'SPX': 'SPX28081-USD', 'GIGA': 'GIGA30063-USD', 'MOODENG': 'MOODENG33093-USD', 'ME': 'ME32197-USD',
    'MOVE': 'MOVE32452-USD', 'TON': 'TON11419-USD', 'APE': 'APE18876-USD', 'ARB': 'ARB11841-USD',
    'AERO': 'AERO29270-USD', 'STRK': 'STRK22691-USD', 'JUP': 'JUP29210-USD',
    # ETFs an anderem Börsenplatz
    'CHIN': 'ICHN.AS', 'XDAX': 'DBXD.DE', 'WTAI': 'WTAI.MI', 'DFNS': 'DFEN.DE', 'HDRO': 'HDRO.L',
    'XMKO': 'XKS2.L', 'XMLA': 'XMLA.L', 'ARKK': 'ARKK', 'VAGF': 'VAGF.MI',
    'NUCL': 'NUCL.SW', 'REMX': 'REMX', 'GDXJ': 'GDXJ.L', 'DXS2': 'XSD2.L',
    'IEUS': 'IEUS', 'URNM': 'URNM', 'JEPQ': 'JEPQ',
    # Börsen außerhalb Europas
    'HK2800': '2800.HK', 'HK3067': '3067.HK', 'KS069500': '069500.KS', 'XIU': 'XIU.TO',
}

# Echte Hebel-/Short-Produkte, deren Kursreihe bei Yahoo fehlerhaft ist (Splits nicht bereinigt):
# aus Tageskursen des Basiswerts nachgerechnet (Kürzel, Hebel), täglich neu gewichtet, ohne Kosten.
PROXY = {
    'TSL3': ('TSLA', 3), '3PLT': ('PLTR', 3), '3MST': ('MSTR', 3), '3AMD': ('AMD', 3), '3FB': ('META', 3),
    '3CON': ('COIN', 3), '3SNV': ('NVDA', -3), '3STS': ('TSLA', -3), '3DEL': ('^GDAXI', 3), '3UKL': ('^FTSE', 3),
    'SQQQ': ('QQQ', -3),
}
