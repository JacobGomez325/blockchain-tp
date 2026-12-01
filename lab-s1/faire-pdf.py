"""Transforme analyse-s1.md en page HTML prête à imprimer en PDF (une page A4).

Usage : python faire-pdf.py analyse-s1.md /tmp/analyse-s1.html
Puis Chrome imprime le HTML en PDF (voir « make s1-pdf »).
"""
import sys

import markdown

source, sortie = sys.argv[1], sys.argv[2]
corps = markdown.markdown(open(source, encoding="utf-8").read(), extensions=["tables"])
style = """@page{size:A4;margin:12mm 13mm}
body{font-family:-apple-system,Helvetica,Arial,sans-serif;font-size:8.6pt;line-height:1.32;color:#111}
h1{font-size:13pt;margin:0 0 4px}h2{font-size:10pt;margin:8px 0 3px;border-bottom:1px solid #999}
p{margin:3px 0}table{border-collapse:collapse;margin:3px 0;font-size:8pt}
th,td{border:1px solid #aaa;padding:1px 5px;text-align:center}th{background:#eee}
td:first-child,th:first-child{text-align:left}code{font-size:8pt}"""
with open(sortie, "w", encoding="utf-8") as f:
    f.write(f'<!DOCTYPE html><html lang="fr"><meta charset="utf-8"><style>{style}</style><body>{corps}</body></html>')
print(f"HTML écrit : {sortie}")
