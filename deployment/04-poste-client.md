# 04 — Intégrer le poste client (M04)

> Légende : ☐ prévu · ◐ fait, non prouvé (déclaré) · ☑ vérifié (preuve dans `evidence/`).
> Mots de passe : le compte utilisé pour la jointure est `NOVATECH\Administrator` ; son mot de passe est saisi à l'exécution, **jamais écrit** dans le dépôt, les rapports ni les preuves.
> Dernière mise à jour : 17/12/2026. Rapport (validé le 17/12/2026) : `reports/M04-rapport.md`. Instantanés VirtualBox `M04-apres-jointure_2026-12-17` pris à chaud sur DC-01 et PC-01 (vérifiés par `snapshot list`).

## 1. Décisions

- **DHCP sur DC-01** (README M04). Serveurs en adresse fixe ; postes en DHCP dans `10.20.0.100–199` (bail 8 jours). Le DHCP de FW-01 reste désactivé : un seul serveur DHCP sur le LAN.
- **DNS distribué par DHCP : DC-01 seul** (`10.20.0.10`). Un autre DNS ferait échouer la localisation du contrôleur de domaine.
- **Compte de jointure : `NOVATECH\Administrator`** (administrateur du domaine). Les 15 comptes de M03 ne sont pas utilisés ici.
- **PC-01 reste dans le conteneur `Computers`** (décision de l'auteur, 17/12/2026). Pas d'OU pour les postes pour l'instant ; à reconsidérer avant les GPO de M05 (entrées 23 et 24 du journal « À comprendre » M04).
- **Session avec un compte de M03 : non testée**, volontairement (décision de l'auteur, 17/12/2026 : ne pas changer leurs mots de passe pour l'instant).

## 2. Étapes

1. ☑ **DHCP sur DC-01 (le serveur)** : `scripts/New-M04-Dhcp.ps1` : rôle installé, étendue `10.20.0.100–199` active, options 3 / 6 / 15, serveur autorisé dans AD (`evidence/DC-01_M04-dhcp_2026-12-16_235926.txt`). Groupes `DHCP Administrators` / `DHCP Users` **non créés** (volontaire).
2. ☑ **PC-01 (le client) en DHCP** : `scripts/Join-M04-PC01.ps1` sans `-Join` : bail `10.20.0.100`, passerelle, DNS, suffixe conformes (`evidence/PC-01_M04-jointure_2026-12-17_001046.txt`).
3. ☑ **Jointure de PC-01** : `Join-M04-PC01.ps1 -Join`, relancé après l'incident (§3). Rapport `evidence/PC-01_M04-jointure_2026-12-17_142012.txt` : « Jointure demandée sans erreur » ; l'effet est établi par l'étape 5.
4. ◐ **Redémarrage et ouverture de session** : faits par l'auteur (**déclaré**) ; la session de domaine est **vue** dans le contrôle (étape 5).
5. ☑ **Contrôle groupé de fin de phase** (règle n° 9) : `scripts/Test-M04-Verification.ps1`, lecture seule, lancé sur DC-01 et sur PC-01.

## 3. Incident : échec de la jointure (17/12/2026, 00:12 → 14:20)

| Élément | Constat | Statut |
|---|---|---|
| Symptôme | « Le nom d'utilisateur ou le mot de passe est incorrect » à chaque essai ; PC-01 reste dans `WORKGROUP` | ☑ (rapports `evidence/PC-01_M04-jointure_*.txt`) |
| Code côté client | `NetpJoinDomainOnDs … 0x52e` : identifiants refusés ; le DC est bien trouvé avant | ☑ (`evidence/PC-01_M04-diagnostic-jointure_2026-12-17_140508.txt`) |
| Causes écartées | réseau, DNS (SRV, `dc-01`), ports 53/88/135/389/445/464, `nltest`, écart d'heure (−0,022 s à −36,6 s, sous les 300 s de Kerberos), compte verrouillé / expiré / désactivé, clavier (les deux machines en `fr-FR`) | ☑ |
| Test d'identifiants | `net use \\10.20.0.10\IPC$ /user:NOVATECH\Administrator *` réussi : mot de passe bon | ◐ (**déclaré** ; `4776` réussi depuis PC-01 à 14:08:14 sur DC-01) |
| Cause constatée | Journal de DC-01 : `4625` `0xc000006a` (mot de passe erroné, compte `Administrator`) à 14:10:54, puis `4625` `0xc0000064` (compte inexistant, reçu **`Administrato`**) à 14:14:32, depuis `10.20.0.100`. Saisie déformée dans la fenêtre `Get-Credential` | ☑ pour les événements ; rapprochement avec les essais de PC-01 **déduit** des heures |
| Correction | `Join-M04-PC01.ps1` : compte fixé par `-JoinAccount` (`NOVATECH\Administrator`), mot de passe seul saisi en console (`Read-Host -AsSecureString`) | ☑ (jointure réussie à 14:20) |
| Cause racine | Faute de frappe ou touche perdue dans la VM : **non établie** | — |
| Essai de 00:12 | Hors de la fenêtre du premier diagnostic (6 h) : on ne sait pas s'il est arrivé sur DC-01 | non élucidé |

Outils : `scripts/Test-M04-DiagnosticJointure.ps1` (`-Role DC` / `-Role PC`, lecture seule). Preuves : `evidence/DC-01_M04-diagnostic-jointure_2026-12-17_140307.txt`, `…_141733.txt`, `evidence/PC-01_M04-diagnostic-jointure_2026-12-17_140508.txt`.

## 4. Résultats du contrôle (17/12/2026, 16:22–16:23)

| Machine | Bilan | Preuve |
|---|---|---|
| DC-01 (serveur) | 13 CONFORME, 5 INFO, 1 NON TESTE, 0 ECART | `evidence/DC-01_verif-M04_2026-12-17_162220.txt` |
| PC-01 (client) | 19 CONFORME, 5 INFO, 1 NON TESTE, 0 ECART (deux passes) | `evidence/PC-01_verif-M04_2026-12-17_162337.txt`, `…_162351.txt` |

Constats ☑ : objet `PC-01` dans `CN=Computers`, activé, membre de `Domain Computers` ; canal sécurisé `True` ; session `novatech\administrator` authentifiée par `\\DC-01` ; DHCP, options, bail et enregistrement DNS A (`10.20.0.100`) conformes ; PC-01 synchronisé sur `DC-01.ad.novatech.test` (écart −0,281 s à la 2e passe). Les preuves du README (`ipconfig /all`, `whoami /all`, appartenance) sont dans l'annexe des fichiers PC-01.

## 5. Limites et reste à faire

- Session testée **seulement avec le compte administrateur du domaine** (très privilégié) ; aucun des 15 comptes de M03 n'a ouvert de session (décision de l'auteur) : à faire avant M05 / M06 si l'on veut éprouver les droits.
- PC-01 dans `Computers` : une GPO ciblée « postes » est impossible tant qu'il n'est pas dans une OU.
- DC-01 sans source de temps externe (`Local CMOS Clock`) ; dérive d'horloge vue avant la jointure (PC-01 hors domaine) ; depuis la jointure PC-01 suit DC-01.
- Les 2 écarts `dcdiag` de M02 restent acceptés, non élucidés.
- Les groupes `DHCP Administrators` / `DHCP Users` n'existent pas ; le DHCP est géré par l'administrateur du domaine.
- Dossiers partagés VirtualBox globaux (`scripts`, `evidence`) : temporaires, à supprimer en fin de lab.
- Aucun commit. Instantanés pris le 17/12/2026 après le contrôle : un instantané de DC-01 seul ne serait pas cohérent avec PC-01 (mot de passe du compte machine), d'où les deux ; une restauration doit se faire sur **les deux** machines.

## 6. Scripts

`scripts/New-M04-Dhcp.ps1` (modifie DC-01 et l'annuaire, relançable), `scripts/Join-M04-PC01.ps1` (modifie PC-01 ; avec `-Join`, joint ; `-JoinAccount`), `scripts/Test-M04-DiagnosticJointure.ps1` et `scripts/Test-M04-Verification.ps1` (lecture seule).
