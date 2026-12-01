"""Lab S3, partie 2 — vérifier un journal transparent, hors ligne (SQUELETTE À COMPLÉTER).

Algorithmes de la RFC 9162 (§2.1.3.2 et §2.1.4.2), avec la seule bibliothèque hashlib.
Toutes les empreintes sont manipulées en hexadécimal à l'extérieur, en octets à l'intérieur.
"""
import hashlib


def _noeud(g: bytes, d: bytes) -> bytes:
    return hashlib.sha256(b"\x01" + g + d).digest()


def empreinte_feuille(entree: bytes) -> str:
    return hashlib.sha256(b"\x00" + entree).hexdigest()


def verifier_inclusion(index: int, taille: int, empreinte_feuille_hex: str, chemin: list, racine_hex: str) -> bool:
    """Vrai si la feuille d'indice `index` appartient au journal de taille `taille` et de racine donnée."""
    if index >= taille or index < 0:
        return False
    fn, sn = index, taille - 1
    r = bytes.fromhex(empreinte_feuille_hex)
    for p_hex in chemin:
        p = bytes.fromhex(p_hex)
        if sn == 0:
            return False
        if fn % 2 == 1 or fn == sn:
            r = _noeud(p, r)
            if fn % 2 == 0:
                while fn % 2 == 0 and fn != 0:
                    fn //= 2
                    sn //= 2
        else:
            r = _noeud(r, p)
        fn //= 2
        sn //= 2
    return sn == 0 and r == bytes.fromhex(racine_hex)


def verifier_coherence(taille1: int, taille2: int, racine1_hex: str, racine2_hex: str, preuve: list) -> bool:
    """Vrai si le journal de taille2 et de racine2 prolonge celui de taille1 et de racine1 (ajout seul)."""
    if taille1 == taille2:
        return len(preuve) == 0 and racine1_hex == racine2_hex
    if taille1 > taille2 or taille1 < 0:
        return False
    if taille1 == 0:
        return len(preuve) == 0
    if not preuve:
        return False
    chemin = [bytes.fromhex(h) for h in preuve]
    if taille1 & (taille1 - 1) == 0:          # puissance de 2 : l'ancienne tête est un sous-ensemble complet
        chemin = [bytes.fromhex(racine1_hex)] + chemin
    fn, sn = taille1 - 1, taille2 - 1
    while fn % 2 == 1:
        fn //= 2
        sn //= 2
    fr = sr = chemin[0]
    for c in chemin[1:]:
        if sn == 0:
            return False
        if fn % 2 == 1 or fn == sn:
            fr = _noeud(c, fr)
            sr = _noeud(c, sr)
            if fn % 2 == 0:
                while fn % 2 == 0 and fn != 0:
                    fn //= 2
                    sn //= 2
        else:
            sr = _noeud(sr, c)
        fn //= 2
        sn //= 2
    return fr == bytes.fromhex(racine1_hex) and sr == bytes.fromhex(racine2_hex) and sn == 0


def temoin(tetes: dict, nouvelle: tuple, preuves: dict) -> dict:
    """Défi. `tetes` : {client: (taille, racine)} reçues ; `nouvelle` : (taille, racine) publiée plus tard ;
    `preuves` : {client: preuve de cohérence de sa tête vers la nouvelle}. Renvoie un diagnostic."""
    diag = {"duplicite": False, "preuve_duplicite": None, "coherence": {}}
    # 1. Duplicité : deux têtes de même taille et de racines différentes
    clients = sorted(tetes)
    for i, a in enumerate(clients):
        for b in clients[i + 1:]:
            (ta, ra), (tb, rb) = tetes[a], tetes[b]
            if ta == tb and ra.lower() != rb.lower():
                diag["duplicite"] = True
                diag["preuve_duplicite"] = {"clients": (a, b), "taille": ta, "racines": (ra, rb)}
                break
        if diag["duplicite"]:
            break
    # 2. Cohérence de chaque tête vers la nouvelle
    t2, r2 = nouvelle
    for client, (t1, r1) in tetes.items():
        diag["coherence"][client] = verifier_coherence(t1, t2, r1, r2, preuves.get(client, []))
    return diag
