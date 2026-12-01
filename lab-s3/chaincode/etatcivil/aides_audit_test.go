package etatcivil

// Aides des tests d'audit — version adaptée à l'interface CORRIGÉE (2.1) :
// les données personnelles passent par le champ transitoire, les statistiques par une liste de communes.

import (
	"sort"
	"strings"
)

func enregistrerSur(sc *SmartContract, s *fauxStub, id, commune, dossier string) (int, error) {
	if len(s.transitoire) == 0 {
		s.transitoire = map[string][]byte{"personne": []byte(`{"nomEnfant":"Enfant ` + id +
			`","nomMere":"Mère ` + id + `","sexe":"F"}`)}
	}
	return sc.EnregistrerNaissance(contexte(s, ServiceEtatCivil, nil), id, commune, "2026-11-20", dossier)
}

// publierSur publie les statistiques des communes présentes dans l'état engagé.
func publierSur(sc *SmartContract, s *fauxStub) ([]Statistique, error) {
	var communes []string
	for k := range s.etat {
		if strings.HasPrefix(k, prefixeCompteur) {
			communes = append(communes, strings.TrimPrefix(k, prefixeCompteur))
		}
	}
	sort.Strings(communes)
	return sc.PublierStatistiques(contexte(s, OrganismeRegional, nil), communes)
}

// reinitialiserProcessus : plus aucun état en mémoire dans la version corrigée.
func reinitialiserProcessus() {}
