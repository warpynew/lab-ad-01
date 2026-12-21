# Test-M03-Verification.ps1 - Controle de fin de M03 (OU, utilisateurs, groupes), EN LECTURE SEULE.
# A lancer sur DC-01 (le serveur). Ne modifie rien dans l'annuaire.
# Compare l'annuaire a ce qui est attendu (CSV du lab + matrice des droits) et affiche CONFORME / ECART.
# Ecrit dans le dossier partage evidence : un rapport texte + 3 exports CSV (OU, utilisateurs, groupes).
# Les mots de passe ne sont ni lus ni ecrits. Fichier volontairement sans accents (PowerShell 5.1).
param(
    [string]$Dossier = $PSScriptRoot
)

$stamp = Get-Date -Format 'yyyy-MM-dd_HHmmss'
if (Test-Path '\\VBoxSvr\evidence') { $outDir = '\\VBoxSvr\evidence' } else { $outDir = (Get-Location).Path }
$machine = $env:COMPUTERNAME
Start-Transcript -Path (Join-Path $outDir "${machine}_verif-M03_$stamp.txt") | Out-Null

$base = "DC=ad,DC=novatech,DC=test"
$ouGroupes = "OU=Groupes,$base"
$services = "Direction", "RH", "Comptabilite", "Commercial", "Informatique"

foreach ($f in "M03-groupes.csv", "M03-appartenances-DL.csv", "M03-utilisateurs.csv") {
    if (-not (Test-Path (Join-Path $Dossier $f))) {
        Write-Host "ERREUR : fichier introuvable : $(Join-Path $Dossier $f)"
        Stop-Transcript | Out-Null
        exit 1
    }
}
$groupesAttendus = Import-Csv (Join-Path $Dossier "M03-groupes.csv") -Encoding UTF8
$liensDL = Import-Csv (Join-Path $Dossier "M03-appartenances-DL.csv") -Encoding UTF8
$utilisateurs = Import-Csv (Join-Path $Dossier "M03-utilisateurs.csv") -Encoding UTF8

# Liste des resultats : une ligne par controle.
$res = New-Object System.Collections.ArrayList
function Noter($section, $controle, $attendu, $constate, $ok) {
    $statut = if ($ok) { "CONFORME" } else { "ECART" }
    [void]$res.Add([pscustomobject]@{ Section = $section; Controle = $controle; Attendu = $attendu; Constate = $constate; Statut = $statut })
}

Write-Host "LAB-AD-01 / M03 - Verification (lecture seule) - machine $machine - $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

# 1) OU : les 5 OU de service + l'OU Groupes, protegees contre la suppression.
foreach ($nom in ($services + "Groupes")) {
    $dn = "OU=$nom,$base"
    $ou = Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$dn'" -Properties ProtectedFromAccidentalDeletion
    if ($ou) {
        Noter "OU" "OU $nom presente" "oui" "oui" $true
        Noter "OU" "OU $nom protegee contre la suppression" "True" "$($ou.ProtectedFromAccidentalDeletion)" ($ou.ProtectedFromAccidentalDeletion -eq $true)
    }
    else {
        Noter "OU" "OU $nom presente" "oui" "ABSENTE" $false
    }
}

# 2) Utilisateurs : existence, activation, OU reelle, UPN, changement de mot de passe, GG_ du service.
foreach ($u in $utilisateurs) {
    $id = $u.Identifiant
    $compte = Get-ADUser -Filter "SamAccountName -eq '$id'" -Properties UserPrincipalName, pwdLastSet, MemberOf
    if (-not $compte) {
        Noter "Utilisateurs" "$id existe" "oui" "ABSENT" $false
        continue
    }
    $ouAttendue = "OU=$($u.Service),$base"
    $parent = ($compte.DistinguishedName -split ',', 2)[1]
    Noter "Utilisateurs" "$id dans l'OU $($u.Service)" $ouAttendue $parent ($parent -eq $ouAttendue)
    Noter "Utilisateurs" "$id active" "True" "$($compte.Enabled)" ($compte.Enabled -eq $true)
    $upnAttendu = "$id@ad.novatech.test"
    Noter "Utilisateurs" "$id UPN" $upnAttendu "$($compte.UserPrincipalName)" ($compte.UserPrincipalName -eq $upnAttendu)
    # pwdLastSet = 0 signifie : mot de passe a changer a la premiere connexion (le mot de passe lui-meme n'est pas lu).
    Noter "Utilisateurs" "$id doit changer son mot de passe a la 1re connexion" "pwdLastSet = 0" "pwdLastSet = $($compte.pwdLastSet)" ($compte.pwdLastSet -eq 0)
    $ggDn = "CN=GG_$($u.Service),$ouGroupes"
    Noter "Utilisateurs" "$id membre de GG_$($u.Service)" "oui" $(if ($compte.MemberOf -contains $ggDn) { "oui" } else { "non" }) ($compte.MemberOf -contains $ggDn)
}

# Aucun compte en trop dans les OU de service.
foreach ($nom in $services) {
    $attendu = ($utilisateurs | Where-Object { $_.Service -eq $nom }).Count
    $present = (Get-ADUser -Filter * -SearchBase "OU=$nom,$base" -SearchScope OneLevel | Measure-Object).Count
    Noter "Utilisateurs" "Nombre de comptes dans l'OU $nom" "$attendu" "$present" ($attendu -eq $present)
}

# 3) Groupes : existence, etendue, categorie, OU, membres exacts.
foreach ($g in $groupesAttendus) {
    $groupe = Get-ADGroup -Filter "SamAccountName -eq '$($g.Nom)'"
    if (-not $groupe) {
        Noter "Groupes" "$($g.Nom) existe" "oui" "ABSENT" $false
        continue
    }
    Noter "Groupes" "$($g.Nom) etendue" $g.Etendue "$($groupe.GroupScope)" ("$($groupe.GroupScope)" -eq $g.Etendue)
    Noter "Groupes" "$($g.Nom) categorie" "Security" "$($groupe.GroupCategory)" ("$($groupe.GroupCategory)" -eq "Security")
    $parentG = ($groupe.DistinguishedName -split ',', 2)[1]
    Noter "Groupes" "$($g.Nom) dans l'OU Groupes" $ouGroupes $parentG ($parentG -eq $ouGroupes)

    # Membres attendus : utilisateurs du service pour un GG_, groupes du CSV des liens pour un DL_.
    if ($g.Nom -like "GG_*") {
        $service = $g.Nom.Substring(3)
        $attendus = @($utilisateurs | Where-Object { $_.Service -eq $service } | ForEach-Object { $_.Identifiant })
    }
    else {
        $attendus = @($liensDL | Where-Object { $_.GroupeDL -eq $g.Nom } | ForEach-Object { $_.MembreGG })
    }
    $reels = @(Get-ADGroupMember -Identity $groupe | ForEach-Object { $_.SamAccountName })
    $attStr = ($attendus | Sort-Object) -join ", "
    $reelStr = ($reels | Sort-Object) -join ", "
    Noter "Groupes" "$($g.Nom) membres" $attStr $reelStr ($attStr -eq $reelStr)
}

# Aucun groupe en trop dans l'OU Groupes.
$nbGroupes = (Get-ADGroup -Filter * -SearchBase $ouGroupes | Measure-Object).Count
Noter "Groupes" "Nombre de groupes dans l'OU Groupes" "$($groupesAttendus.Count)" "$nbGroupes" ($nbGroupes -eq $groupesAttendus.Count)

# Affichage : un tableau par section, puis le bilan.
foreach ($s in "OU", "Utilisateurs", "Groupes") {
    Write-Host ""
    Write-Host "=== $s ==="
    $res | Where-Object { $_.Section -eq $s } | Select-Object Controle, Attendu, Constate, Statut |
        Format-Table -AutoSize -Wrap | Out-String -Width 250 | Write-Host
}
$nbOk = ($res | Where-Object { $_.Statut -eq "CONFORME" } | Measure-Object).Count
$nbEcart = ($res | Where-Object { $_.Statut -eq "ECART" } | Measure-Object).Count
Write-Host ""
Write-Host "BILAN : $nbOk CONFORME, $nbEcart ECART (sur $($res.Count) controles)"

# 4) Exports demandes comme preuves (OU, utilisateurs, groupes) : CSV UTF-8, sans mot de passe.
Get-ADOrganizationalUnit -Filter * -Properties ProtectedFromAccidentalDeletion |
    Select-Object Name, DistinguishedName, ProtectedFromAccidentalDeletion | Sort-Object Name |
    Export-Csv -Path (Join-Path $outDir "${machine}_export-OU_$stamp.csv") -NoTypeInformation -Encoding UTF8
Get-ADUser -Filter * -SearchBase $base -Properties Department, Title, UserPrincipalName |
    Where-Object { $_.DistinguishedName -notlike '*CN=Users,*' } |
    Select-Object SamAccountName, Name, UserPrincipalName, Department, Title, Enabled, DistinguishedName | Sort-Object DistinguishedName |
    Export-Csv -Path (Join-Path $outDir "${machine}_export-utilisateurs_$stamp.csv") -NoTypeInformation -Encoding UTF8
Get-ADGroup -Filter * -SearchBase $ouGroupes | ForEach-Object {
    [pscustomobject]@{
        Nom = $_.Name; Etendue = $_.GroupScope; Categorie = $_.GroupCategory
        Membres = ((Get-ADGroupMember -Identity $_ | Sort-Object SamAccountName | ForEach-Object { $_.SamAccountName }) -join "; ")
    }
} | Sort-Object Nom | Export-Csv -Path (Join-Path $outDir "${machine}_export-groupes_$stamp.csv") -NoTypeInformation -Encoding UTF8
Write-Host "Exports ecrits dans : $outDir (export-OU, export-utilisateurs, export-groupes)"

Stop-Transcript | Out-Null
Write-Host "Rapport enregistre dans : $outDir (verif-M03_$stamp.txt)"
