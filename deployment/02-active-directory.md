# 02 — Déploiement d'Active Directory (M02)

> Légende : ☐ prévu · ◐ fait, non prouvé (déclaré) · ☑ vérifié (preuve dans `evidence/`).
> Mots de passe : uniquement des valeurs **fictives de lab**, jamais réelles. Le mot de passe DSRM n'est **pas** consigné ici.
> Dernière mise à jour : 15/12/2026. Rapport (validé le 15/12/2026) : `reports/M02-rapport.md`. Plan d'adressage : `architecture/network-plan.md`.
> Les commandes ci-dessous sont celles proposées à l'auteur ; leur exécution est **déclarée** (la ligne exacte tapée n'a pas été relue). Le **résultat**, lui, est **vérifié** par les deux fichiers de preuve du 15/12/2026.

## Prérequis (acquis en M01)

| Élément | Statut |
|---|---|
| DC-01 : `10.20.0.10/24`, passerelle `10.20.0.1`, DNS `127.0.0.1` | ☑ (M01) |
| PC-01 : `10.20.0.50/24`, DNS `10.20.0.10` seul (`1.1.1.1` retiré) | ☑ (preuve du 15/12/2026) |
| Instantané VirtualBox de DC-01 **avant** la promotion | ☐ non confirmé, **non rattrapable** (la promotion est faite) |
| Instantané VirtualBox de DC-01 **après** M02 : `M02-apres-promotion_2026-12-15` | ☑ pris à chaud (`--live`) le 15/12/2026 par Claude, à la demande de l'utilisateur ; vu dans `VBoxManage snapshot … list` (VM `running`, aucun instantané avant) |

## Étapes

Toutes sur **DC-01 (le serveur, Server Core)**, en PowerShell.

1. ◐ **Installer le rôle AD DS et ses outils de gestion.**
   ```powershell
   Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
   ```
   Le nom `AD-Domain-Services` est l'identifiant technique de `Get-WindowsFeature`. `-IncludeManagementTools` ajoute le module PowerShell `ActiveDirectory` (pas de console graphique sur Server Core). Le rôle DNS est installé par l'étape 2.

2. ◐ **Créer la forêt `ad.novatech.test`** (promotion de DC-01, redémarrage automatique).
   ```powershell
   Install-ADDSForest -DomainName "ad.novatech.test" -DomainNetbiosName "NOVATECH" -InstallDns -SafeModeAdministratorPassword (Read-Host -AsSecureString "Mot de passe DSRM (fictif de lab)")
   ```
   - `-DomainNetbiosName "NOVATECH"` : sans lui, le nom court serait `AD` (première étiquette).
   - Le mot de passe DSRM (mode de restauration des services d'annuaire) est saisi masqué, jamais écrit dans la commande ni dans le dépôt. Il servira à la restauration en M07.
   - Après redémarrage : connexion en `NOVATECH\Administrator`.

3. ◐ **Ajouter le redirecteur DNS** vers FW-01.
   ```powershell
   Add-DnsServerForwarder -IPAddress 10.20.0.1
   ```
   Les noms internes sont résolus par DC-01 ; les noms externes sont transmis à FW-01. Choix de conception (l'autre option était `1.1.1.1`).

4. ☑ **Contrôle groupé de fin de phase** (règle n° 9) : script `scripts/Test-M02-Verification.ps1` (lecture seule), copié dans `C:\Temp` puis lancé sur chaque machine :
   ```powershell
   powershell -ExecutionPolicy Bypass -File C:\Temp\Test-M02-Verification.ps1 -Role DC   # sur DC-01
   powershell -ExecutionPolicy Bypass -File C:\Temp\Test-M02-Verification.ps1 -Role PC   # sur PC-01
   ```

## Résultats (15/12/2026)

| Contrôle | Résultat | Statut |
|---|---|---|
| Rôles `AD-Domain-Services` et `DNS` | `Installed` | ☑ |
| Services NTDS, DNS, Netlogon, Kdc | `Running` | ☑ |
| Domaine / NetBIOS / forêt | `ad.novatech.test` / `NOVATECH` / `ad.novatech.test` | ☑ |
| Niveaux fonctionnels | domaine `Windows2025Domain`, forêt `Windows2025Forest` | ☑ |
| Rôles FSMO, catalogue global | 5 rôles et catalogue global sur DC-01 (seul contrôleur) | ☑ |
| Partages `SYSVOL` et `NETLOGON` | présents | ☑ |
| Ports TCP 53 / 88 / 389 / 445 de DC-01 | ouverts, vus depuis DC-01 et depuis PC-01 | ☑ |
| DNS de DC-01 | carte `127.0.0.1` ; zone `ad.novatech.test` intégrée à AD ; redirecteur `10.20.0.1` | ☑ |
| Enregistrements SRV (`_ldap._tcp.dc._msdcs`, `_kerberos._tcp`, `_ldap._tcp`, `_gc._tcp`) | tous résolus vers `dc-01.ad.novatech.test`, depuis DC-01 et PC-01 | ☑ |
| Résolution de `dc-01.ad.novatech.test` | `10.20.0.10` | ☑ |
| Résolution de `microsoft.com` | 1 adresse, depuis DC-01 et PC-01 | ☑ (voir limite) |
| `dcdiag` (tests par défaut) | 24 tests passés, **2 échecs** : `DFSREvent`, `SystemLog` | ◐ voir ci-dessous |
| PC-01 | DNS `10.20.0.10` seul ; pings FW-01 / DC-01 / `8.8.8.8` | ☑ |

Bilan du script : DC-01 = 54 CONFORME, 5 INFO, 2 ECART ; PC-01 = 16 CONFORME, 7 INFO, 0 ECART.

### Écarts `dcdiag` (acceptés, non élucidés)

- `DFSREvent` et `SystemLog` échouent dès qu'un avertissement ou une erreur apparaît dans les dernières 24 h. Les événements `SystemLog` visibles dans la sortie datent de 16:25–16:27, au premier démarrage après la promotion (cache d'écriture du disque virtuel, DNS pas encore prêt, SPN WinRM, NTP du PDC, une erreur KDC `0xC0000007`). **Déduit** : reste de démarrage.
- Événements DFSR **6016** et **1202** : **déclarés** par l'auteur, texte et heure non vus.
- Journal System sans erreur ni avertissement sur 45 minutes : **déclaré**.
- Décision de l'auteur (15/12/2026) : laisser passer ces deux tests. Ce n'est **pas** une vérification. Piste : relancer le script après 24 h ; voir l'entrée n° 13 du journal « À comprendre ».

## Limites et reste à faire

- Redirecteur non isolé : si `10.20.0.1` ne répondait pas, DC-01 pourrait se rabattre sur les indications racine ; la résolution de `microsoft.com` ne prouve donc pas que FW-01 répond au DNS.
- `dcdiag` lancé sans `/v` ni `/test:dns` ; aucune capture ciblée (les sorties texte archivées font office de preuve).
- Source de temps du PDC non configurée (avertissement NTP) ; à traiter plus tard.
- RSAT : absents sur PC-01 au contrôle du 15/12/2026 (17:18), puis **installés** par `scripts/Install-Rsat.ps1` (3 capacités `Installed`, consoles `dsa.msc`, `dnsmgmt.msc`, `gpmc.msc` et module `ActiveDirectory` présents, vérifié dans `evidence/PC-01_install-rsat_2026-12-15_181232.txt`). Pas encore de test d'ouverture des consoles ni de connexion à DC-01.
- Aucun test d'ouverture de session ni de jointure : hors M02 (voir M04).
- Mot de passe DSRM : fictif, retenu par l'auteur hors du dépôt.

## Preuves

- `evidence/DC-01_verif-M02_2026-12-15_172019.txt`
- `evidence/PC-01_verif-M02_2026-12-15_171843.txt`
- `evidence/PC-01_install-rsat_2026-12-15_181218.txt` (avant) et `…_181232.txt` (après)
- Index : `evidence/INDEX.md`.
