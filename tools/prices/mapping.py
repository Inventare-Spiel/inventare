"""Zuordnung von Katalogwerten zu Yahoo-Finance-Kürzeln, wo die einfache Regel
(Kürzel + Börsenendung) nicht trifft. Wird von fetch_monthly.py gelesen.

SAME:  derselbe Wert unter anderem Kürzel/Börsenplatz (echte Kurse des Produkts).
SPLITS: echte Kurse des Produkts, Splits selbst bereinigt.
PROXY: echte Produkte ohne brauchbare Kursreihe, aus dem Basiswert nachgerechnet.
       Die App kennzeichnet sie als "nachgerechnet aus ...".
Im Katalog stehen nur Werte, die es wirklich gibt (frühere Spiel-ETFs wurden ersetzt,
alte Kürzel leiten lib/data/symbol_aliases.dart um).
"""

SAME = {
    # Aktien (Börsenkürzel bei Yahoo anders)
    'FER': 'FER.MC', 'BP': 'BP.L', 'RR': 'RR.L', 'BA.L': 'BA.L', 'NG': 'NG.L', 'AV': 'AV.L', 'JD': 'JD.L',
    'TOELY': '8035.T',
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
    'ONE': 'ONE3945-USD', 'GOAT': 'GOAT33440-USD', 'ACT': 'ACT33566-USD', 'BEAM': 'BEAM28298-USD', 'SKY': 'SKY33038-USD',
    'ATH': 'ATH30083-USD', 'GRASS': 'GRASS32956-USD', 'DRIFT': 'DRIFT31278-USD', 'DOGS': 'DOGS32698-USD',
    'SPX': 'SPX28081-USD', 'GIGA': 'GIGA30063-USD', 'MOODENG': 'MOODENG33093-USD', 'ME': 'ME32197-USD',
    'MOVE': 'MOVE32452-USD', 'TON': 'TON11419-USD', 'APE': 'APE18876-USD', 'ARB': 'ARB11841-USD',
    'AERO': 'AERO29270-USD', 'STRK': 'STRK22691-USD', 'JUP': 'JUP29210-USD',
    # ETFs an anderem Börsenplatz
    'WTAI': 'WTAI.MI', 'HDRO': 'HDRO.L',
    'XMLA': 'XMLA.L', 'ARKK': 'ARKK', 'VAGF': 'VAGF.MI',
    'NUCL': 'NUCL.SW', 'REMX': 'REMX', 'GDXJ': 'GDXJ.L',
    'IEUS': 'IEUS', 'URNM': 'URNM', 'JEPQ': 'JEPQ',
}

# Echte Hebel-/Short-Produkte, bei denen Yahoo Zusammenlegungen/Splits nicht bereinigt:
# (Yahoo-Kürzel des Produkts, Basiswert, Hebel). Es zählen die echten Tageskurse, also genau so, wie der
# Anbieter umgeschichtet hat (inkl. Kosten). Der Basiswert dient nur dazu, Splits zu erkennen.
SPLITS = {
    'SQQQ': ('QQQS.MI', 'QQQ', -3), '3DEL': ('3DEL.L', '^GDAXI', 3), '3EUS': ('3EUL.L', '^STOXX50E', 3),
    '3UKL': ('3UKL.L', '^FTSE', 3), 'TSL3': ('TSL3.L', 'TSLA', 3), '3FB': ('3FB.L', 'META', 3),
    '3CON': ('3CON.L', 'COIN', 3), '3MST': ('3MST.L', 'MSTR', 3), '3AMD': ('3AMD.L', 'AMD', 3),
    '3STS': ('3STS.MI', 'TSLA', -3), '3SNV': ('3SNV.MI', 'NVDA', -3),
}

# Bei Yahoo gibt es erst seit Kurzem Kurse: aus Tageskursen des Basiswerts nachgerechnet
# (Kürzel, Hebel), täglich neu gewichtet, ohne Kosten.
PROXY = {
    '3PLT': ('PLTR', 3),
}
