# ============================================================================
#  Lanceur CDAM : menu des applis (applis.csv, meme dossier).
#
#  Pour chaque appli, le code vit dans un depot GitHub PRIVE. Ce lanceur :
#    1. lit le jeton GitHub du poste (lecture seule), saisi une seule fois et
#       garde HORS de tout depot : %USERPROFILE%\.cdam\jeton_github.txt ;
#    2. telecharge le lanceur propre de l'appli depuis son depot prive
#       (ex. lancer_scraper.bat), qui sait deja cloner ou mettre a jour son code
#       et preparer son environnement Python (uv) ;
#    3. le lance, avec le jeton fourni a git pour CETTE fenetre seulement
#       (variables GIT_CONFIG_*, rien n'est ecrit dans la configuration git).
#
#  Le jeton n'apparait jamais dans ce depot public, dans une adresse de depot,
#  ni dans un fichier de configuration git.
#
#  Usage : lancer.bat [id_appli] [--jeton]
# ============================================================================
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Args_)
$ErrorActionPreference = 'Stop'
# Windows PowerShell 5.1 : GitHub n'accepte que TLS 1.2+
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$Host.UI.RawUI.WindowTitle = 'CDAM'

$ici = Split-Path -Parent $MyInvocation.MyCommand.Path
$dossierJeton = Join-Path $env:USERPROFILE '.cdam'
$fichierJeton = Join-Path $dossierJeton 'jeton_github.txt'
$cache = Join-Path $env:LOCALAPPDATA 'CDAM\lanceurs'

function Lire-Jeton([switch]$Forcer) {
    if ($env:CDAM_JETON_GITHUB) { return $env:CDAM_JETON_GITHUB.Trim() }
    if (-not $Forcer -and (Test-Path $fichierJeton)) {
        $j = (Get-Content $fichierJeton -Raw).Trim()
        if ($j) { return $j }
    }
    Write-Host ''
    Write-Host ' Jeton GitHub de ce poste (lecture seule des depots prives CDAM).'
    Write-Host ' A saisir une seule fois : il est garde dans' $fichierJeton
    Write-Host ' (voir LISEZMOI du depot public pour le creer).'
    $s = Read-Host ' Coller le jeton puis Entree' -AsSecureString
    $j = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)).Trim()
    if (-not $j) { throw 'Aucun jeton saisi.' }
    New-Item -ItemType Directory -Force $dossierJeton | Out-Null
    Set-Content -Path $fichierJeton -Value $j -NoNewline -Encoding ascii
    return $j
}

function Telecharger-Lanceur($appli, $jeton) {
    # API GitHub " contents " en brut : marche pour un depot prive avec le jeton
    $chemin = ($appli.lanceur -replace '\\', '/')
    $url = "https://api.github.com/repos/$($appli.depot)/contents/$chemin`?ref=$($appli.branche)"
    $h = @{ Authorization = "Bearer $jeton"; Accept = 'application/vnd.github.raw' }
    New-Item -ItemType Directory -Force $cache | Out-Null
    $cible = Join-Path $cache ("$($appli.id)_" + (Split-Path $chemin -Leaf))
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $url -Headers $h -UserAgent 'cdam-lanceur' -OutFile $cible
    } catch {
        $code = $_.Exception.Response.StatusCode.value__
        if (Test-Path $cible) {
            Write-Host " GitHub injoignable ($code) : lanceur deja present utilise." -ForegroundColor Yellow
        } elseif ($code -eq 401 -or $code -eq 403 -or $code -eq 404) {
            throw "Acces refuse au depot $($appli.depot) ($code) : jeton expire, ou sans droit sur ce depot. Relancer avec --jeton."
        } else { throw }
    }
    # fins de ligne Windows pour cmd
    $t = [IO.File]::ReadAllText($cible) -replace "(?<!`r)`n", "`r`n"
    [IO.File]::WriteAllText($cible, $t)
    return $cible
}

function Lancer($appli, $jeton, $reste) {
    Write-Host ''
    Write-Host " >> $($appli.libelle)  ($($appli.depot))" -ForegroundColor Cyan
    $bat = Telecharger-Lanceur $appli $jeton
    # git authentifie pour cette fenetre et ses enfants seulement
    $b64 = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("x-access-token:$jeton"))
    $env:GIT_CONFIG_COUNT = '1'
    $env:GIT_CONFIG_KEY_0 = 'http.https://github.com/.extraheader'
    $env:GIT_CONFIG_VALUE_0 = "AUTHORIZATION: basic $b64"
    $env:GIT_TERMINAL_PROMPT = '0'
    $env:GCM_INTERACTIVE = 'never'
    & cmd.exe /c "`"$bat`" $reste"
    exit $LASTEXITCODE
}

$applis = Import-Csv -Path (Join-Path $ici 'applis.csv') -Delimiter ';'
$forcer = $Args_ -contains '--jeton'
# sans argument, PowerShell 5.1 fait passer un $null dans le pipeline : on l'ecarte
$autres = @($Args_ | Where-Object { $_ -and $_ -ne '--jeton' })
$jeton = Lire-Jeton -Forcer:$forcer

if ($autres.Count -gt 0) {
    $a = $applis | Where-Object { $_.id -eq $autres[0] } | Select-Object -First 1
    if (-not $a) { throw "Appli inconnue : $($autres[0]). Connues : $(($applis.id) -join ', ')" }
    Lancer $a $jeton (($autres | Select-Object -Skip 1) -join ' ')
}

Write-Host ''
Write-Host ' ======  Applis CDAM  ======' -ForegroundColor Cyan
for ($i = 0; $i -lt $applis.Count; $i++) {
    Write-Host ("  {0}. {1}" -f ($i + 1), $applis[$i].libelle)
}
Write-Host '  J. Changer le jeton GitHub'
Write-Host '  Q. Quitter'
$c = Read-Host ' Choix'
if ($c -match '^[Qq]$') { exit 0 }
if ($c -match '^[Jj]$') { Lire-Jeton -Forcer | Out-Null; Write-Host ' Jeton enregistre.'; exit 0 }
$n = 0
if (-not [int]::TryParse($c, [ref]$n) -or $n -lt 1 -or $n -gt $applis.Count) {
    throw "Choix invalide : $c"
}
Lancer $applis[$n - 1] $jeton ''
