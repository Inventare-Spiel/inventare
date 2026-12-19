p='lib/models.dart'; s=open(p).read()
a="""  final double ter; // laufende Kosten p.a. in Prozent (0 bei Aktien/Krypto)

  const Asset({required this.symbol, required this.name, required this.assetClass, required this.providerSymbol, this.isin, this.ter = 0});"""
if a in s:
    s=s.replace(a,"""  final double ter; // laufende Kosten p.a. in Prozent (0 bei Aktien/Krypto)

  /// Beliebtheit in der eigenen Anlageklasse (1 = am beliebtesten, 0 = ohne Rang).
  final int popular;

  /// Weitere Suchbegriffe, z. B. "Google" für Alphabet oder die WKN.
  final String tags;

  /// Land oder Region, für die Anzeige.
  final String region;

  const Asset({
    required this.symbol,
    required this.name,
    required this.assetClass,
    required this.providerSymbol,
    this.isin,
    this.ter = 0,
    this.popular = 0,
    this.tags = '',
    this.region = '',
  });""")
    open(p,'w').write(s)
etfs=[
('IWDA','MSCI World','IWDA:XAMS','IE00B4L5Y983',0.20,1,'iShares Core Welt Developed A0RPWH','Welt'),
('FTSE','FTSE All-World','VWRL:XAMS','IE00B3RBWM25',0.19,2,'Vanguard VWRL A1JX52 Welt','Welt'),
('SXR8','S&P 500','CSPX:XLON','IE00B5BMR087',0.07,3,'iShares Core USA A0YEDG SP500','USA'),
('ACWI','MSCI ACWI (All Country World)','SSAC:XLON','IE00B6R52259',0.20,4,'iShares A1JMDF Welt','Welt'),
('EQQQ','Nasdaq 100','EQQQ:XLON','IE0032077012',0.30,5,'Invesco Tech QQQ A0F5UF','USA'),
('EIMI','Emerging Markets IMI','EIMI:XLON','IE00BKM4GZ66',0.18,6,'iShares Schwellenländer A111X9 EM','Schwellenländer'),
('EXS1','DAX','EXS1:XETR','DE0005933931',0.16,7,'iShares Deutschland 593393','Deutschland'),
('MEUD','Stoxx Europe 600','MEUD:XPAR','LU0908500753',0.07,8,'Amundi Europa','Europa'),
('VHYL','FTSE All-World High Dividend','VHYL:XAMS','IE00B8GKDB10',0.29,9,'Vanguard Dividende Ausschüttend A1T8FV','Welt'),
('ZPRV','USA Small Cap Value','ZPRV:XETR','IE00BSPLC413',0.30,10,'SPDR Nebenwerte A12ATD','USA'),
('WCLN','Clean Energy','INRG:XLON','IE00B1XNHC34',0.65,11,'iShares Global Erneuerbare Energie A0MW0M','Welt'),
('XDWT','MSCI World Information Technology','XDWT:XETR','IE00BM67HT60',0.25,12,'Xtrackers IT Tech','Welt'),
('ISPA','Global Select Dividend 100','ISPA:XETR','DE000A0F5UH1',0.46,13,'iShares Dividende','Welt'),
('XDEM','MSCI World Momentum','XDEM:XETR','IE00BL25JP72',0.25,14,'Xtrackers Faktor','Welt'),
('SPYD','S&P US Dividend Aristocrats','SPYD:XETR','IE00B6YX5D40',0.35,15,'SPDR Dividende','USA'),
('IUSN','MSCI World Small Cap','IUSN:XETR','IE00BF4RFH31',0.35,16,'iShares Nebenwerte','Welt'),
('XMME','MSCI Emerging Markets','XMME:XETR','IE00BTJRMP35',0.18,17,'Xtrackers Schwellenländer EM','Schwellenländer'),
('CEMR','MSCI Europe','CEU:XPAR','LU1681042609',0.12,18,'Amundi Europa','Europa'),
('IJPA','MSCI Japan','IJPA:XAMS','IE00B4L5YX21',0.15,19,'iShares Japan','Japan'),
('HEAL','Healthcare Innovation','HEAL:XLON','IE00BYZK4776',0.40,20,'iShares Gesundheit','Welt'),
('ROBO','Automation & Robotics','RBOT:XLON','IE00BYZK4552',0.40,21,'iShares Roboter KI','Welt'),
('XDWD','MSCI World (Xtrackers)','XDWD:XETR','IE00BJ0KDQ92',0.19,22,'Xtrackers Welt','Welt'),
('EXSA','Stoxx Europe 600 (iShares)','EXSA:XETR','DE0002635307',0.20,23,'iShares Europa','Europa'),
('SPPW','MSCI World (SPDR)','SPPW:XETR','IE00BFY0GT14',0.12,24,'SPDR Welt','Welt'),
('SEMI','Semiconductor','SEMI:XLON','IE000I8KRLL9',0.35,25,'iShares Halbleiter Chips','Welt'),
('INDA','MSCI India','NDIA:XLON','IE00BZCQB185',0.65,26,'iShares Indien','Indien'),
('CHIN','MSCI China','ICHN:XLON','IE00BJ5JPG56',0.28,27,'iShares China','China'),
('IPRP','European Property Yield','IPRP:XLON','IE00B0M63284',0.40,28,'iShares Immobilien REIT','Europa'),
]
etf_other=[
("AGGH","Global Aggregate Bond","bond","AGGH:XLON","IE00BDBRDM35",0.10,"Anleihen"),
("XGLE","Euro-Staatsanleihen","bond","XGLE:XETR","LU0290355717",0.15,"Anleihen"),
("SGLD","Gold","commodity","SGLD:XLON","JE00B588CD74",0.12,"Rohstoff Edelmetall"),
("XEON","Geldmarkt Euro (€STR)","moneyMarket","XEON:XETR","LU0290358497",0.10,"Tagesgeld"),
("IPRV","Listed Private Equity","privateEquity","IPRV:XLON","IE00B1TXHL60",0.75,""),
("XPEQ","Private Equity (LPX)","privateEquity","XLPE:XETR","IE00B1TXHL60",0.70,""),
("LQQ","Nasdaq 100 2x gehebelt","leveraged","LQQ:XPAR","FR0010342592",0.60,"Hebel"),
("CL2","MSCI USA 2x gehebelt","leveraged","CL2:XPAR","FR0010755611",0.50,"Hebel"),
("DXSN","S&P 500 Short","short","XSPS:XLON","IE00BKRWN659",0.50,"Leerverkauf"),
]
stocks=[
('NVDA','Nvidia','NVDA','Grafikkarten KI Chips','USA'),('AAPL','Apple','AAPL','iPhone','USA'),('MSFT','Microsoft','MSFT','Windows','USA'),
('TSLA','Tesla','TSLA','Elon Musk E-Auto','USA'),('AMZN','Amazon','AMZN','Online-Handel AWS','USA'),('GOOGL','Alphabet (Google)','GOOGL','Google YouTube','USA'),
('META','Meta Platforms','META','Facebook Instagram WhatsApp','USA'),('SAP','SAP','SAP:XETR','Software Walldorf','Deutschland'),
('RHM','Rheinmetall','RHM:XETR','Rüstung','Deutschland'),('ASML','ASML','ASML:XAMS','Chips Lithografie','Niederlande'),
('ALV','Allianz','ALV:XETR','Versicherung','Deutschland'),('SIE','Siemens','SIE:XETR','','Deutschland'),
('NOVO','Novo Nordisk','NOVO-B:XCSE','Ozempic Abnehmspritze','Dänemark'),('AVGO','Broadcom','AVGO','Chips','USA'),
('PLTR','Palantir','PLTR','Daten KI','USA'),('NFLX','Netflix','NFLX','Streaming','USA'),('MC','LVMH','MC:XPAR','Louis Vuitton Luxus','Frankreich'),
('BRK','Berkshire Hathaway','BRK.B','Warren Buffett','USA'),('DTE','Deutsche Telekom','DTE:XETR','T-Mobile','Deutschland'),
('MBG','Mercedes-Benz','MBG:XETR','Daimler Auto','Deutschland'),('AMD','AMD','AMD','Advanced Micro Devices Chips','USA'),
('KO','Coca-Cola','KO','Getränke Dividende','USA'),('BAS','BASF','BAS:XETR','Chemie','Deutschland'),('VOW3','Volkswagen','VOW3:XETR','VW Auto','Deutschland'),
('BMW','BMW','BMW:XETR','Auto','Deutschland'),('MUV2','Munich Re','MUV2:XETR','Münchener Rück Versicherung','Deutschland'),
('DBK','Deutsche Bank','DBK:XETR','Bank','Deutschland'),('ADS','Adidas','ADS:XETR','Sport Schuhe','Deutschland'),('V','Visa','V','Kreditkarte Zahlung','USA'),
('JPM','JPMorgan Chase','JPM','Bank','USA'),('LLY','Eli Lilly','LLY','Pharma Abnehmspritze','USA'),('MCD',"McDonald's",'MCD','Fast Food','USA'),
('DIS','Walt Disney','DIS','Disney+','USA'),('NKE','Nike','NKE','Sport Schuhe','USA'),('O','Realty Income','O','Immobilien Monatsdividende REIT','USA'),
('PEP','PepsiCo','PEP','Getränke Snacks','USA'),('PG','Procter & Gamble','PG','Konsum','USA'),('JNJ','Johnson & Johnson','JNJ','Pharma','USA'),
('WMT','Walmart','WMT','Supermarkt','USA'),('MA','Mastercard','MA','Kreditkarte Zahlung','USA'),('TSM','TSMC','TSM','Taiwan Semiconductor Chips','Taiwan'),
('IFX','Infineon','IFX:XETR','Chips Halbleiter','Deutschland'),('DHL','DHL Group','DHL:XETR','Deutsche Post Logistik','Deutschland'),
('BAYN','Bayer','BAYN:XETR','Pharma Agrar','Deutschland'),('EOAN','E.ON','EOAN:XETR','Energie Strom','Deutschland'),('RWE','RWE','RWE:XETR','Energie Strom','Deutschland'),
('HNR1','Hannover Rück','HNR1:XETR','Versicherung','Deutschland'),('DB1','Deutsche Börse','DB1:XETR','Börse','Deutschland'),('AIR','Airbus','AIR:XPAR','Flugzeuge','Frankreich'),
('NESN','Nestlé','NESN:XSWX','Lebensmittel','Schweiz'),('ROG','Roche','ROG:XSWX','Pharma','Schweiz'),('NOVN','Novartis','NOVN:XSWX','Pharma','Schweiz'),
('SHEL','Shell','SHEL:XLON','Öl Energie','Großbritannien'),('OR',"L'Oréal",'OR:XPAR','Kosmetik','Frankreich'),('TTE','TotalEnergies','TTE:XPAR','Öl Energie','Frankreich'),
('CRM','Salesforce','CRM','Software Cloud','USA'),('ORCL','Oracle','ORCL','Software Datenbank','USA'),('INTC','Intel','INTC','Chips Prozessoren','USA'),
('UBER','Uber','UBER','Fahrdienst','USA'),('SPOT','Spotify','SPOT','Musik Streaming','Schweden'),('SHOP','Shopify','SHOP','Online-Shop','Kanada'),
('COIN','Coinbase','COIN','Krypto-Börse','USA'),('BABA','Alibaba','BABA','China Online-Handel','China'),('TCEHY','Tencent','TCEHY','China WeChat Spiele','China'),
('SONY','Sony','SONY','PlayStation','Japan'),('TM','Toyota','TM','Auto','Japan'),('PFE','Pfizer','PFE','Pharma','USA'),('XOM','ExxonMobil','XOM','Öl Energie','USA'),
('BA','Boeing','BA','Flugzeuge','USA'),('ZAL','Zalando','ZAL:XETR','Mode Online-Handel','Deutschland'),('PUM','Puma','PUM:XETR','Sport Schuhe','Deutschland'),
('HEN3','Henkel','HEN3:XETR','Persil Konsum','Deutschland'),('CBK','Commerzbank','CBK:XETR','Bank','Deutschland'),('LHA','Lufthansa','LHA:XETR','Fluggesellschaft','Deutschland'),
('ENR','Siemens Energy','ENR:XETR','Energie Windkraft','Deutschland'),('MTX','MTU Aero Engines','MTX:XETR','Triebwerke','Deutschland'),('HFG','HelloFresh','HFG:XETR','Kochboxen','Deutschland'),
]
cryptos=[('BTC','Bitcoin','bitcoin',''),('ETH','Ethereum','ethereum','Ether'),('SOL','Solana','solana',''),('XRP','XRP','ripple','Ripple'),
('BNB','BNB','binancecoin','Binance'),('ADA','Cardano','cardano',''),('DOGE','Dogecoin','dogecoin','Doge Meme'),('DOT','Polkadot','polkadot',''),
('AVAX','Avalanche','avalanche-2',''),('LINK','Chainlink','chainlink',''),('LTC','Litecoin','litecoin',''),('MATIC','Polygon','matic-network','POL'),
('TRX','Tron','tron',''),('SHIB','Shiba Inu','shiba-inu','Meme'),('XLM','Stellar','stellar','')]

import csv, sys
sys.path.insert(0,'tools/catalog')
import cat_ext as X
q=lambda x: x.replace("'", "\\'")
used=set(); prov=set(); isins=set()
def uniq(sym, suffix):
    s=sym
    if s in used: s=sym+'.'+suffix
    k=2
    while s in used: s=f'{sym}.{suffix}{k}'; k+=1
    used.add(s); return s
for e in etfs: used.add(e[0]); prov.add(e[2]); isins.add(e[3])
for e in etf_other: used.add(e[0]); prov.add(e[3]); isins.add(e[4])
for e in stocks: used.add(e[0]); prov.add(e[2])
for e in cryptos: used.add(e[0]); prov.add('cg:'+e[2])
EX={'XETR':'DE','XPAR':'PA','XAMS':'AS','XMIL':'MI','XMAD':'MC','XLIS':'LS','XBRU':'BR','XDUB':'IR','XWBO':'VI','XHEL':'HE','XSTO':'ST','XCSE':'CO','XOSL':'OL','XSWX':'SW','XLON':'L'}
SECT={'Information Technology':'Tech IT','Health Care':'Gesundheit','Financials':'Finanzen','Consumer Discretionary':'Konsum','Communication Services':'Kommunikation Medien',
'Industrials':'Industrie','Consumer Staples':'Basiskonsum','Energy':'Energie','Utilities':'Versorger Strom','Real Estate':'Immobilien REIT','Materials':'Rohstoffe Chemie'}
extra_stocks=[]
def add_stock(t,name,ps,tags,region):
    if ps in prov: return
    suf=EX.get(ps.split(':')[1],'X') if ':' in ps else 'US'
    sym=uniq(t,suf); prov.add(ps); extra_stocks.append((sym,name,ps,tags,region))
for r in csv.DictReader(open('tools/catalog/sp500.csv')):
    t=r['Symbol']
    if t in ('GOOG','FOX','NWS'): continue
    ps=t.replace('.','-') if '.' not in t else t
    if t=='BRK.B': continue
    name=r['Security'].replace(' Inc.','').replace(', Inc.','')
    add_stock(t.replace('.','-'),name,ps,SECT.get(r['GICS Sector'],'')+' '+r['GICS Sub-Industry']+' S&P 500','USA')
for lst in (X.de_stocks,X.eu_stocks,X.world_stocks):
    for e in lst: add_stock(*e)
extra_etfs=[]; extra_other=[]
for e in X.etfs_more:
    if e[3] in isins or e[2] in prov: continue
    isins.add(e[3]); prov.add(e[2]); extra_etfs.append((uniq(e[0],'E'),)+e[1:])
for e in X.etfs_bond_more:
    if e[3] in isins or e[2] in prov: continue
    isins.add(e[3]); prov.add(e[2]); extra_other.append((uniq(e[0],'E'),)+e[1:])
extra_crypto=[]
for e in X.crypto_more:
    if 'cg:'+e[2] in prov: continue
    prov.add('cg:'+e[2]); extra_crypto.append((uniq(e[0],'X'),)+e[1:])
# ETF-Reihenfolge: VWCE und VUAA unter die Top 5
etf_rows=[(e[0],e[1],e[2],e[3],e[4],e[6],e[7]) for e in sorted(etfs,key=lambda e:e[5])]
ins={r[0]:r for r in extra_etfs}
order=[]
for r in etf_rows:
    order.append(r)
    if r[0]=='FTSE' and 'VWCE' in ins: order.append(ins.pop('VWCE'))
    if r[0]=='SXR8' and 'VUAA' in ins: order.append(ins.pop('VUAA'))
order+= [r for r in extra_etfs if r[0] in ins]
out=["import '../models.dart';","","/// Auswahl an Werten (Aktien weltweit inkl. S&P 500, DAX, MDAX, Europa; ETFs; Krypto).","/// popular: Rang in der Anlageklasse (1 = am beliebtesten), 0 = ohne Rang (A–Z).","const benchmarkSymbol = 'IWDA';","","const catalog = <Asset>["]
out.append("  // ETFs (nach Beliebtheit)")
for i,e in enumerate(order):
    isin=f"isin: '{e[3]}', " if e[3] else ''
    out.append(f"  Asset(symbol: '{e[0]}', name: '{q(e[1])}', assetClass: AssetClass.etf, providerSymbol: '{e[2]}', {isin}ter: {e[4]:.2f}, popular: {i+1}, tags: '{q(e[5])}', region: '{q(e[6])}'),")
out.append("  // Anleihen, Rohstoffe, Geldmarkt, Spezial")
for e in etf_other:
    out.append(f"  Asset(symbol: '{e[0]}', name: '{q(e[1])}', assetClass: AssetClass.{e[2]}, providerSymbol: '{e[3]}', isin: '{e[4]}', ter: {e[5]:.2f}, tags: '{e[6]}'),")
for e in extra_other:
    out.append(f"  Asset(symbol: '{e[0]}', name: '{q(e[1])}', assetClass: AssetClass.{e[6]}, providerSymbol: '{e[2]}', isin: '{e[3]}', ter: {e[4]:.2f}, tags: '{q(e[5])}'),")
out.append("  // Aktien (die bekanntesten nach Beliebtheit, dann A–Z)")
for i,e in enumerate(stocks):
    out.append(f"  Asset(symbol: '{e[0]}', name: '{q(e[1])}', assetClass: AssetClass.stock, providerSymbol: '{e[2]}', popular: {i+1}, tags: '{q(e[3])}', region: '{e[4]}'),")
for e in extra_stocks:
    out.append(f"  Asset(symbol: '{e[0]}', name: '{q(e[1])}', assetClass: AssetClass.stock, providerSymbol: '{e[2]}', tags: '{q(e[3])}', region: '{q(e[4])}'),")
out.append("  // Krypto (nach Marktkapitalisierung)")
n=0
for e in cryptos:
    n+=1; out.append(f"  Asset(symbol: '{e[0]}', name: '{e[1]}', assetClass: AssetClass.crypto, providerSymbol: '{e[2]}', popular: {n}, tags: '{e[3]}'),")
for e in extra_crypto:
    n+=1; out.append(f"  Asset(symbol: '{e[0]}', name: '{q(e[1])}', assetClass: AssetClass.crypto, providerSymbol: '{e[2]}', popular: {n}, tags: '{q(e[3])}'),")
out.append("];")
out.append(open('tools/catalog/cat_tail.dart.txt').read())
open('lib/data/catalog.dart','w').write("\n".join(out)+"\n")
print('etf',len(order),'other',len(etf_other)+len(extra_other),'stocks',len(stocks)+len(extra_stocks),'crypto',n)
