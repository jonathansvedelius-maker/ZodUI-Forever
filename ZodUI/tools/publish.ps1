# Publishes ZodUI to the public repo, with a clean history of its own: the committed state of the
# private repo (git archive HEAD) goes into its folder, public-README.md becomes README.md, and it is committed
# under GitHub's no-reply address, so no private history or e-mail address goes public. Then it builds the zips
# (release.ps1) and makes a GitHub release with them.
#
#   .\ZodUI\tools\publish.ps1                 commit, push and release what is committed in the private repo
#   .\ZodUI\tools\publish.ps1 -NoRelease      commit and push only
#
# Only committed work is published: commit in ZodUI first. The zips are built from the files in the folder, so a
# release stops when those differ from the commit. Nothing is published before every test has passed: ZodUI's, then
# ZodUI_Ellesmere's, which also check what it counts on in the EllesmereUI installed here. They need node, and
# `npm ci` run once in ZodUI\tools.
# A folder of the public repo that is no longer in `$addons` is left as it is: remove it there by hand (git rm in
# public\<Repo>) before publishing, as was done for UndeadRoute when it was retired with ZodUI 0.77.0.

param(
    [string]$Repo = 'ZodUI-Forever',
    [switch]$NoRelease
)

# The folder that holds the ZodUI repo: two up from this script, in ZodUI\tools.
$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent

$ErrorActionPreference = 'Stop'
$addons = @('ZodUI')
# Optional addons released as zips of their own beside it (their source is already in ZodUI's folder):
# name -> its folder under $Root. Not part of the release tag.
$extras = [ordered]@{ '!!!ZodUILoad' = 'ZodUI\LoadTimer'; 'ZodUI_Ellesmere' = 'ZodUI\Ellesmere' }
$work = Join-Path $Root "public\$Repo"

# Whether a gh command succeeds; its error text is not an error here (PowerShell 5 stops on a native command's stderr).
function Succeeds([scriptblock]$cmd) {
    $old = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { & $cmd *> $null; return $LASTEXITCODE -eq 0 } catch { return $false } finally { $ErrorActionPreference = $old }
}

foreach ($name in $addons) {
    $changed = @(git -C (Join-Path $Root $name) status --porcelain)
    if ($LASTEXITCODE -ne 0) { throw "${name}: git could not tell whether everything is committed; nothing was published." }
    if ($changed.Count -gt 0 -and -not $NoRelease) {
        throw "${name}: commit or remove these first, nothing was published:`n$($changed -join "`n")"
    }
}
foreach ($tests in @('ZodUI\tools\run.js', 'ZodUI\Ellesmere\tools\run.js')) {
    Write-Host "testing: $tests"
    & node (Join-Path $Root $tests)
    if ($LASTEXITCODE -ne 0) { throw "$tests failed; nothing was published." }
}

$login = (gh api user --jq .login).Trim()
$id = (gh api user --jq .id).Trim()
$author = "$login"
$email = "$id+$login@users.noreply.github.com"

# The public repo, made the first time.
if (-not (Test-Path (Join-Path $work '.git'))) {
    if (-not (Succeeds { gh repo view "$login/$Repo" })) {
        gh repo create "$login/$Repo" --public --description "ZodUI: a companion suite for WoW Forever in one window (/zod), with Ashen Light and Halo looks for EllesmereUI" | Out-Null
    }
    New-Item -ItemType Directory -Force -Path $work | Out-Null
    git -C $work init -q -b main
    git -C $work remote add origin "https://github.com/$login/$Repo.git"
}
git -C $work config user.name $author
git -C $work config user.email $email

foreach ($name in $addons) {
    $src = Join-Path $Root $name
    if (git -C $src status --porcelain) { Write-Host "${name}: uncommitted changes are left out; only HEAD is published." -ForegroundColor Yellow }
    $dest = Join-Path $work $name
    if (Test-Path $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    $tar = Join-Path ([System.IO.Path]::GetTempPath()) "$name-$([guid]::NewGuid()).tar"
    git -C $src archive --format=tar -o $tar HEAD
    & (Join-Path $env:SystemRoot 'System32\tar.exe') -xf $tar -C $dest # Windows' own tar: Git's reads C: as a host
    if ($LASTEXITCODE -ne 0) { throw "${name}: could not unpack its files." }
    Remove-Item -LiteralPath $tar
    # Never publish quest data built from other addons.
    if (Test-Path (Join-Path $dest 'Generated.lua')) { throw "${name}: Generated.lua is committed; it must not be published." }
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'public-README.md') -Destination (Join-Path $work 'README.md') -Force
# The licence at the top of the repo too, where GitHub looks for it.
Copy-Item -LiteralPath (Join-Path $work 'ZodUI\LICENSE') -Destination (Join-Path $work 'LICENSE') -Force

$versions = foreach ($name in $addons) {
    $v = (Select-String -Path (Join-Path $Root "$name\$name.toc") -Pattern '^## Version:\s*(.+)$').Matches.Groups[1].Value.Trim()
    "$name $v"
}
$label = $versions -join ', '
git -C $work add -A
if (git -C $work status --porcelain) {
    git -C $work commit -q -m "$label"
    git -C $work push -q -u origin main
    Write-Host "pushed: $label" -ForegroundColor Green
} else {
    Write-Host "nothing changed since the last publish." -ForegroundColor Green
}

if ($NoRelease) { return }
$tag = ($versions -replace ' ', '-') -join '_'
if (Succeeds { gh release view $tag --repo "$login/$Repo" }) {
    Write-Host "release $tag already exists, no zips built: bump a version to make a new one." -ForegroundColor Yellow
    return
}
$global:LASTEXITCODE = 0 # the failed release check above left its code; release.ps1 sets 1 only when it fails
& (Join-Path $PSScriptRoot 'release.ps1') -Addon ($addons + @($extras.Keys))
if ($LASTEXITCODE -ne 0) { throw "the zips could not be built; no release made." }
$zips = @(foreach ($v in $versions) { Join-Path $Root ("releases\" + ($v -replace ' ', '-') + ".zip") })
$extraVersions = foreach ($name in $extras.Keys) {
    $v = (Select-String -LiteralPath (Join-Path (Join-Path $Root $extras[$name]) "$name.toc") -Pattern '^## Version:\s*(.+)$').Matches.Groups[1].Value.Trim()
    $zips += Join-Path $Root "releases\$name-$v.zip"
    "$name $v (optional)"
}
$notes = "Download the ZodUI zip and unpack it into ``World of Warcraft\_forever_\Interface\AddOns``. !!!ZodUILoad is optional: it times how long each addon loads, for /zod load. ZodUI_Ellesmere is optional too: four looks for EllesmereUI's unit frames, Ashen Light, Halo, Enamel and TWW (needs EllesmereUI; /zodeui). See the README for what else to install.`n`n" + (@($versions) + @($extraVersions) -join "`n")
gh release create $tag @zips --repo "$login/$Repo" --title $label --notes $notes --target main | Out-Null
Write-Host "released $tag" -ForegroundColor Green
