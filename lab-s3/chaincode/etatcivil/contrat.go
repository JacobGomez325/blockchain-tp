// Package etatcivil — chaincode « EtatCivil », version 2.1 : version 2.0 du prestataire, corrigée après audit (Lab S3).
//
// Corrections (voir tableau-defauts.md) :
//
//	V1  date d'enregistrement = horodatage de la transaction (GetTxTimestamp), plus l'horloge du pair ;
//	V2  statistiques produites dans un ordre fixé (communes triées), plus de parcours de map ;
//	V3  AnnulerActe réservée aux officiers (attribut role=officier) de l'organisme régional ;
//	V4  noms et sexe hors de l'état public : collection de données privées alimentée par le champ transitoire ;
//	V5  anti-doublon par une lecture de clé composite (revérifiée à la validation), plus de requête riche ;
//	V6  le numéro d'ordre est calculé, et non relu après PutState ;
//	V7  plus aucun état gardé en mémoire : les statistiques se calculent depuis l'état engagé.
package etatcivil

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"sort"
	"strconv"
	"time"

	"github.com/hyperledger/fabric-contract-api-go/v2/contractapi"
)

// Les organisations du consortium dans le réseau du lab.
const (
	ServiceEtatCivil  = "Org1MSP" // service d'état civil d'un pays membre
	OrganismeRegional = "Org2MSP" // organisme régional
	prefixeCompteur   = "COMPTEUR-"
	cleStatistiques   = "STATISTIQUES"
	indexDossier      = "dossier~acte"        // clé composite : empreinte du dossier → acte
	collectionPrivee  = "collectionPersonnes" // collection de données privées de l'Org1 (collections_config.json)
	cleTransitoire    = "personne"            // champ transitoire : {"nomEnfant","nomMere","sexe"}
)

// Personne regroupe les données personnelles d'un acte : elles ne vont jamais dans l'état public.
type Personne struct {
	NomEnfant string `json:"nomEnfant"`
	NomMere   string `json:"nomMere"`
	Sexe      string `json:"sexe"`
}

// SmartContract est le contrat EtatCivil.
type SmartContract struct {
	contractapi.Contract
}

// EnregistrerNaissance enregistre un acte de naissance et renvoie son numéro d'ordre dans la commune.
// Les données personnelles (noms, sexe) sont transmises dans le champ transitoire « personne »,
// jamais en argument : les arguments sont inscrits dans le bloc et répliqués chez tous les membres.
func (s *SmartContract) EnregistrerNaissance(ctx contractapi.TransactionContextInterface,
	id, commune, dateNaissance, numeroDossier string) (int, error) {

	msp, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
		return 0, err
	}
	if msp != ServiceEtatCivil {
		return 0, fmt.Errorf("accès refusé : seul le service d'état civil enregistre une naissance")
	}
	stub := ctx.GetStub()
	existant, err := stub.GetState(id)
	if err != nil {
		return 0, err
	}
	if existant != nil {
		return 0, fmt.Errorf("l'acte %s existe déjà", id)
	}

	// V4 — données personnelles : champ transitoire → collection privée
	transitoire, err := stub.GetTransient()
	if err != nil {
		return 0, err
	}
	brut, ok := transitoire[cleTransitoire]
	if !ok {
		return 0, fmt.Errorf("champ transitoire %q absent : noms et sexe ne passent pas en argument", cleTransitoire)
	}
	var personne Personne
	if err := json.Unmarshal(brut, &personne); err != nil {
		return 0, fmt.Errorf("champ transitoire %q illisible : %v", cleTransitoire, err)
	}

	// V5 — anti-doublon par une lecture de clé (revérifiée par la validation MVCC)
	empreinte := empreinteDossier(numeroDossier)
	cleIndex, err := stub.CreateCompositeKey(indexDossier, []string{empreinte})
	if err != nil {
		return 0, err
	}
	deja, err := stub.GetState(cleIndex)
	if err != nil {
		return 0, err
	}
	if deja != nil {
		return 0, fmt.Errorf("doublon : ce dossier de maternité a déjà produit l'acte %s", deja)
	}

	// V6 — numérotation : la valeur écrite est calculée, pas relue
	cleCompteur := prefixeCompteur + commune
	precedent, err := lireEntier(ctx, cleCompteur)
	if err != nil {
		return 0, err
	}
	numero := precedent + 1

	// V1 — horodatage de la transaction, identique sur tous les endosseurs
	ts, err := stub.GetTxTimestamp()
	if err != nil {
		return 0, err
	}

	acte := Acte{
		DocType: "acte", ID: id, Commune: commune, DateNaissance: dateNaissance,
		EmpreinteDossier: empreinte,
		Numero:           numero, Statut: "valide",
		EnregistreLe:  ts.AsTime().UTC().Format(time.RFC3339),
		EnregistrePar: msp,
	}
	octets, err := json.Marshal(acte)
	if err != nil {
		return 0, err
	}
	octetsPersonne, err := json.Marshal(personne)
	if err != nil {
		return 0, err
	}
	if err := stub.PutPrivateData(collectionPrivee, id, octetsPersonne); err != nil {
		return 0, err
	}
	if err := stub.PutState(cleCompteur, []byte(strconv.Itoa(numero))); err != nil {
		return 0, err
	}
	if err := stub.PutState(cleIndex, []byte(id)); err != nil {
		return 0, err
	}
	if err := stub.PutState(id, octets); err != nil {
		return 0, err
	}
	return numero, nil
}

// LireActe renvoie un acte (partie publique : aucune donnée personnelle).
func (s *SmartContract) LireActe(ctx contractapi.TransactionContextInterface, id string) (*Acte, error) {
	octets, err := ctx.GetStub().GetState(id)
	if err != nil {
		return nil, err
	}
	if octets == nil {
		return nil, fmt.Errorf("l'acte %s n'existe pas", id)
	}
	var acte Acte
	if err := json.Unmarshal(octets, &acte); err != nil {
		return nil, err
	}
	return &acte, nil
}

// AnnulerActe annule un acte frauduleux ou erroné, avec un motif.
// V3 — réservée aux officiers (attribut de certificat role=officier) de l'organisme régional.
func (s *SmartContract) AnnulerActe(ctx contractapi.TransactionContextInterface, id, motif string) error {
	msp, err := ctx.GetClientIdentity().GetMSPID()
	if err != nil {
		return err
	}
	if msp != OrganismeRegional {
		return fmt.Errorf("accès refusé : seul l'organisme régional annule un acte")
	}
	if err := ctx.GetClientIdentity().AssertAttributeValue("role", "officier"); err != nil {
		return fmt.Errorf("accès refusé : l'annulation exige l'attribut role=officier (%v)", err)
	}
	acte, err := s.LireActe(ctx, id)
	if err != nil {
		return err
	}
	if acte.Statut == "annule" {
		return fmt.Errorf("l'acte %s est déjà annulé", id)
	}
	acte.Statut = "annule"
	acte.MotifAnnulation = motif
	octets, err := json.Marshal(acte)
	if err != nil {
		return err
	}
	return ctx.GetStub().PutState(id, octets)
}

// PublierStatistiques écrit dans le registre le nombre d'actes des communes demandées.
// V2 et V7 — les chiffres viennent de l'état engagé (compteurs), dans l'ordre alphabétique des communes :
// même résultat sur tous les endosseurs, et après tout redémarrage.
func (s *SmartContract) PublierStatistiques(ctx contractapi.TransactionContextInterface,
	communes []string) ([]Statistique, error) {

	triees := append([]string(nil), communes...)
	sort.Strings(triees)
	stats := []Statistique{}
	for i, commune := range triees {
		if i > 0 && commune == triees[i-1] {
			continue // doublon dans la liste
		}
		n, err := lireEntier(ctx, prefixeCompteur+commune)
		if err != nil {
			return nil, err
		}
		stats = append(stats, Statistique{Commune: commune, Actes: n})
	}
	octets, err := json.Marshal(stats)
	if err != nil {
		return nil, err
	}
	if err := ctx.GetStub().PutState(cleStatistiques, octets); err != nil {
		return nil, err
	}
	return stats, nil
}

// NombreActes renvoie le compteur d'une commune, lu dans l'état.
func (s *SmartContract) NombreActes(ctx contractapi.TransactionContextInterface, commune string) (int, error) {
	return lireEntier(ctx, prefixeCompteur+commune)
}

func lireEntier(ctx contractapi.TransactionContextInterface, cle string) (int, error) {
	octets, err := ctx.GetStub().GetState(cle)
	if err != nil {
		return 0, err
	}
	if octets == nil {
		return 0, nil
	}
	return strconv.Atoi(string(octets))
}

// empreinteDossier : le numéro de dossier de la maternité ne figure pas en clair dans l'état public.
// Limite : un numéro de dossier a peu d'entropie, son empreinte se retrouve par essais ;
// elle sert d'index anti-doublon, pas de protection forte (voir tableau-defauts.md).
func empreinteDossier(numeroDossier string) string {
	e := sha256.Sum256([]byte("etatcivil/dossier/" + numeroDossier))
	return hex.EncodeToString(e[:])
}
