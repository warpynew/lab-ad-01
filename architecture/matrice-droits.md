# Matrice des droits — LAB-AD-01 (NovaTech Services)

> **Statut : CONFIGURÉE ET OBSERVÉE en M06 (18/12/2026), avec réserves.** Les 14 groupes (M03), les 6 dossiers et les 6 partages existent ; la configuration a été relue (49 CONFORME) et les accès ont été testés avec **un compte jetable par service** : 30 combinaisons sur 30 conformes à la matrice (`evidence/PC-01_M06-acces_2026-12-18_165145.txt`). Pas testé : les 15 vrais comptes, ni les accès locaux. Détail : `deployment/06-partages.md`.
> Créée le 16/12/2026. Le 1er jet (droits par groupe) a été **validé par l'utilisateur le 16/12/2026**.

## 1. Principes

- Méthode **AGDLP** : comptes → groupes globaux `GG_<Service>` (qui ?) → groupes de domaine local `DL_<Ressource>_<RW|R>` (quel accès ?) → permissions sur le dossier, **données aux `DL_` uniquement**.
- **Moindre privilège** : chaque groupe n'a que ce dont il a besoin.
- Droits : **RW** = modification (lecture, écriture, suppression) · **R** = lecture seule · **—** = aucun accès.
- Mots de passe : fictifs de lab, non stockés dans le dépôt.

## 2. Écart au README (décision de l'utilisateur, 16/12/2026)

Le README (M06) prévoit trois espaces : `RH`, `Compta`, `Commun`. **Décision : ajouter un espace dédié par service**, soit `Direction`, `Commercial` et `Informatique` en plus.

- **Pourquoi :** dans une PME réelle, un espace par service vaut mieux que rien ; il évite d'encombrer l'espace commun avec des documents propres à un service (par exemple la documentation technique de l'Informatique).
- **Nature de l'écart :** une **extension** (aucun des trois espaces du README n'est retiré ni modifié), donc pas de contradiction avec la mission. Le README reste inchangé (source de vérité de la mission) ; l'écart est consigné ici et sera repris dans `deployment/` et dans le rapport.
- **Conséquence :** M06 passe de 3 à 6 espaces, et la matrice compte 9 groupes `DL_`.

## 3. Ressources (espaces sur FS-01) — prévues

| Espace | Chemin prévu | Contenu |
|---|---|---|
| RH | `\\FS-01\RH` | dossiers du personnel (confidentiel) |
| Compta | `\\FS-01\Compta` | documents comptables |
| Direction | `\\FS-01\Direction` | documents de direction |
| Commercial | `\\FS-01\Commercial` | devis, clients, offres |
| Informatique | `\\FS-01\Informatique` | documentation technique |
| Commun | `\\FS-01\Commun` | documents partagés par tous |

## 4. Matrice groupes globaux × ressources (1er jet validé, étendu aux nouveaux espaces)

| Groupe global | RH | Compta | Direction | Commercial | Informatique | Commun |
|---|---|---|---|---|---|---|
| `GG_RH` | RW | — | — | — | — | RW |
| `GG_Comptabilite` | — | RW | — | — | — | RW |
| `GG_Direction` | R | R | RW | R | — | RW |
| `GG_Commercial` | — | — | — | RW | — | RW |
| `GG_Informatique` | — | — | — | — | RW | RW |

Décision de l'utilisateur (16/12/2026) : la Direction a un droit sur `Commercial` mais **aucun** sur `Informatique` ; l'espace `Direction` est validé. **Niveau pour `Commercial` : lecture seule (R)**, confirmé par l'utilisateur le 16/12/2026.

## 5. Groupes de domaine local déduits (à créer à l'étape 4)

| Groupe `DL_` | Permission sur le dossier | Membres (groupes globaux) |
|---|---|---|
| `DL_RH_RW` | Modification sur `\\FS-01\RH` | `GG_RH` |
| `DL_RH_R` | Lecture sur `\\FS-01\RH` | `GG_Direction` |
| `DL_Compta_RW` | Modification sur `\\FS-01\Compta` | `GG_Comptabilite` |
| `DL_Compta_R` | Lecture sur `\\FS-01\Compta` | `GG_Direction` |
| `DL_Direction_RW` | Modification sur `\\FS-01\Direction` | `GG_Direction` |
| `DL_Commercial_RW` | Modification sur `\\FS-01\Commercial` | `GG_Commercial` |
| `DL_Commercial_R` | Lecture sur `\\FS-01\Commercial` | `GG_Direction` |
| `DL_Informatique_RW` | Modification sur `\\FS-01\Informatique` | `GG_Informatique` |
| `DL_Commun_RW` | Modification sur `\\FS-01\Commun` | `GG_RH`, `GG_Comptabilite`, `GG_Direction`, `GG_Commercial`, `GG_Informatique` |

Groupes globaux (5) : `GG_Direction`, `GG_RH`, `GG_Comptabilite`, `GG_Commercial`, `GG_Informatique`. Total : 5 `GG_` + 9 `DL_` = 14 groupes.

## 6. Utilisateurs → groupes → droits effectifs

Déduit de `scripts/M03-utilisateurs.csv` (15 comptes créés le 16/12/2026) et de la matrice ci-dessus. Les droits effectifs sont **déduits**, pas testés.

| Utilisateur | Fonction | Groupe global | Droits effectifs |
|---|---|---|---|
| `cmoreau` | Directrice générale | `GG_Direction` | Direction RW · Commun RW · RH R · Compta R · Commercial R |
| `jfabre` | Directeur adjoint | `GG_Direction` | idem |
| `slambert` | Responsable RH | `GG_RH` | RH RW · Commun RW |
| `kbenali` | Gestionnaire de paie | `GG_RH` | idem |
| `ngirard` | Responsable comptable | `GG_Comptabilite` | Compta RW · Commun RW |
| `troux` | Comptable | `GG_Comptabilite` | idem |
| `lpetit` | Assistante comptable | `GG_Comptabilite` | idem |
| `amercier` | Directeur commercial | `GG_Commercial` | Commercial RW · Commun RW |
| `cdubois` | Commerciale | `GG_Commercial` | idem |
| `hmartin` | Commercial | `GG_Commercial` | idem |
| `ilefevre` | Assistante commerciale | `GG_Commercial` | idem |
| `mfontaine` | Responsable informatique | `GG_Informatique` | Informatique RW · Commun RW |
| `yhaddad` | Administratrice systèmes | `GG_Informatique` | idem |
| `pvidal` | Technicien support | `GG_Informatique` | idem |
| `egarnier` | Technicienne support | `GG_Informatique` | idem |

Hypothèse à garder en tête : l'Informatique administre les serveurs par des **comptes et droits d'administration distincts**, pas par ses droits sur les partages ; elle n'a donc pas d'accès aux dossiers RH ou Compta dans cette matrice.

## 7. Cas de test prévus pour M06 (accès autorisés **et** refus)

| # | Identité | Cible | Attendu |
|---|---|---|---|
| 1 | `troux` | `\\FS-01\Compta` | écriture autorisée |
| 2 | `cdubois` | `\\FS-01\Compta` | **refusé** |
| 3 | `cmoreau` | `\\FS-01\Compta` | lecture autorisée, **écriture refusée** |
| 4 | `cmoreau` | `\\FS-01\RH` | lecture autorisée, **écriture refusée** |
| 5 | `kbenali` | `\\FS-01\Compta` | **refusé** |
| 6 | `pvidal` | `\\FS-01\RH` | **refusé** |
| 7 | `hmartin` | `\\FS-01\Commercial` | écriture autorisée |
| 8 | `ngirard` | `\\FS-01\Commercial` | **refusé** |
| 8b | `jfabre` | `\\FS-01\Commercial` | lecture autorisée, **écriture refusée** |
| 8c | `jfabre` | `\\FS-01\Informatique` | **refusé** |
| 9 | `yhaddad` | `\\FS-01\Informatique` | écriture autorisée |
| 10 | tout compte du lab | `\\FS-01\Commun` | écriture autorisée |

## 8. Limites

- Matrice **prévue** : ni groupes, ni partages, ni permissions NTFS n'existent encore.
- Les droits effectifs du §6 sont une **déduction** à partir des appartenances prévues.
- Pas de gestion d'exceptions (un salarié à cheval sur deux services) ni de groupes de responsables ; à ajouter si une mission l'exige.
