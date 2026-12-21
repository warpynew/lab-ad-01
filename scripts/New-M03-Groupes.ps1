# New-M03-Groupes.ps1 - M03 etape 4 : cree les 14 groupes de securite (5 GG_ + 9 DL_) et leurs appartenances.
# A lancer sur DC-01 (le serveur). MODIFIE l'annuaire AD (cree une OU "Groupes", des groupes, des appartenances).
# Ne supprime rien. Relancable : ce qui existe deja est ignore.
# Fichiers lus (meme dossier que le script) : M03-groupes.csv, M03-appartenances-DL.csv, M03-utilisateurs.csv
# Les utilisateurs vont dans le GG_ de leur service (colonne Service du CSV utilisateurs).
# Ce script est volontairement sans accents (encodage PowerShell 5.1) ; les CSV sont lus en UTF-8.
param(
    [string]$Dossier = $PSScriptRoot
)

# Enregistre toute la sortie dans le dossier partage evidence (lisible depuis l'hote).
$stamp = Get-Date -Format 'yyyy-MM-dd_HHmmss'
if (Test-Path '\\VBoxSvr\evidence') { $outDir = '\\VBoxSvr\evidence' } else { $outDir = (Get-Location).Path }
$fichier = Join-Path $outDir "$($env:COMPUTERNAME)_M03-creation-groupes_$stamp.txt"
Start-Transcript -Path $fichier | Out-Null

$base = "DC=ad,DC=novatech,DC=test"
$ouGroupes = "OU=Groupes,$base"

foreach ($f in "M03-groupes.csv", "M03-appartenances-DL.csv", "M03-utilisateurs.csv") {
    if (-not (Test-Path (Join-Path $Dossier $f))) {
        Write-Host "ERREUR : fichier introuvable : $(Join-Path $Dossier $f)"
        Stop-Transcript | Out-Null
        exit 1
    }
}
$groupes = Import-Csv -Path (Join-Path $Dossier "M03-groupes.csv") -Encoding UTF8
$liensDL = Import-Csv -Path (Join-Path $Dossier "M03-appartenances-DL.csv") -Encoding UTF8
$utilisateurs = Import-Csv -Path (Join-Path $Dossier "M03-utilisateurs.csv") -Encoding UTF8
Write-Host "CSV lus : $($groupes.Count) groupes, $($liensDL.Count) liens GG->DL, $($utilisateurs.Count) utilisateurs"

# 1) L'OU "Groupes" range tous les groupes (separee des OU de service).
Write-Host ""
Write-Host "--- OU Groupes ---"
if (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ouGroupes'") {
    Write-Host "[DEJA LA] OU Groupes"
}
else {
    New-ADOrganizationalUnit -Name "Groupes" -Path $base -ProtectedFromAccidentalDeletion $true
    Write-Host "[CREEE]   OU Groupes"
}

# 2) Creation des groupes.
Write-Host ""
Write-Host "--- Creation des groupes ---"
foreach ($g in $groupes) {
    $existe = Get-ADGroup -Filter "SamAccountName -eq '$($g.Nom)'"
    if ($existe) {
        Write-Host "[DEJA LA] $($g.Nom)"
    }
    else {
        New-ADGroup -Name $g.Nom `
            -SamAccountName $g.Nom `
            -GroupCategory Security `
            -GroupScope $g.Etendue `
            -Description $g.Description `
            -Path $ouGroupes
        Write-Host "[CREE]    $($g.Nom) ($($g.Etendue))"
    }
}

# 3) Utilisateurs -> GG_ de leur service.
Write-Host ""
Write-Host "--- Utilisateurs dans les groupes globaux ---"
foreach ($u in $utilisateurs) {
    $gg = "GG_$($u.Service)"
    $deja = Get-ADGroupMember -Identity $gg | Where-Object { $_.SamAccountName -eq $u.Identifiant }
    if ($deja) {
        Write-Host "[DEJA LA] $($u.Identifiant) dans $gg"
    }
    else {
        Add-ADGroupMember -Identity $gg -Members $u.Identifiant
        Write-Host "[AJOUTE]  $($u.Identifiant) dans $gg"
    }
}

# 4) GG_ -> DL_ (groupes globaux dans les groupes de domaine local).
Write-Host ""
Write-Host "--- Groupes globaux dans les groupes de domaine local ---"
foreach ($l in $liensDL) {
    $deja = Get-ADGroupMember -Identity $l.GroupeDL | Where-Object { $_.SamAccountName -eq $l.MembreGG }
    if ($deja) {
        Write-Host "[DEJA LA] $($l.MembreGG) dans $($l.GroupeDL)"
    }
    else {
        Add-ADGroupMember -Identity $l.GroupeDL -Members $l.MembreGG
        Write-Host "[AJOUTE]  $($l.MembreGG) dans $($l.GroupeDL)"
    }
}

# 5) Controle : etendue, categorie, OU et membres de chaque groupe.
Write-Host ""
Write-Host "Groupes presents dans l'OU Groupes :"
$resume = foreach ($g in (Get-ADGroup -Filter * -SearchBase $ouGroupes | Sort-Object Name)) {
    $membres = (Get-ADGroupMember -Identity $g | Sort-Object SamAccountName | ForEach-Object { $_.SamAccountName }) -join ", "
    [pscustomobject]@{
        Groupe    = $g.Name
        Etendue   = $g.GroupScope
        Categorie = $g.GroupCategory
        Membres   = $membres
    }
}
$resume | Format-Table -AutoSize -Wrap | Out-String -Width 250 | Write-Host

Stop-Transcript | Out-Null
Write-Host "Sortie enregistree dans : $fichier"
