Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

function Get-UserSpriteCandidates {
    param(
        [string]$StateDirectory,
        [string[]]$ExpectedPaths
    )

    if (-not (Test-Path $StateDirectory)) {
        return @()
    }

    $expectedLeafNames = $ExpectedPaths | ForEach-Object { [System.IO.Path]::GetFileName($_) }
    $pngFiles = Get-ChildItem -Path $StateDirectory -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Extension -match '^\.png$' -or $_.Name -match '\.png\.png$' }

    $preferred = $pngFiles |
        Where-Object { $expectedLeafNames -notcontains $_.Name } |
        Sort-Object Name

    if ($preferred.Count -gt 0) {
        return @($preferred)
    }

    return @($pngFiles | Sort-Object Name)
}

function Sync-ExpectedFramesFromUserSprites {
    param(
        [string]$CatRoot,
        [string]$StateName,
        [object]$StateMeta
    )

    $expectedPaths = @($StateMeta.frames)
    $stateDirectory = Join-Path $CatRoot $StateName
    $candidates = Get-UserSpriteCandidates -StateDirectory $stateDirectory -ExpectedPaths $expectedPaths

    if ($candidates.Count -eq 0) {
        foreach ($expectedRelativePath in $expectedPaths) {
            $expectedAbsolutePath = Join-Path $CatRoot $expectedRelativePath
            if (-not (Test-Path $expectedAbsolutePath)) {
                throw "No user sprite found for state '$StateName' in $stateDirectory"
            }
        }
        return
    }

    $sourceForFrame1 = $candidates[0].FullName
    $sourceForFrame2 = if ($candidates.Count -ge 2) { $candidates[1].FullName } else { $candidates[0].FullName }
    $frameSources = @($sourceForFrame1, $sourceForFrame2)

    for ($i = 0; $i -lt $expectedPaths.Count; $i++) {
        $expectedAbsolutePath = Join-Path $CatRoot $expectedPaths[$i]
        $targetDirectory = Split-Path -Parent $expectedAbsolutePath
        if (-not (Test-Path $targetDirectory)) {
            New-Item -ItemType Directory -Path $targetDirectory -Force | Out-Null
        }

        $sourcePath = $frameSources[[Math]::Min($i, $frameSources.Count - 1)]
        if ([System.IO.Path]::GetFullPath($sourcePath) -eq [System.IO.Path]::GetFullPath($expectedAbsolutePath)) {
            continue
        }

        Copy-Item -Path $sourcePath -Destination $expectedAbsolutePath -Force
    }
}

function Ensure-UserCatFrames {
    param([string]$CatRoot)

    $metaPath = Join-Path $CatRoot 'meta.json'
    if (-not (Test-Path $metaPath)) {
        throw "meta.json not found at $metaPath"
    }

    $meta = Get-Content -Raw -Path $metaPath | ConvertFrom-Json

    foreach ($property in $meta.states.PSObject.Properties) {
        Sync-ExpectedFramesFromUserSprites -CatRoot $CatRoot -StateName $property.Name -StateMeta $property.Value
    }
}

function Resolve-CatAssetPack {
    param([string]$CatRoot)

    $metaPath = Join-Path $CatRoot 'meta.json'
    if (-not (Test-Path $metaPath)) {
        throw "meta.json not found at $metaPath"
    }

    Ensure-UserCatFrames -CatRoot $CatRoot

    $meta = Get-Content -Raw -Path $metaPath | ConvertFrom-Json
    $states = @{}

    foreach ($property in $meta.states.PSObject.Properties) {
        $stateName = $property.Name
        $stateMeta = $property.Value
        $frames = foreach ($frame in $stateMeta.frames) {
            $framePath = Join-Path $CatRoot $frame
            if (-not (Test-Path $framePath)) {
                throw "Frame not found: $framePath"
            }

            $bitmap = New-Object System.Windows.Media.Imaging.BitmapImage
            $bitmap.BeginInit()
            $bitmap.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
            $bitmap.UriSource = [Uri]::new($framePath)
            $bitmap.EndInit()
            $bitmap.Freeze()
            $bitmap
        }

        $states[$stateName] = [pscustomobject]@{
            Name = $stateName
            Frames = @($frames)
            Fps = [double]$stateMeta.fps
            Loop = [bool]$stateMeta.loop
        }
    }

    [pscustomobject]@{
        Name = [string]$meta.name
        CanvasWidth = [int]$meta.canvas.width
        CanvasHeight = [int]$meta.canvas.height
        AnchorType = [string]$meta.anchor.type
        States = $states
    }
}

Export-ModuleMember -Function Resolve-CatAssetPack, Ensure-UserCatFrames
