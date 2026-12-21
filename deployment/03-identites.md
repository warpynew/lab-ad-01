# 03 — Organiser les identités (M03)

> Légende : ☐ prévu · ◐ fait, non prouvé (déclaré) · ☑ vérifié (preuve dans `evidence/`).
> Mots de passe : uniquement des valeurs **fictives de lab**. Le mot de passe initial des 15 comptes est saisi à l'exécution du script, **jamais écrit** dans le dépôt ni dans les preuves.
> Dernière mise à jour : 16/12/2026. Rapport (validé le 16/12/2026) : `reports/M03-rapport.md`. Matrice : `architecture/matrice-droits.md`.

## 1. Convention de nommage (validée par l'auteur le 16/12/2026)

| Objet | Convention | Exemple |
|---|---|---|
| Compte (`sAMAccountName`) | initiale du prénom + nom, minuscules, sans accent | `mdupont` |
| Nom affiché | `Prénom NOM` | `Marie DUPONT` |
| UPN | `sAMAccountName@ad.novatech.test` | `mdupont@ad.novatech.test` |
| OU | nom du service, sans accent | `Comptabilite` |
| Groupe global | `GG_<Service>` | `GG_Comptabilite` |
| Groupe de domaine local | `DL_<Ressource>_<RW\|R>` | `DL_Compta_RW` |

Principe **AGDLP** : comptes → `GG_` (qui ?) → `DL_` (quel accès ?) → permissions sur le dossier, données aux `DL_` seulement.

## 2. Écarts au README (décisions de l'auteur et de Claude, 16/12/2026)

- **Trois espaces de plus en M06** : `Direction`, `Commercial`, `Informatique`, en plus de `RH`, `Compta`, `Commun`. Extension (le README n'est pas modifié). Voir `architecture/matrice-droits.md` §2.
- **OU `Groupes`** : ajoutée aux cinq OU du README pour ranger les 14 groupes à part des comptes. Choix présenté à l'auteur, non contesté.
- **Direction** : lecture sur RH, Compta et Commercial ; aucun droit sur Informatique.

## 3. Étapes

Toutes sur **DC-01 (le serveur, Server Core)**. Méthode : fichiers dans `scripts/` (dossier partagé `\\VBoxSvr\scripts`), copiés dans `C:\Temp`, lancés par `powershell -ExecutionPolicy Bypass -File …`. Chaque script écrit sa sortie dans `\\VBoxSvr\evidence`.

1. ☑ **Convention de nommage** : validée (décision, sans commande).
2. ◐ **OU** : créées par l'auteur **avant** le script (création non vue, **déclarée**) ; script `scripts/New-M03-OU.ps1` (relançable, crée seulement ce qui manque). Résultat ☑ : 5 OU présentes, protégées (`evidence/DC-01_M03-creation-OU_2026-12-16_190543.txt`).
3. ☑ **15 utilisateurs** : `scripts/New-M03-Utilisateurs.ps1` + `scripts/M03-utilisateurs.csv` (15 × `[CREE]`, `evidence/DC-01_M03-creation-utilisateurs_2026-12-16_191315.txt`). Comptes activés, mot de passe à changer à la première connexion.
4. ☑ **14 groupes** : `scripts/New-M03-Groupes.ps1` + `M03-groupes.csv` + `M03-appartenances-DL.csv` (OU `Groupes`, 14 groupes, 15 utilisateurs dans les `GG_`, 13 liens `GG_`→`DL_`, `evidence/DC-01_M03-creation-groupes_2026-12-16_194059.txt`).
5. ◐ **Matrice** : `architecture/matrice-droits.md`, droits **prévus** (rien de configuré sur dossier).
6. ☑ **Contrôle groupé de fin de phase** (règle n° 9) : `scripts/Test-M03-Verification.ps1` (lecture seule).

## 4. Résultats du contrôle (16/12/2026, 19:45)

Bilan : **149 CONFORME, 0 ECART** (`evidence/DC-01_verif-M03_2026-12-16_194501.txt`).

| Contrôle | Résultat | Statut |
|---|---|---|
| 5 OU de service + OU `Groupes` | présentes, `ProtectedFromAccidentalDeletion = True` | ☑ |
| 15 comptes | activés, OU réelle (DN) = service, UPN `id@ad.novatech.test`, `pwdLastSet = 0`, membres du bon `GG_` | ☑ |
| Effectifs par OU | 2 Direction, 2 RH, 3 Comptabilite, 4 Commercial, 4 Informatique | ☑ |
| 14 groupes | étendue, catégorie `Security`, OU `Groupes`, membres identiques aux CSV et à la matrice | ☑ |
| Exports | `DC-01_export-OU_…194501.csv`, `…export-utilisateurs_…`, `…export-groupes_…` | ☑ |

## 5. Limites et reste à faire

- Le contrôle compare l'annuaire aux CSV du lab, qui l'ont rempli : il prouve la conformité à l'intention, pas la justesse de l'intention.
- Aucune ouverture de session testée (PC-01 non joint, M04) ; l'obligation de changer le mot de passe est lue par `pwdLastSet`, non éprouvée.
- Aucun droit sur dossier : groupes et matrice **prévus**, testés en M06 (10 cas + 2 cas Direction dans `matrice-droits.md` §7).
- Création initiale des OU non vue (script lancé après coup).
- Reste de M02 : relancer le contrôle M02 après 24 h (2 écarts `dcdiag`), source de temps du PDC, ouverture des consoles RSAT depuis PC-01.
- Aucun instantané VirtualBox pris après M03 (décision de l'auteur, 16/12/2026 : pas nécessaire).

## 6. Preuves

- `evidence/DC-01_M03-creation-OU_2026-12-16_190211.txt` et `…_190543.txt`
- `evidence/DC-01_M03-creation-utilisateurs_2026-12-16_191315.txt`
- `evidence/DC-01_M03-creation-groupes_2026-12-16_194059.txt`
- `evidence/DC-01_verif-M03_2026-12-16_194501.txt` + 3 exports CSV
- Index : `evidence/INDEX.md`.
