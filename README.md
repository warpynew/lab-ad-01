# LAB-AD-01 — Déploiement d'Active Directory en PME

> **Simulation professionnelle | Portfolio systèmes et réseaux**  
> **Entreprise fictive :** NovaTech Services | **Début du scénario :** 23 novembre 2026  
> **Niveau :** junior → intermédiaire | **Durée indicative :** 18–25 h  
> **Environnement :** GNS3 Desktop + Oracle VirtualBox + Windows Server 2025 + Windows 10 Pro | **Matériel :** Windows 11 hôte, 32 Go de RAM

## 1. Ordre de mission

**De :** Marc Lefèvre, Responsable informatique  
**À :** Technicien systèmes et réseaux junior  
**Objet :** Modernisation de l'infrastructure informatique

> Bonjour,
>
> NovaTech Services compte 45 salariés. Chaque ordinateur possède actuellement ses propres comptes locaux, la gestion des droits est manuelle et il n'existe aucune politique de sécurité centralisée. Nous voulons mettre en place un domaine Active Directory afin de centraliser l'authentification, simplifier l'administration des postes et contrôler l'accès aux ressources.
>
> Votre mission consiste à réaliser une maquette représentative de cette architecture, puis à remettre une documentation permettant à un autre administrateur de la reproduire, la maintenir et la dépanner.

### Difficultés observées

| ID | Problème | Conséquence |
|---|---|---|
| INC-001 | Comptes locaux sur chaque poste | Administration chronophage |
| INC-002 | Aucun annuaire central | Gestion dispersée des identités |
| INC-003 | Partages sans séparation des services | Risque de divulgation |
| INC-004 | Politiques de sécurité hétérogènes | Risques de compromission |
| INC-005 | Configuration manuelle des postes | Erreurs et lenteur |
| INC-006 | Absence de procédure de restauration testée | Risque de perte de service |

## 2. Architecture cible

```mermaid
flowchart TD
    NAT[Accès Internet via NAT GNS3] --> FW[FW-01 : routeur / pare-feu]
    FW --> SW[SW-01 : LAN 10.20.0.0/24]
    SW --> DC[DC-01 : AD DS + DNS + DHCP]
    SW --> FS[FS-01 : serveur de fichiers]
    SW --> PC[PC-01 : Windows client]
```

| Équipement | Système / rôle | Adresse | RAM indicative |
|---|---|---|---:|
| FW-01 | Routeur Linux (VirtualBox), OPNsense en option | 10.20.0.1 (LAN) | 2 Go |
| DC-01 | Windows Server 2025, AD DS, DNS, DHCP | 10.20.0.10/24 | 4 Go |
| FS-01 | Windows Server 2025, fichiers | 10.20.0.20/24 | 4 Go |
| PC-01 | Windows 10 Pro 22H2, joint au domaine (VirtualBox) | DHCP | 4 Go |
| GNS3 VM | Non requise pour le LAN initial ; optionnelle pour les appliances/NAT GNS3 | Selon GNS3 | 2 Go |

**Budget indicatif :** DC-01 (4 Go) + FS-01 (4 Go) + PC-01 (4 Go) + FW-01 (2 Go) = **14 Go** de RAM allouée, hors GNS3 VM. Avec une GNS3 VM facultative à 2 Go : **16 Go**. Préserver de la mémoire pour Windows hôte, VirtualBox et GNS3. Démarrer DC-01 et PC-01 en priorité, puis ajouter FS-01 et FW-01 selon les étapes.

- **Réseau LAN :** `10.20.0.0/24`
- **Passerelle :** `10.20.0.1`
- **Plage DHCP :** `10.20.0.100–10.20.0.199`
- **DNS des clients :** `10.20.0.10`
- **Nom de domaine de laboratoire :** `ad.novatech.test`
- Le laboratoire doit rester isolé du réseau domestique ; ne jamais exposer AD DS directement sur Internet.

## 2.1. Plateforme d'exécution : GNS3 Desktop + VirtualBox

**Hôte :** Windows 11 (32 Go RAM). **Hyperviseur unique pour ce lab :** Oracle VirtualBox. Les équipements Windows et FW-01 sont des VM VirtualBox ; SW-01 est le commutateur Ethernet intégré à GNS3 Desktop. VMware n'est pas nécessaire.

### Préparer les VM

| VM | vCPU de départ | RAM | Disque virtuel dynamique | Adaptateurs réseau |
|---|---:|---:|---:|---|
| DC-01 | 2 | 4 Go | 60 Go | 1 interface LAN GNS3 |
| FS-01 | 2 | 4 Go | 60 Go (ajouter un disque de données si nécessaire) | 1 interface LAN GNS3 |
| PC-01 | 2 | 4 Go | 50 Go | 1 interface LAN GNS3 |
| FW-01 | 1–2 | 2 Go | 16 Go | 2 interfaces : WAN + LAN |

Ces valeurs sont des **points de départ**, non des performances garanties. Utiliser des disques à allocation dynamique, garder de l'espace libre sur l'hôte et mesurer l'utilisation réelle de RAM/CPU/disque. Prévoir les licences ou versions d'évaluation appropriées pour les OS Windows.

### Intégration à GNS3

1. Installer Oracle VirtualBox et GNS3 Desktop ; vérifier que les VM démarrent individuellement dans VirtualBox.
2. Dans GNS3 : **Edit → Preferences → VirtualBox → VirtualBox VMs → New**, sélectionner chaque VM existante.
3. Vérifier les adaptateurs disponibles dans les propriétés des nœuds et connecter les interfaces **LAN** au switch **SW-01**. GNS3 gère les connexions de topologie, VirtualBox les paramètres matériels.
4. Éviter les connexions **Bridged** au LAN domestique ; ne pas raccorder le DHCP du laboratoire à un réseau réel.
5. Tester d'abord **DC-01 ↔ PC-01** sur le même commutateur, sans WAN ; ajouter FS-01, puis FW-01.
6. Documenter dans `architecture/network-plan.md` le nom de chaque adaptateur, le réseau associé, l'adresse MAC et l'adresse IP observée.

### Réseau isolé et accès Internet

**Phase initiale, sans Internet :** SW-01 relie DC-01, FS-01 et PC-01 dans un LAN virtuel fermé (`10.20.0.0/24`). DC-01 a `10.20.0.10/24` et utilise son DNS `10.20.0.10` ; FS-01 utilise `10.20.0.20/24`, DNS `10.20.0.10` ; PC-01 reçoit son IP par le DHCP de DC-01. **Laisser la passerelle vide** tant que FW-01 n'est pas en service. Le DHCP de DC-01 doit être le **seul serveur DHCP** du LAN.

**Phase WAN (optionnelle) :** ajouter FW-01 avec une carte LAN `10.20.0.1/24` vers SW-01 et une carte WAN vers un réseau NAT dédié ; activer routage/NAT et filtrage sur FW-01, puis annoncer `10.20.0.1` comme passerelle DHCP. Les clients AD conservent exclusivement `10.20.0.10` comme DNS. Ne jamais exposer les ports du contrôleur de domaine au réseau domestique ou à Internet. Le nœud NAT propre à GNS3 peut nécessiter la GNS3 VM / un serveur approprié : ne pas confondre **NAT VirtualBox** et **nœud NAT GNS3**.

**Tests de validation :** de PC-01, contrôler `ipconfig /all`, `ping 10.20.0.10`, `nslookup ad.novatech.test 10.20.0.10` après déploiement du DNS, puis tester séparément l'accès externe **uniquement** si FW-01 a été ajouté.

### Précaution Windows 10 en 2026

Utiliser **Windows 10 Pro 22H2**, et non l'édition Home (qui ne peut pas rejoindre un domaine AD). Le support standard de Windows 10 a pris fin le **14 octobre 2025**. Pour ce lab en 2026, garder PC-01 **isolé**, éviter toute navigation ou utilisation quotidienne depuis cette VM et ne l'exposer au réseau extérieur que ponctuellement, sous contrôle, avec les mises à jour de sécurité applicables (programme ESU si éligible). Ce choix est adapté à une maquette pédagogique, **pas** à une recommandation de déploiement de nouveaux postes professionnels.

**Références :** [GNS3, intégration VirtualBox](https://docs.gns3.com/docs/emulators/which-emulators-should-i-use) · [GNS3, nœud NAT](https://docs.gns3.com/docs/using-gns3/advanced/the-nat-node) · [Microsoft, fin de support Windows 10](https://support.microsoft.com/en-us/windows/deployment/updates-lifecycle/windows-10-support-has-ended-on-october-14-2025).

## 3. Cahier des charges

| Exigence | Critère de réussite |
|---|---|
| E-01 | Topologie GNS3 documentée et connectivité fonctionnelle |
| E-02 | Domaine AD opérationnel et résolution DNS correcte |
| E-03 | OU, utilisateurs et groupes organisés par métier |
| E-04 | Un poste Windows joint au domaine et connexion vérifiée |
| E-05 | GPO appliquées et vérifiées sur le bon périmètre |
| E-06 | Accès aux partages selon une matrice des droits |
| E-07 | Incidents résolus avec preuves de diagnostic |
| E-08 | Procédure de sauvegarde/restauration documentée et test contrôlé |

## 4. Missions (checklist)

### M01 — Concevoir et préparer le réseau (2–3 h)
- [ ] Installer/préparer les VM VirtualBox (Windows Server 2025, Windows 10 Pro 22H2, routeur Linux).
- [ ] Construire la topologie dans GNS3 Desktop et intégrer les VM par **Edit → Preferences → VirtualBox → VirtualBox VMs**.
- [ ] Attribuer les adresses statiques et vérifier les routes.
- [ ] Vérifier l'isolation vis-à-vis du réseau domestique, sans pont réseau vers le LAN physique.
- [ ] Documenter les interfaces, IP, masques et passerelles.

**Preuves :** schéma, plan IP, résultats `ipconfig /all`, `ping`, `Test-NetConnection`.

### M02 — Déployer Active Directory (3–4 h)
- [ ] Préparer Windows Server et l'adresse IP statique.
- [ ] Installer AD DS et DNS.
- [ ] Créer la forêt `ad.novatech.test`.
- [ ] Vérifier la présence des enregistrements DNS SRV.
- [ ] Contrôler l'état du contrôleur de domaine.

**Preuves :** `dcdiag`, requêtes DNS, rôles installés, captures ciblées.

### M03 — Organiser les identités (2–3 h)
- [ ] Définir une convention de nommage.
- [ ] Créer les OU Direction, RH, Comptabilité, Commercial, Informatique.
- [ ] Créer 15 utilisateurs représentatifs des 45 salariés.
- [ ] Créer les groupes de sécurité nécessaires.
- [ ] Rédiger une matrice utilisateurs/groupes/ressources.

**Preuves :** export des OU, utilisateurs et groupes ; matrice des droits.

### M04 — Intégrer le poste client (2 h)
- [ ] Configurer DHCP et ses options utiles ; vérifier qu'aucun DHCP VirtualBox/routeur ne répond sur le LAN AD.
- [ ] Joindre PC-01 (**Windows 10 Pro**) au domaine.
- [ ] Ouvrir une session avec un compte AD.
- [ ] Vérifier le compte et le domaine effectivement utilisés.
- [ ] Vérifier les configurations IP/DNS reçues.

**Preuves :** `ipconfig /all`, `whoami /all`, état d'appartenance au domaine.

### M05 — Déployer des GPO (3–4 h)
- [ ] Définir les règles de verrouillage de session.
- [ ] Configurer les politiques de mot de passe au niveau approprié.
- [ ] Restreindre les privilèges locaux.
- [ ] Appliquer les GPO à des OU ou groupes ciblés.
- [ ] Vérifier les stratégies réellement appliquées et leur héritage.

**Preuves :** `gpresult /h`, tests avant/après, rapports GPO.

### M06 — Configurer les partages (2–3 h)
- [ ] Préparer FS-01.
- [ ] Créer les espaces `RH`, `Compta`, `Commun`.
- [ ] Définir les groupes autorisés à chaque espace.
- [ ] Configurer permissions de partage et NTFS.
- [ ] Vérifier les accès autorisés **et** les refus d'accès.

**Preuves :** matrice d'accès, captures des ACL, tests avec plusieurs identités.

### M07 — Traiter les incidents et restaurer (3–4 h)
- [ ] Résoudre une panne de résolution DNS.
- [ ] Diagnostiquer une GPO non appliquée.
- [ ] Résoudre un problème de permissions sur FS-01.
- [ ] Définir et réaliser une sauvegarde adaptée d'AD DS.
- [ ] Vérifier une restauration contrôlée sans détruire le laboratoire principal.

**Preuves :** journaux, hypothèses, cause racine, correction, validation.

### M08 — Recette et publication (2 h)
- [ ] Réaliser un test de bout en bout (création utilisateur → connexion → partage).
- [ ] Vérifier les contrôles de sécurité.
- [ ] Rassembler les preuves.
- [ ] Rédiger le rapport professionnel final.
- [ ] Préparer les fichiers du portfolio en retirant tous secrets et identifiants réels.

## 5. Premier ticket à traiter — CHG-001

**Objet :** Préparation du réseau d'entreprise  
**Priorité :** Haute  
**Demandeur :** Marc Lefèvre

> Avant de déployer le contrôleur de domaine, préparez un réseau virtuel isolé, installez DC-01 et PC-01, configurez l'IP du serveur, vérifiez la connectivité et expliquez comment le client découvrira le futur contrôleur de domaine. Un autre technicien doit pouvoir reconstruire la maquette à partir de votre documentation.

### Questions obligatoires
1. Pourquoi fixer une IP sur un contrôleur de domaine ?
2. Quelle différence entre IP, passerelle et DNS ?
3. Pourquoi Active Directory dépend-il de DNS ?
4. Pourquoi isoler le DHCP du lab du réseau domestique ?
5. Quelle différence entre domaine, forêt et OU ?
6. Pourquoi séparer le serveur de fichiers du DC ?

### Commandes de vérification initiales
```powershell
ipconfig /all
ping 10.20.0.10
Test-NetConnection 10.20.0.10
Get-NetIPConfiguration
Get-DnsClientServerAddress
```

> Un ping réussi ne prouve pas qu'AD fonctionne. Ajouter les vérifications DNS, Kerberos, LDAP et GPO au fur et à mesure.

## 6. Tickets d'incident

| Ticket | Signalement | Domaine de diagnostic |
|---|---|---|
| INC-101 | « Je ne peux plus me connecter au domaine. » | DNS, authentification, réseau |
| INC-102 | « La stratégie de sécurité ne s'applique pas à mon PC. » | GPO, OU, héritage |
| INC-103 | « Un comptable accède aux documents RH. » | Groupes, ACL, NTFS |
| INC-104 | « Le compte d'un ancien salarié fonctionne encore. » | Cycle de vie des identités |
| INC-105 | « Le serveur DNS ne répond plus. » | Service DNS, réseau, journaux |
| INC-106 | « Nous devons restaurer un objet supprimé. » | Sauvegarde et restauration |

Pour chaque ticket : **symptôme → impact → hypothèses → commandes/observations → cause racine → correction → tests de validation → prévention**.

## 7. Rapport professionnel obligatoire

Après **chaque mission**, rédiger **150–300 mots** répondant à :
1. Qu'ai-je réalisé ?
2. Pourquoi ai-je choisi cette configuration ?
3. Comment ai-je vérifié le résultat ?
4. Quelles erreurs ou difficultés ai-je rencontrées ?
5. Quelles limites subsistent ?

**Plan du rapport final :**
1. Synthèse exécutive
2. Contexte et exigences
3. Architecture et adressage
4. Choix techniques et justification
5. Déploiement AD DS, DNS et DHCP
6. Comptes, groupes et GPO
7. Sécurisation des partages
8. Tests de recette (attendus vs observés)
9. Incidents et restauration
10. Risques résiduels et conclusion

**Règle :** ne jamais présenter un test non effectué comme réussi.

## 8. Évaluation /20

| Critère | Points |
|---|---:|
| Architecture et réseau | 3 |
| AD DS, DNS, DHCP et authentification | 4 |
| Comptes, groupes et OU | 3 |
| GPO et permissions | 3 |
| Diagnostic et résolution | 3 |
| Rapport, preuves et justifications | 4 |
| **Total** | **20** |

## 9. Organisation proposée du dépôt

```text
LAB-AD-01/
├── README.md
├── architecture/
│   ├── topology.png
│   └── network-plan.md
├── deployment/
│   ├── 01-network.md
│   ├── 02-active-directory.md
│   ├── 03-users-groups.md
│   ├── 04-domain-join.md
│   └── 05-gpo.md
├── scripts/
├── incidents/
├── evidence/
└── reports/
    └── LAB-AD-01-final.pdf
```

## 10. Documentation officielle

- [GNS3 : documentation](https://docs.gns3.com/)
- [Microsoft : installation d'AD DS](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/deploy/)
- [Microsoft : DNS et AD DS](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/dns-and-ad-ds)
- [Microsoft : DHCP](https://learn.microsoft.com/en-us/windows-server/networking/technologies/dhcp/)
- [Microsoft Evaluation Center](https://www.microsoft.com/en-us/evalcenter/)

**Départ du laboratoire :** exécuter **CHG-001** et produire le compte rendu de conception/réseau avant de déployer AD DS.
