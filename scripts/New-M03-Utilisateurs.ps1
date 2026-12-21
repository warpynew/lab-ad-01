# New-M03-Utilisateurs.ps1 - M03 etape 3 : cree les 15 utilisateurs de NovaTech Services depuis un CSV.
# A lancer sur DC-01 (le serveur). MODIFIE l'annuaire AD (cree des comptes), ne supprime rien.
# Relancable : un compte deja present est ignore (aucun doublon, mot de passe existant non modifie).
# Le mot de passe est demande a l'execution : mot de passe FICTIF de lab, jamais ecrit dans le depot.
# Le CSV est lu en UTF-8 ; ce script est volontairement sans accents (encodage PowerShell 5.1).
param(
    [string]$CsvPath = (Join-Path $PSScriptRoot 'M03-utilisateurs.csv')
)

# Enregistre toute la sortie dans le dossier partage evidence (lisible depuis l'hote).
$stamp = Get-Date -Format 'yyyy-MM-dd_HHmmss'
if (Test-Path '\\VBoxSvr\evidence') { $outDir = '\\VBoxSvr\evidence' } else { $outDir = (Get-Location).Path }
$fichier = Join-Path $outDir "$($env:COMPUTERNAME)_M03-creation-utilisateurs_$stamp.txt"
Start-Transcript -Path $fichier | Out-Null

$base = "DC=ad,DC=novatech,DC=test"
$domaine = "ad.novatech.test"

if (-not (Test-Path $CsvPath)) {
    Write-Host "ERREUR : CSV introuvable : $CsvPath"
    Stop-Transcript | Out-Null
    exit 1
}
$utilisateurs = Import-Csv -Path $CsvPath -Encoding UTF8
Write-Host "CSV lu : $($utilisateurs.Count) lignes ($CsvPath)"

$mdp = Read-Host "Mot de passe FICTIF de lab pour les nouveaux comptes" -AsSecureString

foreach ($u in $utilisateurs) {
    $ouDn = "OU=$($u.Service),$base"
    $nomAffiche = "$($u.Prenom) $($u.Nom)"

    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ouDn'")) {
        Write-Host "[ERREUR]  $($u.Identifiant) : OU introuvable ($ouDn)"
        continue
    }

    $existe = Get-ADUser -Filter "SamAccountName -eq '$($u.Identifiant)'"
    if ($existe) {
        Write-Host "[DEJA LA] $($u.Identifiant)"
    }
    else {
        New-ADUser -Name $nomAffiche `
            -GivenName $u.Prenom `
            -Surname $u.Nom `
            -DisplayName $nomAffiche `
            -SamAccountName $u.Identifiant `
            -UserPrincipalName "$($u.Identifiant)@$domaine" `
            -Title $u.Fonction `
            -Department $u.Service `
            -Path $ouDn `
            -AccountPassword $mdp `
            -ChangePasswordAtLogon $true `
            -Enabled $true
        Write-Host "[CREE]    $($u.Identifiant) -> $($u.Service)"
    }
}

Write-Host ""
Write-Host "Utilisateurs presents dans les OU de service :"
Get-ADUser -Filter * -SearchBase $base -Properties Department, Title, UserPrincipalName |
    Where-Object { $_.DistinguishedName -notlike '*CN=Users,*' } |
    Select-Object SamAccountName, UserPrincipalName, Department, Title, Enabled |
    Sort-Object Department, SamAccountName |
    Format-Table -AutoSize | Out-String -Width 220 | Write-Host

Stop-Transcript | Out-Null
Write-Host "Sortie enregistree dans : $fichier"
