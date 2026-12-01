package etatcivil

// Aides des tests d'audit — version pour l'interface D'ORIGINE (2.0), pour capturer les sorties rouges.

func enregistrerSur(sc *SmartContract, s *fauxStub, id, commune, dossier string) (int, error) {
	return sc.EnregistrerNaissance(contexte(s, ServiceEtatCivil, nil), id, commune, "2026-11-20",
		"Enfant "+id, "Mère "+id, "F", dossier)
}

func publierSur(sc *SmartContract, s *fauxStub) ([]Statistique, error) {
	return sc.PublierStatistiques(contexte(s, OrganismeRegional, nil))
}

// reinitialiserProcessus simule le redémarrage du conteneur de chaincode : la variable globale repart de zéro.
func reinitialiserProcessus() { compteursSession = map[string]int{} }
