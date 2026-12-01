package etatcivil

// Tests FOURNIS avec la version 2.0. Ils passent tous… et pourtant le code est vulnérable.
// Votre mission : écrire, pour chaque défaut trouvé, un test qui ÉCHOUE sur ce code et PASSE après correction.
//
// ADAPTÉS à l'interface 2.1 (audit Lab S3) : les noms et le sexe passent par le champ transitoire
// « personne » (aide personne()), et non plus en argument. Le contenu des tests est inchangé.

import "testing"

func enregistrer(t *testing.T, s *fauxStub, id, commune, dossier string) int {
	t.Helper()
	s.transitoire = personne("Enfant "+id, "Mère "+id, "F")
	n, err := (&SmartContract{}).EnregistrerNaissance(contexte(s, ServiceEtatCivil, nil),
		id, commune, "2026-11-20", dossier)
	if err != nil {
		t.Fatalf("enregistrement de %s : %v", id, err)
	}
	s.valider()
	return n
}

// personne prépare le champ transitoire d'une transaction EnregistrerNaissance.
func personne(nomEnfant, nomMere, sexe string) map[string][]byte {
	return map[string][]byte{"personne": []byte(`{"nomEnfant":"` + nomEnfant + `","nomMere":"` + nomMere +
		`","sexe":"` + sexe + `"}`)}
}

func TestEnregistrerPuisLire(t *testing.T) {
	s := nouveauStub()
	enregistrer(t, s, "ACTE-2026-0001", "Cotonou", "MAT-0001")
	acte, err := (&SmartContract{}).LireActe(contexte(s, OrganismeRegional, nil), "ACTE-2026-0001")
	if err != nil || acte.Commune != "Cotonou" || acte.Statut != "valide" {
		t.Fatalf("lecture : %+v, %v", acte, err)
	}
}

func TestActeNeSEnregistrePasDeuxFois(t *testing.T) {
	s := nouveauStub()
	enregistrer(t, s, "ACTE-2026-0002", "Cotonou", "MAT-0002")
	s.transitoire = personne("x", "y", "M")
	_, err := (&SmartContract{}).EnregistrerNaissance(contexte(s, ServiceEtatCivil, nil),
		"ACTE-2026-0002", "Cotonou", "2026-11-20", "MAT-9999")
	if err == nil {
		t.Fatal("un acte existant a été réenregistré")
	}
}

func TestDossierDeMaterniteUnique(t *testing.T) {
	s := nouveauStub()
	enregistrer(t, s, "ACTE-2026-0003", "Porto-Novo", "MAT-0003")
	s.transitoire = personne("x", "y", "M")
	_, err := (&SmartContract{}).EnregistrerNaissance(contexte(s, ServiceEtatCivil, nil),
		"ACTE-2026-0004", "Porto-Novo", "2026-11-20", "MAT-0003")
	if err == nil {
		t.Fatal("un même dossier de maternité a produit deux actes")
	}
}

func TestSeulLeServiceEnregistre(t *testing.T) {
	s := nouveauStub()
	s.transitoire = personne("x", "y", "F")
	_, err := (&SmartContract{}).EnregistrerNaissance(contexte(s, OrganismeRegional, nil),
		"ACTE-2026-0005", "Parakou", "2026-11-20", "MAT-0005")
	if err == nil {
		t.Fatal("l'organisme régional a pu enregistrer une naissance")
	}
}

func TestAnnulerActe(t *testing.T) {
	s := nouveauStub()
	enregistrer(t, s, "ACTE-2026-0006", "Abomey", "MAT-0006")
	c := contexte(s, OrganismeRegional, map[string]string{"role": "officier"})
	if err := (&SmartContract{}).AnnulerActe(c, "ACTE-2026-0006", "acte frauduleux"); err != nil {
		t.Fatal(err)
	}
	s.valider()
	acte, _ := (&SmartContract{}).LireActe(c, "ACTE-2026-0006")
	if acte.Statut != "annule" {
		t.Fatalf("statut %s", acte.Statut)
	}
}
