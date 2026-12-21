# 06 — Configurer les partages (M06)

> Légende : ☐ prévu · ◐ fait, non prouvé (déclaré) · ☑ vérifié (preuve dans `evidence/`).
> Mots de passe : aucun écrit dans le dépôt. Les mots de passe des comptes jetables sont générés en mémoire et jamais affichés.
> Dernière mise à jour : 18/12/2026. Rapport (validé le 18/12/2026) : `reports/M06-rapport.md`. Matrice : `architecture/matrice-droits.md`. Aucun instantané VirtualBox après M04 ; aucun commit.

## 1. Décisions (de l'auteur, 18/12/2026)

- **Données dans `C:\Partages`** (un seul disque de 60 Go, 47 Go libres ; aucun disque ajouté, la VM n'est pas modifiée). Choix de simplicité, pas de bonne pratique de production.
- **Modèle A** : partage ouvert à `Authenticated Users` en Modification (+ `Administrators` en Contrôle total), droits précis en NTFS sur les `DL_`. Autres modèles décrits dans le journal « À comprendre » M06 (entrées 17 et 21).
- **Comptes de test jetables** (`zz.test.*`, un par `GG_`) plutôt que de changer les mots de passe des 15 comptes réels.
- **OU `Serveurs`** pour FS-01 (écart au README, comme l'OU `Groupes` de M03) ; PC-01 reste dans `Computers`.
- **6 espaces** (extension décidée le 16/12/2026) : `RH`, `Compta`, `Direction`, `Commercial`, `Informatique`, `Commun`.

## 2. Objets créés

| Objet | Nature | Détail | Statut |
|---|---|---|---|
| `OU=Serveurs,DC=ad,DC=novatech,DC=test` | OU, protégée contre la suppression | contient `FS-01` seul | ☑ |
| `CN=FS-01,OU=Serveurs,…` | compte machine | Server 2025 Standard Evaluation, activé, DNS `fs-01.ad.novatech.test` → `10.20.0.20` | ☑ |
| rôle `FS-FileServer` | rôle Windows (FS-01) | Available → Installed, sans redémarrage requis | ☑ |
| `C:\Partages` + 6 dossiers | dossiers NTFS | héritage coupé ; `SYSTEM` et `Administrators` Contrôle total ; `DL_<Ressource>_RW` Modification ; `DL_<Ressource>_R` Lecture ; aucune entrée Deny | ☑ (relu par le script, 49 CONFORME) |
| 6 partages SMB | `\\FS-01\<espace>` | `Authenticated Users` Change, `Administrators` Full, `AccessBased` | ☑ |
| règle de pare-feu `FPS-SMB-In-TCP` | TCP 445 entrant | activée par le script ; **4 autres règles actives** vues au relevé « après » (voir §5) | ☑ |
| comptes `zz.test.*` (5) | comptes jetables | créés puis supprimés par le test d'accès ; 0 restant | ☑ |

## 3. Étapes et preuves

1. ☑ **Relevé « avant »** (18/12, 15:35) : FS-01 en `WORKGROUP`, un disque, rôle non installé, 3 partages par défaut ; objet `FS-01` absent de l'annuaire.
2. ☑ **OU `Serveurs`** (16:09) : `Join-M06-FS01.ps1 -Role DC` (simulation puis réel) ; relecture CONFORME (protégée, vide).
3. ☑ **Contrôles de jointure** (16:10 puis 16:13) : `-Role FS` sans puis avec `-Join` ; redémarrage **déclaré** ; second `-Join` refusé par le garde-fou (« déjà joint »).
4. ☑ **Contrôle de la jointure** (16:25) : `Test-M06-VerifJointure.ps1` : DC 7 CONFORME, FS 6 CONFORME (canal sécurisé, objet dans l'OU, DNS, `Domain Admins` dans le groupe local, profil réseau `DomainAuthenticated`).
5. ☑ **Rôle, dossiers, droits, partages, pare-feu** (16:36) : `New-M06-Partages.ps1` (simulation puis réel) : 9 `DL_` résolus ; relecture 49 CONFORME, 0 ECART.
6. ☑ **Test d'accès** : 4e exécution de `Test-M06-Acces.ps1` (16:51) : 5 comptes jetables × 6 partages (lecture, écriture, suppression) : **30 CONFORME, 0 ECART** ; 6 partages visibles pour chaque compte ; nettoyage vérifié (`GG_` 2/3/2/4/4, 0 compte restant).
7. ☑ **Relevé « après »** (16:59) : `PartOfDomain` True, rôle Installed, 6 partages, objet dans l'OU, DNS résolu, 5 `GG_` / 9 `DL_` inchangés.

## 4. Tableau avant / après

| Élément | Avant (15:35) | Après (16:59) |
|---|---|---|
| FS-01 | `WORKGROUP` | membre de `ad.novatech.test` (`OU=Serveurs`) |
| Objet annuaire / DNS | absent / aucun enregistrement | présent / `10.20.0.20` |
| Rôle `FS-FileServer` | Available | Installed |
| Partages | `ADMIN$`, `C$`, `IPC$` | + 6 partages sous `C:\Partages` |
| SMB1 | désactivé | désactivé |
| Règles « Partage de fichiers » actives | 0 sur 17 | 1 sur 17 (+ 4 autres règles actives hors groupe) |
| Heure | non synchronisée, `time.windows.com`, −50 s | stratum 2, source DC-01, −6,6 à −8,6 s |

## 5. Limites et réserves

- Le test d'accès porte sur **un compte jetable par service**, pas sur les 15 vrais comptes ; les cas nommés de la matrice (§7) sont couverts par le compte du même service. Aucune ouverture de session interactive, aucun test local sur FS-01.
- Refus constatés (lecture et écriture), code d'erreur SMB exact non lu.
- **Pare-feu** : outre `FPS-SMB-In-TCP`, le relevé « après » liste actives `File Server Remote Management (SMB-In)` (profil Any) et trois règles `File and Printer Sharing (Restrictive)` (profil Domain : SMB-In, Echo ICMPv4, Echo ICMPv6). Elles ne figuraient pas à l'« avant » ; cause **déduite** (installation du rôle et/ou jointure), non vérifiée ; non examinées une à une.
- **Heure de FS-01** : écart −50 → −16 → −25 → −7 s selon l'instant ; converge vers DC-01 (source retenue après jointure) mais DC-01 n'a toujours pas de source externe.
- **Échecs du script de test (corrigés)** : `net use … /delete` traité comme erreur fatale (5 comptes restés, supprimés par `-CleanupOnly`) ; chemins `ZT:\…` mal résolus (écritures non testées à 16:46) ; « Accès refusé » aux contrôles préalables à 16:48, **cause non établie**, non reproduit à 16:51.
- Le propriétaire d'un fichier peut en changer les droits (hors périmètre) ; pas de quotas ni de sauvegarde ; `C:` partagé avec le système.
- 2 écarts `dcdiag` de M02 non élucidés ; DC-01 sans source de temps externe ; PC-01 reste dans `Computers`.

## 6. Scripts

| Script | Machine | Effet |
|---|---|---|
| `Test-M06-EtatAvant.ps1 -Role FS\|DC [-Label avant\|apres]` | FS-01 / DC-01 | lecture seule |
| `Join-M06-FS01.ps1 -Role DC [-DryRun]` | DC-01 | crée l'OU `Serveurs` |
| `Join-M06-FS01.ps1 -Role FS [-Join]` | FS-01 | contrôles, puis jointure dans l'OU (mot de passe saisi en console, jamais écrit) |
| `Test-M06-VerifJointure.ps1 -Role FS\|DC` | FS-01 / DC-01 | lecture seule |
| `New-M06-Partages.ps1 [-DryRun]` | FS-01 | rôle, dossiers, droits NTFS, partages, règle SMB-In |
| `Test-M06-Acces.ps1 [-DryRun] [-CleanupOnly]` | PC-01 (Domain Admins) | **modifie temporairement** : 5 comptes jetables, tests, nettoyage |
