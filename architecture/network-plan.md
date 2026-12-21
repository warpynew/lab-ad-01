# Plan réseau — LAB-AD-01 (CHG-001, M02)

> Statuts : **prévu** · **fait** (déclaré) · **vérifié** (preuve dans `evidence/` ou relevé de configuration).
> Dernière mise à jour : 15/12/2026. Les VM sont créées et configurées en M01 ; **depuis M02, DC-01 porte les rôles AD DS et DNS** (vérifié le 15/12/2026) ; le rôle DHCP n'est toujours pas installé (activé en M04).
> Les mots de passe de lab seront fictifs et notés comme tels dans `deployment/`.

## Topologie

```mermaid
flowchart TD
    NAT[Nœud NAT GNS3] --> FW[FW-01 OPNsense<br/>WAN: DHCP NAT / LAN: 10.20.0.1]
    FW --> SW[SW-01 : switch Ethernet GNS3]
    SW --> DC[DC-01 : 10.20.0.10]
    SW --> FS[FS-01 : 10.20.0.20]
    SW --> PC[PC-01 : 10.20.0.50 provisoire,<br/>puis DHCP 10.20.0.100-199 en M04]
```

Câblage GNS3 (vérifié par lecture de la configuration, 26/11/2026) : FW-01 e0 ↔ NAT ; FW-01 e1 ↔ Switch1 port 0 ; DC-01, FS-01, PC-01 ↔ Switch1 ports 1, 2, 3.

## Plan d'adressage

| Équipement | Interface | Adresse | Masque | Passerelle | DNS | Statut |
|---|---|---|---|---|---|---|
| FW-01 | LAN | 10.20.0.1 | /24 | – | – | **vérifié** (menu console le 26/11 ; répond aux pings des 3 machines) |
| FW-01 | WAN | DHCP (NAT GNS3), relevé `192.168.153.131/24` le 26/11 | – | – | – | **vérifié** (menu console) |
| DC-01 | Ethernet | 10.20.0.10 | /24 | 10.20.0.1 | 127.0.0.1 (resté tel quel après la promotion) ; redirecteur DNS `10.20.0.1` | **vérifié** (27/11 ; DNS et redirecteur le 15/12) |
| FS-01 | Ethernet | 10.20.0.20 | /24 | 10.20.0.1 | 10.20.0.10 | **vérifié** (27/11) |
| PC-01 | Ethernet | DHCP (M04) ; statique transitoire en CHG-001 : 10.20.0.50 | /24 | 10.20.0.1 | 10.20.0.10 **seul** (`1.1.1.1` retiré) | **vérifié** (IP le 27/11 ; DNS seul le 15/12) |

- Plage DHCP : `10.20.0.100–10.20.0.199` (service DHCP porté par DC-01, activé en M04 uniquement). **Non configurée** à ce stade.
- Adresses réservées : `.1` passerelle, `.10` DC-01, `.20` FS-01, `.50` PC-01 provisoire, `.2–.9` équipements réseau futurs.
- Le DHCP n'est **pas** activé sur FW-01 : **vérifié** par capture (Kea DHCPv4, « Enable DHCPv4 server » décoché). Un seul serveur DHCP par LAN.

## Domaine et DNS (M02)

| Élément | Valeur | Statut |
|---|---|---|
| Forêt / domaine | `ad.novatech.test` (un seul domaine, domaine racine de la forêt) | **vérifié** (15/12/2026) |
| Nom NetBIOS | `NOVATECH` | **vérifié** |
| Niveaux fonctionnels | domaine et forêt : Windows 2025 | **vérifié** |
| Contrôleur de domaine | DC-01 (`dc-01.ad.novatech.test`, `10.20.0.10`), unique, porte les 5 rôles FSMO et le catalogue global | **vérifié** |
| Zone DNS | `ad.novatech.test`, intégrée à AD | **vérifié** |
| Redirecteur DNS de DC-01 | `10.20.0.1` (FW-01) ; autre option écartée : `1.1.1.1` | **vérifié** (configuration) ; réponse de FW-01 au DNS **non isolée** |
| DNS des clients | `10.20.0.10` uniquement | **vérifié** sur PC-01 |

## Isolation (règles du lab)

- Câblage uniquement par liens GNS3 (ubridge), cartes des 4 VM en `Generic` : **vérifié**. Pas d'adaptateur host-only (`192.168.50.1` interdit, non utilisé).
- Seul FW-01 touche le nœud NAT ; DC-01, FS-01 et PC-01 n'ont qu'une carte, sur SW-01 : **vérifié** par la configuration.
- WAN de FW-01 (`192.168.153.0/24`) différent du réseau domestique (`192.168.1.0/24`) : **vérifié**.
- Aucune redirection de port entrante vers AD DS ; règle WAN par défaut = tout bloquer en entrée : **prévu**, règles du pare-feu non relues.
- Exception temporaire : dossiers partagés VirtualBox globaux `scripts` et `evidence` (canal hôte-VM, pas le réseau) ; à supprimer en fin de lab.

## Découverte du DC par le client

1. PC-01 reçoit (ou a en statique) le DNS `10.20.0.10`.
2. Il interroge les enregistrements SRV `_ldap._tcp.dc._msdcs.ad.novatech.test` et `_kerberos._tcp.ad.novatech.test`.
3. DNS répond avec le nom et l'IP de DC-01, puis le client contacte LDAP (389) et Kerberos (88) sur `10.20.0.10`.

En CHG-001 (M01), ces enregistrements n'existaient pas : seule la connectivité IP était vérifiée (requêtes SRV sans réponse, ports 53/88/389/445 de DC-01 fermés). **Depuis M02 (15/12/2026), ils existent** : les 4 SRV (`_ldap._tcp.dc._msdcs`, `_kerberos._tcp`, `_ldap._tcp`, `_gc._tcp`) se résolvent vers `dc-01.ad.novatech.test` depuis DC-01 et depuis PC-01, et les ports 53/88/389/445 de DC-01 sont ouverts (**vérifié**). L'ouverture de session et la jointure ne sont pas testées (M04).

## Allocation des ressources (VM VirtualBox dans GNS3)

Valeurs de conception ; **non relevées** sur les VM (statut : prévu).

| VM | RAM | vCPU | Disque | ISO |
|---|---:|---:|---:|---|
| DC-01 | 4 Go | 2 | 60 Go | Server 2025 EVAL en-US (26100.32230) |
| PC-01 | 4 Go | 2 | 50 Go | Windows 10 Enterprise EVAL 22H2 fr-FR |
| FS-01 | 4 Go | 2 | 60 Go | idem DC-01 |
| FW-01 | 2 Go | 1 | 10 Go | OPNsense 26.7 (installé sur disque, ISO retirée) |

Stockage : les VM restent dans le dossier VirtualBox par défaut de l'hôte ; seules les copies de travail des ISO sont sur un autre disque, hors dépôt git (**décidé**).

## Points ouverts

- Ping depuis FW-01 vers les autres machines : **déduit**, sans preuve archivée.
- DNS secondaire `1.1.1.1` de PC-01 : conservé volontairement le 28/11/2026, **retiré le 15/12/2026** (**vérifié** le 15/12/2026). Redirecteur externe mis sur DC-01 en M02 (`10.20.0.1`).
- M02 : `dcdiag` en échec sur `DFSREvent` et `SystemLog` (acceptés, non élucidés) ; voir `deployment/02-active-directory.md`.
- Source de temps du PDC (DC-01) non configurée. RSAT installés sur PC-01 le 15/12/2026 (**vérifié** : consoles et module présents) ; ouverture des consoles non testée.
- Fuseau horaire de DC-01 et FS-01 : changé vers Paris ; vérifié le 28/11/2026 sur l'heure affichée par le script (alignée sur l'hôte).
- Schéma : `architecture/topology.png` (capture GNS3 du 28/11/2026, noms de nœuds GNS3 non renommés).
