[CmdletBinding()]
param(
    [string]$Message,
    [switch]$Preview
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Invoke-ProjectGit {
    param([Parameter(Mandatory = $true, Position = 0)][string[]]$GitArguments)

    $result = @(& $script:GitExecutable -c "safe.directory=$script:RepositoryRoot" -c core.quotepath=false -c core.safecrlf=false -C $script:RepositoryRoot @GitArguments)
    if ($LASTEXITCODE -ne 0) {
        throw "Git a échoué : $($GitArguments -join ' ') (code $LASTEXITCODE)."
    }
    return $result
}

function Test-Site {
    Write-Host ''
    Write-Host 'Construction et vérification du site…'
    foreach ($name in @('build.mjs', 'check.mjs')) {
        & $script:NodeExecutable (Join-Path $PSScriptRoot $name) | ForEach-Object { Write-Host $_ }
        if ($LASTEXITCODE -ne 0) {
            throw "Le site contient une erreur ($name). Le détail est affiché au-dessus."
        }
    }
}

function Get-Distance {
    $counts = (((Invoke-ProjectGit @('rev-list', '--left-right', '--count', 'HEAD...refs/remotes/origin/main')) -join '').Trim()) -split '\s+'
    return [pscustomobject]@{ Ahead = [int]$counts[0]; Behind = [int]$counts[1] }
}

try {
    $script:GitExecutable = (Get-Command git.exe -ErrorAction Stop).Source
    $script:NodeExecutable = (Get-Command node.exe -ErrorAction Stop).Source
    $script:RepositoryRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
    $gitRoot = [IO.Path]::GetFullPath((Invoke-ProjectGit @('rev-parse', '--show-toplevel')) -join '')
    if (-not [string]::Equals($gitRoot.TrimEnd([char[]]'\/'), $script:RepositoryRoot.TrimEnd([char[]]'\/'), [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Le script doit rester dans le dossier scripts de la Gazette.'
    }

    foreach ($operation in @('MERGE_HEAD', 'CHERRY_PICK_HEAD', 'REVERT_HEAD', 'rebase-merge', 'rebase-apply')) {
        $operationPath = (Invoke-ProjectGit @('rev-parse', '--git-path', $operation)) -join ''
        if (-not [IO.Path]::IsPathRooted($operationPath)) {
            $operationPath = Join-Path $script:RepositoryRoot $operationPath
        }
        if (Test-Path -LiteralPath $operationPath) {
            throw 'Une opération Git est en cours. Terminez-la avant de publier.'
        }
    }
    $branch = (Invoke-ProjectGit @('symbolic-ref', '--quiet', '--short', 'HEAD')) -join ''
    if ($branch -ne 'main') {
        throw "Ce script publie la branche main. Branche actuelle : $branch."
    }
    $remote = (Invoke-ProjectGit @('remote', 'get-url', '--push', 'origin')) -join ''

    Write-Host ''
    Write-Host 'La Gazette de Valombre : publication' -ForegroundColor Cyan
    Write-Host "Dossier : $script:RepositoryRoot"
    Write-Host "Destination : $remote (main)"
    Write-Host ''
    $changes = @(Invoke-ProjectGit @('status', '--short', '--untracked-files=all'))
    if ($changes.Count -gt 0) {
        Write-Host 'Fichiers à publier :'
        $changes | ForEach-Object { Write-Host $_ }
    } else {
        Write-Host 'Aucun fichier modifié.'
    }

    Test-Site

    if ($Preview) {
        Write-Host ''
        Write-Host "Aperçu terminé. Rien n’a été commité ni envoyé." -ForegroundColor Cyan
        exit 0
    }

    Write-Host ''
    Write-Host 'Lecture de GitHub…'
    Invoke-ProjectGit @('fetch', '--quiet', 'origin', 'refs/heads/main:refs/remotes/origin/main') | ForEach-Object { Write-Host $_ }
    $distance = Get-Distance
    if ($distance.Behind -gt 0) {
        Write-Host "Nouveautés sur GitHub à récupérer : $($distance.Behind)"
        Invoke-ProjectGit @('log', '--oneline', '--max-count=10', 'HEAD..refs/remotes/origin/main') | ForEach-Object { Write-Host $_ }
    }
    if ($distance.Ahead -gt 0) {
        Write-Host "Commits locaux à envoyer : $($distance.Ahead)"
        Invoke-ProjectGit @('log', '--oneline', '--max-count=10', 'refs/remotes/origin/main..HEAD') | ForEach-Object { Write-Host $_ }
    }

    if ($changes.Count -eq 0 -and $distance.Ahead -eq 0) {
        if ($distance.Behind -gt 0) {
            Invoke-ProjectGit @('merge', '--ff-only', '--quiet', 'refs/remotes/origin/main') | ForEach-Object { Write-Host $_ }
            Write-Host 'Votre copie est à jour. Rien à envoyer.' -ForegroundColor Green
        } else {
            Write-Host 'Tout est déjà à jour sur GitHub.' -ForegroundColor Green
        }
        exit 0
    }

    if ($changes.Count -gt 0) {
        if ([string]::IsNullOrWhiteSpace($Message)) {
            $Message = Read-Host 'Message du commit (Entrée pour annuler)'
        }
        if ([string]::IsNullOrWhiteSpace($Message)) {
            Write-Host "Publication annulée. Rien n’a été commité ni envoyé."
            exit 0
        }
        $Message = $Message.Trim()
    }
    $answer = Read-Host 'Mettre la Gazette en ligne ? [o/N]'
    if ("$answer".Trim() -notmatch '^(o|oui)$') {
        Write-Host "Publication annulée. Rien n’a été commité ni envoyé."
        exit 0
    }

    if ($changes.Count -gt 0) {
        Invoke-ProjectGit @('add', '--all', '--', '.') | ForEach-Object { Write-Host $_ }
        if (@(Invoke-ProjectGit @('diff', '--cached', '--name-only')).Count -gt 0) {
            Invoke-ProjectGit @('commit', '--quiet', '-m', $Message) | ForEach-Object { Write-Host $_ }
        }
    }

    if ($distance.Behind -gt 0) {
        # Les parutions automatiques sont commitées sur GitHub : on replace le travail local après elles.
        Write-Host 'Récupération des parutions automatiques…'
        try {
            Invoke-ProjectGit @('rebase', '--quiet', 'refs/remotes/origin/main') | ForEach-Object { Write-Host $_ }
        } catch {
            Invoke-ProjectGit @('rebase', '--abort') | Out-Null
            throw "Un même texte a été modifié ici et sur GitHub. Votre commit est conservé en local, rien n’a été envoyé."
        }
        Test-Site
    }

    Invoke-ProjectGit @('push', '--quiet', 'origin', 'main:refs/heads/main') | ForEach-Object { Write-Host $_ }
    Write-Host ''
    Write-Host 'Envoyé. GitHub construit le site et le met en ligne.' -ForegroundColor Green
}
catch {
    Write-Host ''
    Write-Host "Publication arrêtée : $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'Vos fichiers et vos commits locaux sont conservés.'
    exit 1
}
