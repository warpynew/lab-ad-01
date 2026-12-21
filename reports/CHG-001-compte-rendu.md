# CHG-001 — Compte rendu de conception et de préparation du réseau

> Statuts utilisés : **prévu** (pas fait) · **fait** (déclaré, sans preuve) · **vérifié** (preuve dans `evidence/` ou relevé de configuration). Aucun test non effectué n'est présenté comme réussi.
> Aucun secret : les mots de passe de lab, quand il y en aura, seront fictifs et signalés comme tels.
> Rédaction assistée par Claude à partir des preuves de `evidence/` ; les réponses du §8 reprennent `Sujets à comprendre/lab-ad-01/LAB-AD-01_M01_A-comprendre.md` et ont été relues et validées par l'auteur le 28/11/2026.

| Champ | Valeur |
|---|---|
| Ticket | CHG-001 — Préparation du réseau d'entreprise |
| Demandeur | Marc Lefèvre |
| Priorité | Haute |
| Date | Préparation du 25 au 27/11/2026 ; mise à jour le 28/11/2026 |
| Auteur | Technicien systèmes et réseaux junior (rédaction assistée par Claude) |
| Statut du ticket | **Terminé le 28/11/2026, avec réserves** (voir §9) |

---

## 1. Contexte et objectif

NovaTech Services (45 salariés) veut centraliser l'authentification avec Active Directory. Avant de déployer le contrôleur de domaine, ce ticket prépare un **réseau virtuel isolé** (GNS3 + VirtualBox) : un routeur/pare-feu FW-01, le futur contrôleur de domaine DC-01, un serveur de fichiers FS-01 et un poste client PC-01. Il fixe l'IP des serveurs, vérifie la connectivité et explique comment le client trouvera le futur DC. Un autre technicien doit pouvoir reconstruire la maquette à partir de ce document.

## 2. Topologie

```mermaid
flowchart TD
    NAT[Nœud NAT GNS3] --> FW[FW-01 : OPNsense<br/>WAN DHCP / LAN 10.20.0.1]
    FW --> SW[SW-01 : switch Ethernet GNS3<br/>LAN 10.20.0.0/24]
    SW --> DC[DC-01 : 10.20.0.10]
    SW --> FS[FS-01 : 10.20.0.20]
    SW --> PC[PC-01 : 10.20.0.50 provisoire]
```

| Lien | Extrémité A | Extrémité B |
|---|---|---|
| 1 | FW-01 — carte WAN (adaptateur 0) | NAT GNS3 |
| 2 | FW-01 — carte LAN (adaptateur 1) | Switch1 — port 0 |
| 3 | DC-01 | Switch1 — port 1 |
| 4 | FS-01 | Switch1 — port 2 |
| 5 | PC-01 | Switch1 — port 3 |

Statut : **vérifié** par lecture de la configuration du projet GNS3 et des cartes VirtualBox (26/11/2026) ; cartes des 4 VM en mode `Generic`, aucun adaptateur host-only. C'est une vérification de **configuration**, pas un test de câblage ; la connectivité réelle est prouvée au §5. Capture de la topologie GNS3 (28/11/2026) : `evidence/HOTE_gns3-topologie-lab-ad-01_2026-11-28_000922.png`, copiée en `architecture/topology.png`. Les noms des nœuds y sont ceux de GNS3 (`RouteurLinux` = FW-01, `WindowsServer-DNS-DHCP-ADDS-1` = DC-01, `Windowsserver-Fichiers-1` = FS-01).

![Topologie GNS3 du lab](../architecture/topology.png)

## 3. Plan d'adressage

| Machine | Rôle | Système | IP | Masque | Passerelle | DNS | Statut |
|---|---|---|---|---|---|---|---|
| FW-01 | Routeur / pare-feu | OPNsense 26.7 | LAN `10.20.0.1` ; WAN : DHCP (`192.168.153.131/24` relevé le 26/11) | /24 | — | — | **vérifié** (menu console le 26/11 ; l'IP répond aux pings de DC-01, FS-01 et PC-01) |
| DC-01 | Futur contrôleur de domaine | Windows Server 2025 (Server Core) | `10.20.0.10` | /24 | `10.20.0.1` | `127.0.0.1` | **vérifié** (`DC-01_connectivite-m01_…`) |
| FS-01 | Serveur de fichiers | Windows Server 2025 | `10.20.0.20` | /24 | `10.20.0.1` | `10.20.0.10` | **vérifié** (`FS-01_connectivite-m01_…`) |
| PC-01 | Poste client | Windows 10 Entreprise 22H2 | `10.20.0.50` (provisoire, avant DHCP) | /24 | `10.20.0.1` | `10.20.0.10` **et `1.1.1.1`** | **vérifié** ; DNS secondaire `1.1.1.1` **conservé volontairement** (choix de lab, voir §6) |

Domaine prévu : `ad.novatech.test`. Plage DHCP prévue : `10.20.0.100–199`, **non configurée** à ce stade. Service DHCP porté par DC-01 en M04. Les trois machines Windows sont en **statique** (DHCP client désactivé, vérifié).

## 4. Procédure de reconstruction

1. **ISO et VM (hôte)** : Windows Server 2025 Evaluation en-US pour DC-01 et FS-01, Windows 10 Enterprise Evaluation 22H2 fr-FR pour PC-01, OPNsense 26.7 pour FW-01. Créer les 4 VM dans VirtualBox (RAM : 4 Go DC-01, 4 Go FS-01, 4 Go PC-01, 2 Go FW-01 ; 1 carte réseau sauf FW-01 : 2). Choisir « Skip Unattended Installation » à la création (une installation automatique a déjà causé une erreur de chemin).
2. **Topologie GNS3** : ajouter les 4 VM comme modèles « VirtualBox VM » (case « Allow GNS3 to use any configured VirtualBox adapter » cochée, « linked base VM » non cochée). Projet `lab-ad-01` : FW-01 e0 → NAT, FW-01 e1 → Switch1 port 0, DC-01 / FS-01 / PC-01 → Switch1 ports 1 / 2 / 3. Attendu : les 4 VM démarrent depuis GNS3 et leurs cartes passent en `Generic`.
3. **FW-01 (routeur OPNsense)** : installer sur le disque, **éjecter l'ISO** (sinon retour au mode live et perte des réglages), assigner WAN = `em0` (DHCP), LAN = `em1` d'après les adresses MAC, régler le LAN en `10.20.0.1/24`. Répondre **non** à LAGG, VLAN et IPv6 « WAN tracking ». **DHCP du LAN désactivé** (Services > Kea DHCPv4 : « Enable DHCPv4 server » décoché). Attendu : voir la capture de l'interface web.
4. **DC-01 (serveur, Server Core)** : dans `sconfig`, option 2 (renommer en `DC-01`), option 8 (carte : `10.20.0.10`, masque `255.255.255.0`, passerelle `10.20.0.1`, DNS `127.0.0.1`).
5. **FS-01 (serveur de fichiers)** : renommer `FS-01`, IP `10.20.0.20/24`, passerelle `10.20.0.1`, DNS `10.20.0.10`.
6. **PC-01 (client)** : renommer `PC-01` (`Rename-Computer -NewName PC-01 -Restart`), IP provisoire `10.20.0.50/24`, passerelle `10.20.0.1`, DNS `10.20.0.10`.
7. **Pare-feu Windows (sur les trois machines Windows)** : autoriser le ping entrant (choix de lab, voir §6) :
   `New-NetFirewallRule -DisplayName "Lab - ICMPv4 Echo In" -Protocol ICMPv4 -IcmpType 8 -Direction Inbound -Action Allow`
   Attendu : chaque machine répond aux pings des autres (vérifié au §5.1).
8. **Transfert des scripts et des preuves (choix de lab temporaire)** : dossiers partagés VirtualBox `scripts` et `evidence` + Guest Additions dans les 3 VM Windows (voir §6).
9. **Vérification** : lancer sur chaque machine Windows
   `powershell -ExecutionPolicy Bypass -File \\VBoxSvr\scripts\Test-LabConnectivity.ps1 -MyIP <IP de la machine> -Name <DC-01|FS-01|PC-01>`
   (script en lecture seule, `scripts/Test-LabConnectivity.ps1`). Attendu : aucun `ECART` ; les lignes `PREVU` sont normales en M01. Ranger les fichiers dans `evidence/` et les indexer dans `evidence/INDEX.md`.
10. **Fuseau horaire des serveurs (DC-01 et FS-01)** : le fuseau d'origine était celui des États-Unis / Canada (heure environ 9 h en retard sur l'hôte). Changement : `Set-TimeZone -Id "Romance Standard Time"` (Paris). Vérification : `Get-TimeZone` et `Get-Date` doivent correspondre à l'heure de l'hôte. Statut : **fait et vérifié sur l'heure** : les fichiers du 28/11 (`DC-01_connectivite-m01_2026-11-28_002233.txt`, `FS-01_connectivite-m01_2026-11-28_003004.txt`) affichent une heure alignée sur l'hôte (00:22 et 00:30). Le nom du fuseau n'apparaît pas dans ces fichiers.

## 5. Vérifications

### 5.1 Matrice de connectivité

Légende : OK = test fait et réussi (2 réponses sur 2, `PingSucceeded=True`) ; non testé = pas de preuve.

| Depuis ↓ / Vers → | FW-01 `10.20.0.1` | DC-01 `10.20.0.10` | FS-01 `10.20.0.20` | PC-01 `10.20.0.50` | Internet `8.8.8.8` |
|---|:-:|:-:|:-:|:-:|:-:|
| FW-01 | — | déduit | déduit | déduit | déduit |
| DC-01 | OK | — | OK | OK | OK |
| FS-01 | OK | OK | — | OK | OK |
| PC-01 | OK | OK | OK | — | OK |

Source : les trois fichiers `*_connectivite-m01_2026-11-27_*.txt` (section 4 et `Test-NetConnection` détaillé) ; DC-01 et FS-01 relancés le 28/11/2026 (`*_2026-11-28_*.txt`) avec les mêmes résultats. Les `arp -a` des trois machines montrent la **même adresse MAC pour chaque IP** (FW-01 `…4f-87-ca`, DC-01 `…8b-6d-ae`, FS-01 `…8c-4c-22`, PC-01 `…de-5c-0d`) : pas de signe de conflit d'IP.
**La ligne FW-01 est « déduit », sans preuve** : aucune sortie de ping partant de FW-01 n'est archivée. L'auteur avait déclaré le 26/11/2026 des pings OK depuis FW-01 (cible exacte non précisée, rien vu par Claude). Raisonnement (validé par l'auteur) : les trois machines pinguent FW-01, qui leur répond, donc la liaison est bidirectionnelle sur le LAN ; et les trois machines acceptent le ping entrant (prouvé par les pings entre elles). Un test direct reste possible avec l'option 7 (Ping host) du menu console d'OPNsense.

### 5.2 Commandes de vérification

| Commande | Machine | Ce qu'elle prouve | Résultat | Statut |
|---|---|---|---|---|
| `ipconfig /all` | DC-01, FS-01, PC-01 | IP, masque, passerelle, DNS, DHCP désactivé | conforme au plan, sauf DNS secondaire `1.1.1.1` sur PC-01 | **vérifié** |
| `Get-NetIPConfiguration` | DC-01, FS-01, PC-01 | idem | idem | **vérifié** |
| `Get-DnsClientServerAddress` | DC-01, FS-01, PC-01 | DNS configuré | `127.0.0.1` / `10.20.0.10` / `10.20.0.10, 1.1.1.1` | **vérifié** |
| `Test-Connection` et `Test-NetConnection` (ping) | DC-01, FS-01, PC-01 | joignabilité IP des autres machines et d'Internet | 12 réponses sur 12 cibles testées | **vérifié** |
| `Test-NetConnection -Port 53, 88, 389, 445` vers `10.20.0.10` | FS-01, PC-01 | services DNS, Kerberos, LDAP, SMB non encore exposés | ports **fermés**, attendu avant M02 | **vérifié** (depuis ces deux machines) |
| `Get-WindowsFeature` (DHCP, AD DS, DNS) | DC-01, FS-01 | rôles non installés en M01 | non installés | **vérifié** |
| `arp -a` | DC-01, FS-01, PC-01 | MAC cohérentes, pas de conflit d'IP | cohérentes | **vérifié** |
| `Resolve-DnsName ad.novatech.test` | DC-01, FS-01, PC-01 | résolution du domaine | pas de réponse, attendu : rôle DNS absent | **prévu** (non testable en M01) |
| Interface web de FW-01 (DHCP du LAN) | FW-01, vue depuis PC-01 | DHCP LAN désactivé | « Enable DHCPv4 server » décoché | **vérifié** par capture ; origine PC-01 déclarée |

> Un ping réussi ne prouve pas qu'AD fonctionne (README §5). La résolution de **noms** et les enregistrements SRV ne sont pas testables à ce stade : le rôle DNS n'est pas installé sur DC-01.

## 6. Choix de lab et écarts assumés

| Choix | Raison | Risque / à reprendre en production |
|---|---|---|
| Ping entrant autorisé sur DC-01, FS-01, PC-01 | Faciliter les tests de connectivité | À ne pas ouvrir sans réfléchir hors lab ; limiter par profil et par source |
| DHCP désactivé sur FW-01 | Le DHCP est prévu sur DC-01 ; un seul serveur DHCP par LAN | En production : choisir l'emplacement du DHCP selon la taille (DC, serveur dédié, relais) |
| Accès Internet via le nœud NAT de GNS3 uniquement | Lab isolé du réseau domestique | Double NAT possible (GNS3 puis FW-01) |
| IPv6, LAGG et VLAN non utilisés | Un seul LAN IPv4 | À réétudier si le réseau se segmente |
| IP de PC-01 statique et provisoire | Le DHCP n'existe pas encore | Passera en DHCP en M04 |
| **DNS secondaire `1.1.1.1` sur PC-01** (relevé le 27/11/2026) | **Conservé volontairement** (décision de l'auteur, 28/11/2026) ; permet de résoudre les noms Internet tant que DC-01 n'a pas de DNS | Une fois AD en place, un DNS public en secours peut faire échouer la résolution de `ad.novatech.test` (réponse « inconnu » en cas d'indisponibilité de DC-01) et divulgue les noms internes. À réévaluer en M02/M04 (redirecteur sur DC-01) |
| Dossiers partagés VirtualBox **globaux** `scripts` et `evidence` + Guest Additions (temporaire) | Transférer scripts et preuves sans réseau hôte-VM | Les dossiers globaux apparaissent aussi sur les VM hors lab ; les Guest Additions modifient les VM. **À supprimer en fin de lab** |
| Profil réseau : PC-01 `Privé`, DC-01 et FS-01 `Public` | Valeurs par défaut de Windows | Après la jonction au domaine, le profil deviendra `Domaine` ; ne pas activer la découverte du réseau par réflexe |

## 7. Comment le client découvrira le futur contrôleur de domaine

Active Directory se repère par le **DNS**, pas par une adresse devinée. Quand DC-01 sera promu contrôleur de domaine, le DNS du domaine `ad.novatech.test` contiendra des enregistrements **SRV** (par exemple `_ldap._tcp.dc._msdcs.ad.novatech.test` et `_kerberos._tcp.ad.novatech.test`) qui donnent le nom et l'IP du DC, ainsi que les ports LDAP (389) et Kerberos (88).

PC-01 doit donc avoir pour DNS `10.20.0.10` (DC-01) : il interroge ce DNS, obtient `10.20.0.10`, puis contacte le DC. C'est pourquoi le DNS de PC-01 pointe déjà vers DC-01, et pourquoi un DNS public en secondaire, conservé ici par choix, est un risque à réévaluer en M02 (§6).

**État actuel :** en M01 les enregistrements SRV n'existent pas (rôles non installés, **vérifié** : « pas de réponse » aux requêtes). Seule la connectivité IP est prouvée ; la découverte du DC sera vérifiée en M02 (`nslookup`, `Resolve-DnsName`, `dcdiag`).

## 8. Réponses aux questions obligatoires

*Réponses relues et validées par l'auteur le 28/11/2026 (pistes d'étude dans `Sujets à comprendre/lab-ad-01/LAB-AD-01_M01_A-comprendre.md`).*

1. **Pourquoi fixer une IP sur un contrôleur de domaine ?** Les clients et les autres serveurs le trouvent par son adresse et par le DNS. Si l'IP changeait (DHCP), les enregistrements DNS et les configurations des clients deviendraient faux, et l'authentification casserait.
2. **Quelle différence entre IP, passerelle et DNS ?** L'IP identifie la machine sur le réseau. La passerelle est le routeur (ici `10.20.0.1`) vers lequel on envoie ce qui n'est pas dans le même réseau. Le DNS traduit les noms en adresses IP.
3. **Pourquoi Active Directory dépend-il de DNS ?** Le DNS publie les enregistrements SRV qui permettent aux clients de localiser les services du domaine (Kerberos, LDAP, contrôleur de domaine). Sans DNS, un client ne trouve pas son DC.
4. **Pourquoi isoler le DHCP du lab du réseau domestique ?** Un second serveur DHCP sur un même réseau distribue des adresses, passerelles et DNS concurrents à ceux de la box : conflits d'IP et appareils domestiques mal configurés. Le lab ne doit pas affecter l'extérieur.
5. **Quelle différence entre domaine, forêt et OU ?** Le **domaine** (`ad.novatech.test`) est une frontière d'administration et de sécurité. La **forêt** regroupe un ou plusieurs domaines partageant schéma et catalogue global. Une **OU** est un conteneur d'organisation dans un domaine, utile pour la délégation et les GPO.
6. **Pourquoi séparer le serveur de fichiers du DC ?** Le DC doit rester minimal et sûr : moins de surface d'attaque, moins de risques de panne, restauration plus simple. Les partages exposent des données utilisateurs et alourdissent le serveur.

## 9. Limites et points non vérifiés

- **Ligne FW-01 de la matrice** : **déduite**, non testée (aucun ping partant de FW-01).
- **DNS secondaire `1.1.1.1` sur PC-01** : conservé volontairement (choix assumé, §6) ; risque pour AD à réévaluer en M02/M04.
- **Fuseau horaire des serveurs** : DC-01 et FS-01 affichaient une heure environ 9 h en retard sur l'hôte (14:49 contre 23:49) ; le fuseau d'origine était américain / canadien. Changement **fait le 28/11/2026 et vérifié sur l'heure** : les fichiers relancés ce jour-là affichent une heure alignée sur l'hôte ; le nom du fuseau n'est pas capturé (`Get-TimeZone` absent du script). La synchronisation de l'heure est importante pour Kerberos (M02).
- **Résolution de noms (DNS)** et enregistrements SRV : non testés, rôle non installé (prévu en M02).
- **Ports de DC-01** : prouvés fermés depuis FS-01 et PC-01 seulement ; DC-01 ne se teste pas lui-même.
- **Test de câblage** : la topologie est vérifiée par la configuration, pas par un test de débrochage ; la capture GNS3 montre des liaisons actives (points verts), pas un test de connectivité ; ports du lien routeur ↔ switch et adresses IP non visibles sur l'image.
- **Origine de la capture du DHCP de FW-01** : PC-01, déclarée (barre d'adresse non visible). La capture ne prouve pas que le service est arrêté ni l'absence d'un autre serveur DHCP.
- **Isolation** : vérifiée par la configuration des cartes et la différence de sous-réseaux WAN (`192.168.153.0/24`) et domestique (`192.168.1.0/24`) ; l'origine exacte du réseau `192.168.153.0/24` (nœud NAT de GNS3) n'est pas établie.
- **Heure des fichiers de preuve** : l'heure du nom de fichier est celle de la VM ; celles de DC-01 et FS-01 ne sont pas à l'heure de l'hôte.

## 10. Rapport de mission (150–300 mots)

1. **Qu'ai-je réalisé ?** J'ai préparé le réseau isolé de NovaTech : quatre VM (FW-01, DC-01, FS-01, PC-01) câblées dans GNS3 autour d'un switch, dans le LAN `10.20.0.0/24`, avec adresses statiques, passerelle `10.20.0.1` et DNS `10.20.0.10` (`127.0.0.1` sur DC-01). Aucun rôle AD DS, DNS ni DHCP n'est encore installé.
2. **Pourquoi cette configuration ?** Les serveurs ont une IP fixe pour rester joignables à une adresse stable ; PC-01 est en statique provisoire jusqu'au DHCP de DC-01 (M04). Le DHCP de FW-01 est désactivé pour éviter deux serveurs sur un même LAN, et le seul lien externe est le nœud NAT de GNS3 branché sur FW-01.
3. **Comment ai-je vérifié ?** J'ai lancé un script PowerShell en lecture seule sur DC-01, FS-01 et PC-01 : nom, IP, conflit d'adresse, passerelle, DNS, DHCP, ping vers les autres machines et Internet, ports de DC-01 (fermés, comme attendu avant M02). Les sorties sont dans `evidence/`, avec une capture de l'interface de FW-01 montrant son DHCP désactivé. Les 12 pings testés entre les trois machines Windows et vers Internet réussissent.
4. **Quelles difficultés ?** ISO d'OPNsense restée dans le lecteur (retour au mode live), IP du DC posée par erreur sur le client, ping bloqué par le pare-feu Windows (règle ICMP ajoutée), erreur VirtualBox à la création de PC-01.
5. **Quelles limites ?** La ligne FW-01 de la matrice est déduite et non testée, la résolution DNS ne l'est pas (rôle absent), PC-01 garde volontairement un DNS secondaire `1.1.1.1` à réévaluer en M02, et le nom du fuseau horaire des serveurs n'est pas capturé (seule l'heure alignée l'est).

Nombre de mots : 257 (comptés sur les cinq réponses, numéros exclus).
