"""Zuordnung von Katalogwerten zu Yahoo-Finance-Kürzeln, wo die einfache Regel
(Kürzel + Börsenendung) nicht trifft. Wird von fetch_monthly.py gelesen.

SAME:  derselbe Wert unter anderem Kürzel/Börsenplatz (echte Kurse des Produkts).
PROXY: Für den Wert gibt es keine Kursreihe (zu neu, nicht bei Yahoo, oder ein Spiel-ETF
       ohne echtes Vorbild). Dann wird der Index/ETF genommen, der dasselbe Marktsegment
       abbildet. Die App kennzeichnet diese Werte als "angenähert über ...".
       Eintrag: Kürzel oder (Kürzel, Hebel). Bei Hebel != 1 wird aus TAGESkursen mit
       täglicher Neugewichtung gerechnet, wie bei echten Hebel- und Short-ETFs (ohne Kosten).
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
}

_FRONTIER = 'EEM'  # kein Frontier-ETF mehr bei Yahoo: Schwellenländer insgesamt
_EAST = 'CEC.PA'   # Amundi MSCI Eastern Europe ex Russia

PROXY = {
    # Länder
    'XMEX': 'EWW', 'NIFT': 'INDY', 'DEUT': 'EWG', 'FRAN': 'EWQ', 'ITAL': 'EWI', 'SPAN': 'EWP', 'NIED': 'EWN',
    'SCH2': 'EWL', 'GBRO': 'EWU', 'SCH3': 'EWD', 'NORW': 'NORW', 'DAEN': 'EDEN', 'FINN': 'EFNL', 'BELG': 'EWK',
    'STER': 'EWO', 'POLE': 'EPOL', 'TUER': 'TUR', 'GRIE': 'GREK', 'KANA': 'EWC', 'AUST': 'EWA', 'SING': 'EWS',
    'HONG': 'EWH', 'INDO': 'EIDO', 'MALA': 'EWM', 'THAI': 'THD', 'PHIL': 'EPHE', 'SUED': 'EZA', 'SAAU': 'KSA',
    'VAEE': 'UAE', 'KATA': 'QAT', 'CHIL': 'ECH', 'KOLU': 'COLO', 'PERU': 'EPU', 'ISRA': 'EIS', 'IRLA': 'EIRL',
    'PORT': 'EZU', 'NEUS': 'ENZL', 'KUWA': 'KWT', 'ARGE': 'ARGT', 'GYPT': 'EEM', 'NORD': 'XDN0.DE',
    'AOJS': 'AAXJ', 'ASEA': 'ASEA', 'FMRO': _FRONTIER, 'EMU': 'EZU', 'EOUU': 'IEUR', 'ESCU': 'IEUS',
    'EMSC': 'EEMS', 'PACI': 'VPL', 'BBRI': 'BKF', 'GGOL': 'KSA', 'AFRI': 'AFK', 'OSTE': _EAST, 'WOUO': 'EFA',
    'WMCO': 'VO', 'JSCA': 'SCJ', 'ISCN': 'SMIN', 'CTHI': 'CQQQ', 'LUXE': 'EZU',
    'PAKI': _FRONTIER, 'BANG': _FRONTIER, 'KASA': _FRONTIER, 'NIGE': _FRONTIER, 'KENI': _FRONTIER,
    'MARO': _FRONTIER, 'SLRI': _FRONTIER, 'JORD': _FRONTIER, 'SERB': _FRONTIER, 'UKRA': _FRONTIER,
    'GEOR': _FRONTIER, 'MONG': _FRONTIER, 'GHAN': _FRONTIER, 'TUNE': _FRONTIER, 'OMAN': _FRONTIER,
    'BAHR': _FRONTIER, 'PANA': _FRONTIER, 'CROS': _FRONTIER, 'URUG': _FRONTIER, 'ISLA': _FRONTIER,
    'BALT': _FRONTIER, 'SLOW': _FRONTIER, 'KROA': _FRONTIER, 'BULG': _FRONTIER, 'RUMA': _FRONTIER,
    'UNGA': _EAST, 'TSCH': _EAST,
    # Small/Mid Caps einzelner Länder
    'BSCR': 'BRF', 'JMCA': 'EWJ', 'SSCU': 'EWY', 'TSCA': 'EWT', 'IMCN': 'SMIN', 'CSCH': 'ECNS', 'HSCO': 'EWH',
    'ASCU': 'EWA', 'KSCA': 'EWC', 'GSCR': 'EWUS', 'DSCE': 'EXSE.DE', 'FSCR': 'EWQ', 'ISCT': 'EWI', 'SSCP': 'EWP',
    'SSCC': 'EWL', 'SSCK': 'NORW',
    # Indizes
    'R1US': 'IWB', 'NCAS': 'ONEQ', 'C4AC': 'CAC.PA', 'FMTS': 'FTSEMIB.MI', 'I3BE': '^IBEX', 'ATX': '^ATX',
    'OS3M': '^OMX', 'HSAN': '2800.HK', 'HSTA': '3067.HK', 'K2OS': '069500.KS', 'SPA2': 'STW.AX', 'SPT6': 'XIU.TO',
    'BSSE': '^BSESN', 'JN4P': '1591.T', 'TOPI': 'EWJ', 'XMTW': 'EWT', 'SP4M': 'IJH', 'SP6S': 'IJR', 'ESSC': 'IEUS',
    'F2TS': 'MIDD.L', 'N1EW': 'QQEW', 'SE6E': 'EXSA.DE', 'DJGT': 'DGT', 'SPG1': 'IOO',
    # Branchen Europa (iShares STOXX Europe 600 Sektoren) und USA (Select Sector SPDR)
    'SE6V': 'EXH5.DE', 'SE62': 'EXH9.DE', 'SE6T': 'EXV2.DE', 'SE6C': 'EXV7.DE', 'SE6I': 'EXH4.DE',
    'SE6L': 'EXH3.DE', 'SE63': 'EXH8.DE', 'SE6M': 'EXH6.DE', 'SE6B': 'EXV8.DE', 'SE6R': 'EXV9.DE',
    'SE6K': 'EXH7.DE', 'SE64': 'EXI5.DE', 'SE6F': 'EXH2.DE', 'SE6G': 'EXV6.DE',
    'SP5I': 'XLRE', 'SP5K': 'XLC', 'SP5R': 'XLB', 'SP5B': 'XLP', 'SP5E': 'XLE', 'WIOR': 'REET',
    # Faktoren, Dividenden, Nachhaltigkeit
    'UMSA': 'MTUM', 'EMUR': 'IMTM', 'UQSA': 'QUAL', 'EQUR': 'IQLT', 'UVSA': 'VLUE', 'EVUR': 'EFV', 'EVM': 'EVLU',
    'UMVS': 'USMV', 'EMVU': 'EFAV', 'EMVM': 'EEMV', 'WMOR': 'ACWI', 'WSOR': 'ACWI', 'EHDU': 'FDD', 'UHDS': 'HDV',
    'EHDM': 'DEM', 'APDS': 'DVYA', 'EDAU': 'EFAD', 'EDAM': 'EDIV', 'GDAL': 'SDIV', 'WLCO': 'CRBN', 'WPAO': 'CRBN',
    'WCAO': 'CRBN', 'WIO2': 'URTH', 'FIFR': 'SHE', 'WEWO': 'URTH', 'USCV': 'IJS', 'WSCV': 'IJS', 'AECW': 'ACWI',
    'EEM': 'ESGE', 'SP52': 'SPY', 'FAMI': 'URTH',
    # Aktive Fonds: der Markt, in dem sie anlegen
    'JEPG': 'JEPI', 'FUSQ': 'SPY', 'FGRE': 'URTH', 'RBGE': 'URTH', 'DFWC': 'URTH', 'JGRE': 'URTH', 'JURE': 'SPY',
    'JERE': 'IEUR', 'JER2': 'EZU', 'JJRE': 'EWJ', 'JEMR': 'EEM', 'JAPO': 'EPP', 'JGR2': 'EWU', 'JCAR': 'CNYA',
    'JAOJ': 'AAXJ', 'FURE': 'SPY', 'FERE': 'IEUR', 'FGR2': 'URTH', 'FEMR': 'EEM', 'FJRE': 'EWJ', 'FPOJ': 'EPP',
    'FCRE': 'MCHI', 'FGNR': 'URTH', 'FUNR': 'SPY', 'FENR': 'IEUR', 'JAUG': 'IWF', 'JAUV': 'IWD', 'JCCS': 'ICLN',
    'JCTG': 'URTH', 'JGEI': 'URTH', 'JAGP': 'AAXJ', 'JGHP': 'IXJ', 'JGTP': 'IXN', 'JUSC': 'IJR', 'AASC': 'IJS',
    'AEEV': 'IEUR', 'AESC': 'IEUS', 'AGVV': 'URTH', 'APEV': 'VPL', 'DGTV': 'IJS', 'DEMC': 'EEM', 'DECE': 'IEUR',
    'DUCE': 'SPY', 'DGSC': 'VSS', 'DJCE': 'EWJ', 'TRP2': 'SPY', 'TRP3': 'SPY', 'TRP4': 'URTH', 'R3UE': 'SPY',
    'R3EE': 'IEUR', 'R3E2': 'EEM', 'R3GS': 'VSS', 'RCGE': 'CRBN', 'JHGG': 'URTH', 'JHUL': 'IWF', 'JHGE': 'URTH',
    'JHEF': 'IEUR', 'JHTG': 'URTH', 'GXSP': 'XYLD', 'GXR2': 'RYLD', 'GXES': 'FEZ', 'GXF1': 'EWU', 'GXS2': 'XYLG',
    'BAUE': 'SPY', 'BAWE': 'URTH', 'BAEE': 'IEUR', 'BAE2': 'EEM', 'BSMF': 'ACWI', 'GSAE': 'SPY', 'GSA2': 'URTH',
    'GSA3': 'IEUR', 'FGSE': 'URTH', 'AUAE': 'SPY', 'IGAE': 'URTH', 'IN1A': 'QYLD', 'IEAE': 'EEM', 'AIN1': 'QYLD',
    'AIGC': 'CRBN', 'AIUE': 'SPY', 'CGGV': 'URTH', 'CGGQ': 'QUAL', 'CGEM': 'EEM', 'CGGI': 'URTH', 'CGES': 'IEUS',
    'CGUM': 'IJH', 'SGSE': 'URTH', 'SAOC': 'AAXJ', 'SGET': 'ICLN',
    # Themen
    'XAIW': 'SRVR', 'FOOD': 'PBJ', 'GENO': 'ARKG', 'FINT': 'FINX', 'EC': 'EBIZ', 'SMOC': 'SOCL', 'MET2': 'METV',
    'ELEK': 'DRIV', 'AFUT': 'DRIV', 'SGSM': 'GRID', 'SOLA': 'TAN', 'WIND': 'FAN', 'KUPF': 'COPX', 'SILB': 'SIL',
    'LBRI': 'LIT', 'HAUS': 'PAWZ', 'AGLT': 'IHE', 'MILL': 'XLY', 'CANN': 'MJ', 'HFOL': 'WOOD', 'IWNF': 'IGF',
    'FLUG': 'JETS', 'RTEI': 'PEJ', 'SFPO': 'XLY', 'MEDI': 'IHI', 'PWHA': 'IXJ', 'GDES': 'XBI', '5VG': 'NXTG',
    'IDNT': 'SNSR', 'RDIE': 'SRVR', 'KMRY': 'WGMI', 'SWAU': 'PHO', 'LIEB': 'MOO', 'AGRA': 'MOO', 'KREI': 'EVX',
    'HEWA': 'XSD', 'SCOF': 'SKYY', 'RKEO': 'BOTZ', 'RVEA': 'ITA', 'BEIO': 'IBB', 'DGIG': 'IHI', 'BSAT': 'LIT',
    'WEAS': 'HDRO.L', 'GUAM': 'HERO', 'LPUX': 'GLUX.PA', 'KIRU': 'BOTZ', 'GKEN': 'AIQ', 'KSIO': 'IGV',
    'KCIH': 'SMH', 'MLAC': 'AIQ', 'BDAI': 'IGV', 'CSLO': 'CIBR', 'DIAT': 'HACK', 'DZIG': 'IPAY', 'NEOB': 'ARKF',
    'KBFR': 'BLOK', 'WEB3': 'BLOK', 'ODNL': 'SOCL', 'SMTR': 'XLC', 'MAUS': 'XLC', 'FSIL': 'XLC', 'ESSP': 'ESPO',
    'MGOB': 'HERO', 'VRIR': 'METV', 'ARUG': 'METV', 'WEAR': 'XLK', 'SHMA': 'SNSR', 'HAU2': 'BOTZ', 'I40N': 'ROBO',
    '3DDR': 'PRNT', 'ALUT': 'ROBO', 'LRAG': 'ROBO', 'DROH': 'ROBO', 'LIEF': 'XLY', 'SEHA': 'ARKK', 'POLA': 'ARKK',
    'AMBO': 'IGV', 'SFUO': 'IGV', 'CEYB': 'CIBR', 'HAAL': 'SOXX', 'SPEI': 'SMH', 'CDHI': 'SOXX', 'GNLA': 'NXTG',
    'SIAT': 'UFO', 'RTAK': 'UFO', 'LFUF': 'ITA', 'FLU2': 'ITA', 'WMAS': 'HDRO.L', 'LADE': 'DRIV', 'BAT2': 'LIT',
    'FEST': 'LIT', 'EBMI': 'DRIV', 'BSAH': 'IYT', 'SHCH': 'IYT', 'LTOG': 'IYT', 'AUTO': 'CARZ', 'PARE': 'CARZ',
    'RMEI': 'CARZ', 'UMRA': 'URA', 'KERN': 'NLR', 'KKLE': 'NLR', 'GEOT': 'ICLN', 'WASS': 'ICLN', 'BIOE': 'ICLN',
    'GSRU': 'SLX', 'GWRU': 'HDRO.L', 'CAOB': 'ICLN', 'ENER': 'QCLN', 'WAER': 'ICLN', 'GEBA': 'ITB', 'SCMA': 'IGF',
    'SETR': 'GRID', 'ENNE': 'GRID', 'OSEL': 'OIH', 'PMIP': 'AMLP', 'LFNG': 'XLE', 'BWER': 'PICK', 'GEOL': 'GDX',
    'PLAT': 'PPLT', 'SMEL': 'REMX', 'GSRA': 'PICK', 'SETA': 'SLX', 'CZHE': 'XLB', 'KAUN': 'XLB', 'VPER': 'WOOD',
    'WIAS': 'PHO', 'AEBF': 'EVX', 'BAOD': 'AFK', 'LDAN': 'MOO', 'VFER': 'MOO', 'FLEI': 'MOO', 'BLIO': 'XLP',
    'GSET': 'PBJ', 'BBIE': 'PBJ', 'WGEI': 'PBJ', 'KKAA': 'PBJ', 'FFRA': 'XLY', 'SUPE': 'XLP', 'DISC': 'XLP',
    'LUX2': 'GLUX.PA', 'SPOR': 'XLY', 'SSNE': 'XLY', 'KSOS': 'XLP', 'SUCH': 'GLUX.PA', 'HKOT': 'PEJ',
    'FREI': 'PEJ', 'CGAS': 'PEJ', 'SPO2': 'BETZ', 'FUSS': 'XLC', 'SPIE': 'XLY', 'BEIL': 'XLY', 'OLNL': 'XLY',
    'GIES': 'IHI', 'MED2': 'IHI', 'DIAG': 'IHI', 'KREB': 'XBI', 'GENT': 'ARKG', 'IMPF': 'XBI', 'AABN': 'IHE',
    'DIAB': 'XLV', 'AFLZ': 'XBI', 'SKEL': 'XBI', 'ZAHN': 'IHI', 'AUGE': 'IHI', 'HOER': 'IHI', 'TIER': 'XLV',
    'PSFL': 'XLV', 'LANG': 'XLV', 'MGEN': 'XLV', 'FWIT': 'XLY', 'SECH': 'XLY', 'VWER': 'KIE', 'BWAN': 'IXG',
    'BFOE': 'IXG', 'VERM': 'IXG', 'ZAHL': 'IPAY', 'IWMM': 'REZ', 'BUER': 'IYR', 'LOGI': 'IYR', 'PFLE': 'IYR',
    'MOBI': 'SRVR', 'BAUB': 'PKB', 'BAUM': 'XLI', 'WHER': 'XLY', 'MEOE': 'XLY', 'RUUE': 'ITA', 'RWUE': 'ITA',
    'CSYB': 'CIBR', 'GSRE': 'ITA', 'GREO': 'ITA', 'NMEA': 'EWW', 'IKND': 'INDA', 'CKHI': 'CHIQ', 'CIHI': 'KWEB',
    'CEAH': 'CHIQ', 'JRAP': 'EWJ', 'KBOR': 'EWY', 'THA2': 'EWT', 'AWFR': 'AFK', 'GIOL': 'KSA', 'LRAT': 'ILF',
    'SICH': 'EMQQ', 'SKCH': 'EEM', 'MDIT': 'EXSE.DE', 'HCID': 'EXSE.DE', 'MBON': 'MOAT', 'MWEG': 'ARKK',
    'ZUKU': 'ARKK', 'DIIS': 'ARKK', 'SLUP': 'GLUX.PA', 'FKRA': 'XLY', 'GZEN': 'XLY', 'SHIN': 'XLY', 'URBA': 'IGF',
    'KLIM': 'ICLN', 'OBEZ': 'PHO', 'BIOD': 'ICLN', 'TIE2': 'XLP', 'NFAC': 'XLP', 'HOLZ': 'WOOD', 'SLAU': 'ICLN',
    'LAER': 'XLI', 'HOCH': 'PHO', 'WIA2': 'HDRO.L', 'KEUP': 'COPX', 'NUET': 'GRID', 'RSEC': 'SRVR', 'KEIN': 'XLU',
    'QSUA': 'QTUM', 'BIOC': 'ARKG', 'NEUR': 'XBI', 'EXOS': 'BOTZ', 'HRUM': 'BOTZ', 'ASUT': 'IYT', 'WTEL': 'UFO',
    'ABST': 'UFO',
    # Nicht mehr gehandelt (Übernahme/Delisting) oder Nachfolger
    'VAR1': 'EXSE.DE', 'NWO': 'EXSE.DE', 'ENR1': 'ICLN', 'MATIC': 'POL28321-USD', 'SAFE': 'ETH-USD',
    'XPEQ': 'PSP', 'AGGH': 'AGGG.L', 'EA': 'ESPO', 'WBD': 'XLC', 'INPST': 'IYT',
    # Rohstoffe
    'EWG2': 'GLD', 'GZLD': 'GLD', 'GBSG': 'GLD', 'AMGD': 'GLD', 'GCHF': 'GLD', 'XSLV': 'SLV', 'XPTX': 'PPLT',
    'PMET': 'GLTR', 'IMET': 'DBB', 'LEAD': 'DBB', 'GASO': 'UGA', 'CO2E': 'KRBN', 'GRAI': 'DBA', 'SOFT': 'DBA',
    'ROGI': 'DBC',
    # Geldmarkt
    'AEON': 'XEON.DE', 'DEON': 'XEON.DE', 'IEON': 'XEON.DE', 'XCHF': 'CSBGC0.SW', 'XGBP': 'ERNS.L',
    # Hebel und Short (täglich neu gewichtet)
    'NKY2': ('^N225', 2), 'BTCS': ('BTC-USD', -1), 'ETH2': ('ETH-USD', 2), 'SOL2': ('SOL-USD', 2),
    '3RUS': ('IWM', 3), '2SEM': ('SOXX', 2), '2MWD': ('URTH', 2), '2NKY': ('^N225', 2), 'SQQ1': ('QQQ', -1),
    'SX52': ('FEZ', -2), 'SGLD1': ('GLD', -1), '3SOL': ('USO', -3), 'ETHS': ('ETH-USD', -1), '2SPS': ('SPY', -2),
    'RUSS': ('IWM', -1), 'NKYS': ('^N225', -1), 'MWDS': ('URTH', -1),
    # Echte Hebel-Produkte, deren Kursreihe bei Yahoo fehlerhaft ist (Splits nicht bereinigt)
    'TSL3': ('TSLA', 3), '3PLT': ('PLTR', 3), '3MST': ('MSTR', 3), '3AMD': ('AMD', 3), '3FB': ('META', 3),
    '3CON': ('COIN', 3), '3SNV': ('NVDA', -3), '3STS': ('TSLA', -3), '3DEL': ('^GDAXI', 3), '3UKL': ('^FTSE', 3),
    'SQQQ': ('QQQ', -3),
}
