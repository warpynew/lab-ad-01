# 01 — Préparation du réseau (CHG-001 / M01)

> Légende : ☐ prévu · ◐ fait, non prouvé (déclaré) · ☑ vérifié (preuve dans `evidence/` ou relevé de configuration).
> Mots de passe : uniquement des valeurs **fictives de lab**, jamais réelles.
> Dernière mise à jour : 28/11/2026. Synthèse et analyse : `reports/CHG-001-compte-rendu.md`. Plan d'adressage : `architecture/network-plan.md`.

## Prérequis

| Élément | Statut |
|---|---|
| VT-x actif, Hyper-V inactif | ☑ (contrôle du 23/11/2026) |
| GNS3 2.2.61, VirtualBox 7.2.20 installés | ☑ |
| Compatibilité GNS3 ↔ VirtualBox 7.2.20 | ☑ voir « Étape 0 » |
| Dossier de stockage des VM | ☑ décidé : VM dans le dossier VirtualBox par défaut de l'hôte ; ISO (copies de travail) sur un autre disque, hors dépôt git |

## Étape 0 — Test GNS3 ↔ VirtualBox

- Test tenté le 25/11/2026 via l'API du serveur GNS3 : bloqué par l'authentification HTTP (**non concluant**, ne pas lire le fichier de configuration du serveur : il contient des identifiants).
- Test fait en interface le 26/11/2026 : les 4 VM démarrent depuis GNS3 (**déclaré**), et leurs cartes passent en mode `Generic` (**vérifié** par `VBoxManage showvminfo`).
- **Résultat :** ☑ compatible. Le chemin de `VBoxManage.exe` dans les préférences GNS3 n'a pas été relu.

## Étapes

1. ☑ Les 4 VM existent dans VirtualBox. Noms réels : « Windows Server - DNS - DHCP - AD DS » = **DC-01**, « Windows server - Fichiers » = **FS-01**, « PC-01 » = **PC-01**, « Router Linux » = **FW-01** (nom trompeur : c'est OPNsense). Création sans l'installation automatique (« Skip Unattended Installation »).
2. ◐ Modèles « VirtualBox VM » dans GNS3 (« Allow GNS3 to use any configured VirtualBox adapter » cochée, « linked base VM » non cochée).
3. ☑ Projet GNS3 `lab-ad-01` : FW-01 e0 → NAT, FW-01 e1 → Switch1 port 0, DC-01 / FS-01 / PC-01 → ports 1 / 2 / 3. Câblage vérifié par lecture de la configuration (26/11/2026), pas par test de débranchement.
4. ☑ Systèmes installés : Windows Server 2025 (DC-01 en Server Core, FS-01), Windows 10 Enterprise 22H2 (PC-01), OPNsense 26.7 (FW-01, installé sur disque, ISO retirée du lecteur). Versions PowerShell cohérentes dans les fichiers de preuve (5.1.26100 pour les serveurs, 5.1.19041 pour PC-01).
5. ☑ **FW-01 (routeur OPNsense)** : WAN `em0` en DHCP, LAN `em1` = `10.20.0.1/24` (menu console vu le 26/11) ; LAGG, VLAN et IPv6 « WAN tracking » refusés ; **DHCP du LAN désactivé** (capture `PC-01_web-FW-01-kea-dhcpv4-lan-desactive_…png`).
6. ☑ **DC-01 (serveur, Server Core)** : renommé `DC-01`, IP `10.20.0.10/24`, passerelle `10.20.0.1`, DNS `127.0.0.1` (via `sconfig` options 2 et 8). Équivalent PowerShell :
   ```powershell
   New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 10.20.0.10 -PrefixLength 24 -DefaultGateway 10.20.0.1
   Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 127.0.0.1
   Rename-Computer -NewName DC-01 -Restart
   ```
   Preuve : `DC-01_connectivite-m01_2026-11-27_144902.txt`.
7. ☑ **FS-01 (serveur de fichiers)** : `10.20.0.20/24`, passerelle `10.20.0.1`, DNS `10.20.0.10`. Preuve : `FS-01_connectivite-m01_2026-11-27_145304.txt`.
8. ☑ **PC-01 (client)** : renommé `PC-01`, IP provisoire `10.20.0.50/24`, passerelle `10.20.0.1`, DNS `10.20.0.10`. Un DNS secondaire `1.1.1.1` est aussi configuré, **conservé volontairement** (choix de lab). Preuve : `PC-01_connectivite-m01_2026-11-27_234716.txt`.
9. ☑ **Pare-feu Windows** : ping entrant autorisé sur DC-01, FS-01 et PC-01 (choix de lab). Preuve indirecte : chaque machine répond aux pings des deux autres.
   ```powershell
   New-NetFirewallRule -DisplayName "Lab - ICMPv4 Echo In" -Protocol ICMPv4 -IcmpType 8 -Direction Inbound -Action Allow
   ```
10. ◐ **Transfert de fichiers (temporaire)** : dossiers partagés VirtualBox **globaux** `scripts` et `evidence`, Guest Additions installées dans DC-01, FS-01, PC-01 (niveau d'exécution relevé : 2, 2 et 3). Les fichiers de preuve écrits dans `evidence/` confirment que le partage `evidence` fonctionne. **À supprimer en fin de lab** (visibles aussi sur les VM hors lab).
11. ☑ **Vérifications** : script `scripts/Test-LabConnectivity.ps1` (lecture seule) lancé sur les 3 machines Windows :
    ```powershell
    powershell -ExecutionPolicy Bypass -File \\VBoxSvr\scripts\Test-LabConnectivity.ps1 -MyIP <IP> -Name <DC-01|FS-01|PC-01>
    ```
    Résultat : 12 pings sur 12 réussis entre les trois machines et vers `8.8.8.8` ; ports 53/88/389/445 de DC-01 fermés (attendu avant M02) ; DHCP client désactivé ; rôles DHCP / AD DS / DNS non installés ; `arp -a` cohérent (pas de conflit d'IP). Un seul écart : le DNS secondaire de PC-01.
12. ☑ **Isolation** : cartes des 4 VM en `Generic`, aucune carte host-only ; WAN de FW-01 `192.168.153.0/24` différent du réseau domestique `192.168.1.0/24`. Limite : l'origine exacte du réseau WAN (nœud NAT de GNS3) n'est pas établie.
13. ☑ Preuves archivées dans `evidence/` et indexées dans `evidence/INDEX.md`, sans secret.

## Reste à faire pour clore M01

- ◐ Ligne FW-01 de la matrice : **déduite**, sans preuve (pings OK depuis FW-01 déclarés le 26/11/2026, non archivés). Test direct possible : option 7 du menu console d'OPNsense.
- ☑ DNS secondaire `1.1.1.1` de PC-01 : conservé volontairement le 28/11/2026, **retiré le 15/12/2026** (déclaré, non revérifié). Redirecteur externe prévu sur DC-01 en M02.
- ☑ Fuseau horaire de DC-01 et FS-01 : changé vers Paris ; fichiers du 28/11/2026 à l'heure de l'hôte (le nom du fuseau n'est pas capturé).
- ☑ `architecture/topology.png` : capture GNS3 du 28/11/2026 (noms de nœuds GNS3 non renommés).

## Réponses aux questions CHG-001

Voir `reports/CHG-001-compte-rendu.md` §8 (validées par l'auteur le 28/11/2026).

## Rapport de mission (150–300 mots)

Voir `reports/CHG-001-compte-rendu.md` §10 (257 mots).
