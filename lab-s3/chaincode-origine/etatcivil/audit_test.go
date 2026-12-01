package etatcivil

// Tests d'audit (Lab S3). Chaque test démontre un défaut du chaincode 2.0 :
// il ÉCHOUE sur le code du prestataire et PASSE après correction.

import (
	"bytes"
	"encoding/json"
	"fmt"
	"testing"
	"time"
)

// V1 — Déterminisme : la date d'enregistrement doit être l'horodatage de la transaction,
// identique sur tous les endosseurs, et non l'horloge locale du pair.
func TestV1_DateEnregistrementEstHorodatageTx(t *testing.T) {
	s := nouveauStub()
	enregistrer(t, s, "ACTE-V1-0001", "Cotonou", "MAT-V1-0001")
	acte, err := (&SmartContract{}).LireActe(contexte(s, OrganismeRegional, nil), "ACTE-V1-0001")
	if err != nil {
		t.Fatal(err)
	}
	attendu := horodatageTx.Format(time.RFC3339)
	if acte.EnregistreLe != attendu {
		t.Fatalf("EnregistreLe = %s, attendu l'horodatage de la transaction %s : "+
			"chaque endosseur écrit sa propre heure", acte.EnregistreLe, attendu)
	}
}

// V1 bis — deux endosseurs, à une seconde d'intervalle, doivent écrire exactement la même chose.
func TestV1_DeuxEndosseursEcriventLaMemeChose(t *testing.T) {
	s := nouveauStub()
	a, b := s.copie(), s.copie()
	sc := &SmartContract{}
	tr := map[string][]byte{"personne": []byte(`{"nomEnfant":"Kossi","nomMere":"Afi","sexe":"M"}`)}
	a.transitoire, b.transitoire = tr, tr
	if _, err := enregistrerSur(sc, a, "ACTE-V1-0002", "Cotonou", "MAT-V1-0002"); err != nil {
		t.Fatal(err)
	}
	time.Sleep(1100 * time.Millisecond)
	if _, err := enregistrerSur(sc, b, "ACTE-V1-0002", "Cotonou", "MAT-V1-0002"); err != nil {
		t.Fatal(err)
	}
	comparerEcritures(t, a, b)
}

// V2 — Déterminisme : PublierStatistiques parcourt une map, dont l'ordre est aléatoire en Go.
// Deux endosseurs produisent des octets différents : la transaction échoue (endossements discordants).
func TestV2_StatistiquesDeterministes(t *testing.T) {
	s := nouveauStub()
	for i, commune := range []string{"Cotonou", "Porto-Novo", "Parakou", "Abomey", "Ouidah", "Natitingou", "Bohicon"} {
		enregistrer(t, s, fmt.Sprintf("ACTE-V2-%04d", i), commune, fmt.Sprintf("MAT-V2-%04d", i))
	}
	sc := &SmartContract{}
	var reference []byte
	for essai := 0; essai < 30; essai++ {
		p := s.copie()
		if _, err := publierSur(sc, p); err != nil {
			t.Fatal(err)
		}
		v := p.ecritures[cleStatistiques]
		if reference == nil {
			reference = v
			continue
		}
		if !bytes.Equal(v, reference) {
			t.Fatalf("essai %d : deux endosseurs publient des statistiques différentes :\n%s\n%s", essai, reference, v)
		}
	}
}

// V3 — Contrôle d'accès : AnnulerActe est appelable par n'importe quel membre du canal.
func TestV3_AnnulerActeReserveAuxOfficiersOrg2(t *testing.T) {
	s := nouveauStub()
	enregistrer(t, s, "ACTE-V3-0001", "Cotonou", "MAT-V3-0001")
	sc := &SmartContract{}
	cas := []struct {
		nom string
		ctx *fauxContexte
	}{
		{"Org1 (service d'état civil)", contexte(s, ServiceEtatCivil, nil)},
		{"Org1 avec role=officier", contexte(s, ServiceEtatCivil, map[string]string{"role": "officier"})},
		{"Org2 sans attribut role", contexte(s, OrganismeRegional, nil)},
		{"Org2 avec role=agent", contexte(s, OrganismeRegional, map[string]string{"role": "agent"})},
	}
	for _, c := range cas {
		if err := sc.AnnulerActe(c.ctx, "ACTE-V3-0001", "essai"); err == nil {
			t.Errorf("%s a pu annuler un acte", c.nom)
		}
	}
}

// V4 — Confidentialité : les noms de l'enfant et de la mère ne doivent pas figurer dans l'état public
// (répliqué chez tous les membres, indélébile dans l'historique).
func TestV4_PasDeDonneePersonnelleDansEtatPublic(t *testing.T) {
	s := nouveauStub()
	enregistrer(t, s, "ACTE-V4-0001", "Cotonou", "MAT-V4-0001")
	for _, texte := range []string{"Enfant ACTE-V4-0001", "Mère ACTE-V4-0001"} {
		if s.etatContient(texte) {
			t.Errorf("donnée personnelle %q en clair dans l'état public", texte)
		}
	}
}

// V5 — Lecture non revérifiée : le contrôle anti-doublon s'appuie sur une requête riche (CouchDB),
// que Fabric ne revérifie pas à la validation (pas de protection contre les lectures fantômes).
func TestV5_PasDeRequeteRicheDansUneEcriture(t *testing.T) {
	s := nouveauStub()
	enregistrer(t, s, "ACTE-V5-0001", "Cotonou", "MAT-V5-0001")
	if s.requetesRiches != 0 {
		t.Fatalf("EnregistrerNaissance s'appuie sur %d requête(s) riche(s), non revérifiée(s) à la validation",
			s.requetesRiches)
	}
}

// V5 bis — deux transactions concurrentes, sur le même dossier de maternité, endossées sur le même état
// engagé (dans deux communes différentes, pour ne pas partager le compteur). Elles passent toutes deux
// le contrôle anti-doublon. Pour que la validation (MVCC) rejette la seconde, elles doivent lire et écrire
// une même clé : un index par clé, que Fabric revérifie. Avec la requête riche, aucune clé commune.
func TestV5_DoublonConcurrentDetectable(t *testing.T) {
	s := nouveauStub()
	a, b := s.copie(), s.copie()
	sc := &SmartContract{}
	if _, err := enregistrerSur(sc, a, "ACTE-V5-0002", "Cotonou", "MAT-V5-DUP"); err != nil {
		t.Fatal(err)
	}
	if _, err := enregistrerSur(sc, b, "ACTE-V5-0003", "Parakou", "MAT-V5-DUP"); err != nil {
		t.Fatal(err)
	}
	for cle := range a.ecritures {
		if _, ok := b.ecritures[cle]; ok {
			return // une clé commune : la seconde transaction sera invalidée (MVCC_READ_CONFLICT)
		}
	}
	a.valider()
	for k, v := range b.ecritures {
		a.etat[k] = v
	}
	t.Fatal("deux actes concurrents pour le même dossier n'ont aucune clé commune : " +
		"la validation laisse passer le doublon")
}

// V6 — Relecture de sa propre écriture : GetState ne voit pas le PutState de la même transaction.
// Les numéros d'ordre doivent valoir 1, 2, 3.
func TestV6_NumerotationCroissante(t *testing.T) {
	s := nouveauStub()
	for i := 1; i <= 3; i++ {
		n := enregistrer(t, s, fmt.Sprintf("ACTE-V6-%04d", i), "Parakou", fmt.Sprintf("MAT-V6-%04d", i))
		if n != i {
			t.Fatalf("acte %d : numéro renvoyé %d, attendu %d", i, n, i)
		}
		acte, _ := (&SmartContract{}).LireActe(contexte(s, OrganismeRegional, nil), fmt.Sprintf("ACTE-V6-%04d", i))
		if acte.Numero != i {
			t.Fatalf("acte %d : numéro enregistré %d, attendu %d", i, acte.Numero, i)
		}
	}
}

// V7 — État gardé en mémoire : les statistiques doivent dépendre de l'état engagé, pas de la variable
// globale du processus. Un pair qui redémarre (ou un autre pair) doit publier les mêmes chiffres.
func TestV7_StatistiquesIndependantesDuProcessus(t *testing.T) {
	s := nouveauStub()
	enregistrer(t, s, "ACTE-V7-0001", "Ouidah", "MAT-V7-0001")
	enregistrer(t, s, "ACTE-V7-0002", "Ouidah", "MAT-V7-0002")
	sc := &SmartContract{}

	avant, err := publierSur(sc, s.copie())
	if err != nil {
		t.Fatal(err)
	}
	reinitialiserProcessus() // simule le redémarrage du conteneur de chaincode
	apres, err := publierSur(sc, s.copie())
	if err != nil {
		t.Fatal(err)
	}
	if actesDe(avant, "Ouidah") != 2 || actesDe(apres, "Ouidah") != 2 {
		t.Fatalf("même état engagé, statistiques différentes : avant=%v après redémarrage=%v", avant, apres)
	}
}

// ------------------------------------------------------------------ aides

func comparerEcritures(t *testing.T, a, b *fauxStub) {
	t.Helper()
	for cle, v := range a.ecritures {
		if !bytes.Equal(v, b.ecritures[cle]) {
			t.Fatalf("les deux endosseurs écrivent des valeurs différentes pour %s :\n%s\n%s", cle, v, b.ecritures[cle])
		}
	}
}

func actesDe(stats []Statistique, commune string) int {
	for _, st := range stats {
		if st.Commune == commune {
			return st.Actes
		}
	}
	return 0
}

func decoder(t *testing.T, octets []byte) map[string]any {
	t.Helper()
	var m map[string]any
	if err := json.Unmarshal(octets, &m); err != nil {
		t.Fatal(err)
	}
	return m
}
