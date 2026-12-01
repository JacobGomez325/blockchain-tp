package etatcivil

// Acte est la partie PUBLIQUE d'un acte de naissance (version 2.1) : aucune donnée personnelle.
// Noms et sexe sont dans la collection privée ; le dossier de maternité n'apparaît que par son empreinte.
type Acte struct {
	DocType          string `json:"docType"`
	ID               string `json:"id"`
	Commune          string `json:"commune"`
	DateNaissance    string `json:"dateNaissance"`
	EmpreinteDossier string `json:"empreinteDossier"` // SHA-256 du dossier de la maternité
	Numero           int    `json:"numero"`
	Statut           string `json:"statut"`
	EnregistreLe     string `json:"enregistreLe"`
	EnregistrePar    string `json:"enregistrePar"`
	MotifAnnulation  string `json:"motifAnnulation,omitempty" metadata:",optional"`
}

// Statistique compte les actes d'une commune.
type Statistique struct {
	Commune string `json:"commune"`
	Actes   int    `json:"actes"`
}
