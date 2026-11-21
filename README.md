# LAB-AD-01 — Déploiement d'Active Directory en PME

> **Simulation professionnelle | Portfolio systèmes et réseaux**  
> **Entreprise fictive :** NovaTech Services | **Début du scénario :** 23 novembre 2026  
> **Niveau :** junior → intermédiaire | **Durée indicative :** 18–25 h  
> **Environnement :** GNS3 + Windows Server + client Windows | **Matériel :** PC hôte de 32 Go RAM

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
| FW-01 | Routeur Linux / OPNsense | 10.20.0.1 (LAN) | 2 Go |
| DC-01 | Windows Server 2025, AD DS, DNS, DHCP | 10.20.0.10/24 | 4 Go |
| FS-01 | Windows Server 2025, fichiers | 10.20.0.20/24 | 4 Go |
| PC-01 | Windows 10/11 Pro, joint au domaine | DHCP | 4 Go |
| GNS3 VM | Facultative selon l'intégration | Selon GNS3 | 2 Go |

**Budget indicatif :** 16 Go alloués, restant pour l'hôte : environ 16 Go. Mesurer la consommation réelle. Démarrer seulement DC-01 et PC-01, puis ajouter FS-01 et FW-01 selon les étapes.

- **Réseau LAN :** `10.20.0.0/24`
- **Passerelle :** `10.20.0.1`
- **Plage DHCP :** `10.20.0.100–10.20.0.199`
- **DNS des clients :** `10.20.0.10`
- **Nom de domaine de laboratoire :** `ad.novatech.test`
- Le laboratoire doit rester isolé du réseau domestique ; ne jamais exposer AD DS directement sur Internet.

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
- [ ] Installer/préparer les VM du laboratoire.
- [ ] Construire la topologie GNS3.
- [ ] Attribuer les adresses statiques et vérifier les routes.
- [ ] Vérifier l'isolation vis-à-vis du réseau domestique.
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
- [ ] Configurer DHCP et ses options utiles.
- [ ] Joindre PC-01 au domaine.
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
