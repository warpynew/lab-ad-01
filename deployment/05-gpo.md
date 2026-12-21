# 05 — Déployer des GPO (M05)

> Légende : ☐ prévu · ◐ fait, non prouvé (déclaré) · ☑ vérifié (preuve dans `evidence/`).
> Mots de passe : aucun écrit dans le dépôt. Les mots de passe des tests d'effet sont générés en mémoire ; celui de `troux` (changé à sa première ouverture de session) n'est pas consigné.
> Dernière mise à jour : 18/12/2026. Rapport (validé le 18/12/2026) : `reports/M05-rapport.md`. Aucun instantané VirtualBox après M04 (décision du 16/12/2026 : inutile pour M03 ; l'état de référence reste `M04-apres-jointure_2026-12-17`).

## 1. Décisions (de l'auteur, sauf mention)

- **PC-01 reste dans `Computers`** (17/12/2026) : GPO liées au domaine ou aux OU d'utilisateurs ; une GPO « ordinateur » liée au domaine est limitée par un filtrage de sécurité sur un groupe d'ordinateurs.
- **Verrouillage de session** : écran de veille protégé par mot de passe après **600 s** (10 min, proposé par Claude, non contesté), GPO de configuration **utilisateur** liée aux 5 OU de services. `NOVATECH\Administrator` (dans `CN=Users`) n'est pas concerné.
- **Mots de passe par PSO** (et non par la `Default Domain Policy`) : longueur **9** (et non 12), complexité, verrouillage **5 échecs / 15 min**, cible = les 5 groupes `GG_` ; `Administrator` hors cible. Politique du domaine **inchangée** (7 car., seuil 0).
- **Administrateurs locaux** : groupe restreint = `Administrateur` + `NOVATECH\Domain Admins` + `sanchez` ; PC-01 seule machine concernée (filtrage sur `GC_Postes`).

## 2. Objets créés

| Objet | Nature | Détail | Statut |
|---|---|---|---|
| `GPO-U-Verrouillage-Session` | GPO (utilisateur seulement) | 4 valeurs : `ScreenSaveActive=1`, `ScreenSaveTimeOut=600`, `ScreenSaverIsSecure=1`, `SCRNSAVE.EXE=scrnsave.scr` ; liée à Direction, RH, Comptabilite, Commercial, Informatique | ☑ créée et liée (17/12) ; ☑ reçue par `troux` ; ◐ verrouillage réel après 600 s **déclaré** |
| `PSO-Utilisateurs-Services` | PSO | précédence 10, longueur 9, complexité, historique 24, âge 1–42 j, seuil 5, blocage et fenêtre 15 min ; cibles `GG_Direction`, `GG_RH`, `GG_Comptabilite`, `GG_Commercial`, `GG_Informatique` | ☑ créée, relue, politique effective vue (`troux`, `cmoreau`, `ngirard` = PSO ; `Administrator` = aucune) |
| `GC_Postes` | groupe global de sécurité (OU `Groupes`) | contient `PC-01$` seul | ☑ |
| `GPO-C-AdminsLocaux-PC-01` | GPO (ordinateur seulement), liée au domaine | `GptTmpl.inf` : `*S-1-5-32-544__Members = *<SID domaine>-512,Administrateur,sanchez` ; filtrage : `GC_Postes` = appliquer, `Authenticated Users` = lecture ; extension déclarée, version 1 (AD = `GPT.INI`) | ☑ créée ; ☑ reçue par PC-01 |

## 3. Étapes et preuves

1. ☑ **État « avant »** (17/12) : `Test-M05-EtatAvant.ps1` sur DC-01 et PC-01 (2 GPO par défaut, aucune PSO, verrouillage 0, groupe local = 3 membres).
2. ☑ **GPO de verrouillage** (17/12, 19:18) : `New-M05-GPO-Verrouillage.ps1` (simulation puis réel) ; contrôle `Test-M05-Verif-Verrouillage.ps1` en session `troux` : 5 CONFORME, 0 ECART.
3. ☑ **Contrôle des risques avant lancement** (18/12) : `Test-M05-Risques-AvantLancement.ps1` : PC-01 11 CONFORME, DC-01 16 CONFORME, 0 RISQUE (les 3 membres du groupe local seraient conservés).
4. ☑ **PSO** (18/12, 10:58) : `New-M05-PSO-MotDePasse.ps1` (simulation puis réel) ; `Test-M05-Verif-PSO.ps1` : 17 CONFORME, 0 ECART.
5. ☑ **GPO administrateurs locaux** (18/12, 10:59) : `New-M05-GPO-AdminsLocaux.ps1` (un premier `-DryRun` lancé par erreur sur PC-01 a été refusé par le garde-fou) ; contrôle DC : 10 CONFORME ; après redémarrage de PC-01 (**déclaré**) et `gpupdate /force`, contrôle PC : 5 CONFORME, 0 ECART.
6. ☑ **Tests d'effet** (18/12) : `Test-M05-Intrus-AdminsLocaux.ps1` (intrus retiré en ~6 s, 3 membres conservés, nettoyage fait) ; `Test-M05-Effet-PSO.ps1` (8 caractères refusé, 9 accepté, verrouillage à l'échec n°5, déblocage, nettoyage fait).
7. ☑ **Contrôle groupé et relevé « après »** (18/12, 11:41) : `Test-M05-Verification.ps1` : inventaire des GPO et des liens, PSO 17 CONFORME, rapports `Get-GPOReport` écrits, `gpresult /h` « après ». **Deux sous-contrôles (admins locaux DC et PC) ont échoué** à cause d'une erreur du script groupé (corrigée) ; résultats équivalents vus plus tôt (étape 5).

## 4. Comparaison avant / après (vue)

| Élément | Avant (17/12) | Après (18/12) |
|---|---|---|
| GPO dans le domaine | 2 (par défaut) | 4 |
| PSO | aucune | 1 |
| Groupes d'ordinateurs | `Domain Computers` | + `GC_Postes` |
| Dossiers `Policies` (SYSVOL) | 2 | 4 |
| Politique de mot de passe du domaine | 7 car., complexité, seuil 0 | **inchangée** |
| Groupe local Administrateurs de PC-01 | 3 membres | **mêmes 3 membres** (imposés) |
| Droits locaux (`secedit`) de PC-01 | relevés | identiques |
| Verrouillage de la session `Administrator` | non défini | non défini (attendu : compte hors des 5 OU) |

## 5. Limites et reste à faire

- **Verrouillage réel après 600 s : déclaré**, non vu ; reçu par un seul compte (`troux`), les 14 autres comptes de M03 non testés.
- **Imposition de la liste d'administrateurs** testée au `gpupdate /force` (~6 s) ; actualisation périodique et redémarrage non testés ; noms locaux résolus par PC-01 (testé en simulation puis en réel pour les 3 membres).
- **PSO** : blocage de 15 minutes non testé (déblocage manuel) ; les mots de passe existants de 7 caractères restent valables jusqu'à leur prochain changement.
- Rapports `Get-GPOReport` et `gpresult /h` : fichiers écrits, **contenu lu seulement en extraction de texte** (HTML pas ouvert dans un navigateur). Le relevé texte « après » n'affiche pas le nom de la GPO d'administrateurs (filtre du script) ; le HTML la montre comme GPO gagnante pour le groupe restreint Administrateurs.
- PC-01 reste dans `Computers` ; `FS-01` n'est pas joint (donc non concerné).
- Écarts hérités : les 2 écarts `dcdiag` de M02 non élucidés ; DC-01 sans source de temps externe.
- Dossiers partagés VirtualBox globaux (`scripts`, `evidence`) : temporaires, à supprimer en fin de lab. Aucun commit.

## 6. Scripts

**Modifient l'annuaire / SYSVOL (relançables, `-DryRun`)** : `New-M05-GPO-Verrouillage.ps1`, `New-M05-PSO-MotDePasse.ps1`, `New-M05-GPO-AdminsLocaux.ps1`. **Modifient temporairement puis nettoient** : `Test-M05-Intrus-AdminsLocaux.ps1` (PC-01), `Test-M05-Effet-PSO.ps1` (DC-01). **Lecture seule** : `Test-M05-EtatAvant.ps1` (`-Label avant|apres`), `Test-M05-Risques-AvantLancement.ps1`, `Test-M05-Verif-Verrouillage.ps1`, `Test-M05-Verif-PSO.ps1`, `Test-M05-Verif-AdminsLocaux.ps1`, `Test-M05-Verification.ps1` (enchaîne les contrôles).
