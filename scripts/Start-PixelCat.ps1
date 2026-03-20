[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

$projectRoot = Split-Path -Parent $PSScriptRoot

Import-Module (Join-Path $projectRoot 'src\Config.psm1') -Force
Import-Module (Join-Path $projectRoot 'src\AssetLoader.psm1') -Force
Import-Module (Join-Path $projectRoot 'src\Animator.psm1') -Force
Import-Module (Join-Path $projectRoot 'src\Behavior.psm1') -Force
Import-Module (Join-Path $projectRoot 'src\Window.psm1') -Force

$config = Get-PixelCatConfig
$catRoot = Join-Path $projectRoot 'assets\cats\pixel-cat-v1'
$assetPack = Resolve-CatAssetPack -CatRoot $catRoot

$catWidth = [double]($assetPack.CanvasWidth * $config.Scale)
$catHeight = [double]($assetPack.CanvasHeight * $config.Scale)
$workArea = [System.Windows.SystemParameters]::WorkArea

$minX = [double]$workArea.Left
$maxX = [double]($workArea.Right - $catWidth)
$initialX = [double]($workArea.Right - $catWidth - 80)
$initialX = [Math]::Min($maxX, [Math]::Max($minX, $initialX))
$topY = [double]($workArea.Bottom - $catHeight - $config.BottomMargin - $config.VerticalOffset)

$ui = New-PixelCatWindow -Width $catWidth -Height $catHeight
$window = $ui.Window
$image = $ui.Image

$window.Left = $initialX
$window.Top = $topY

$animator = New-AnimationPlayer -States $assetPack.States -InitialState 'idle'
$behavior = New-BehaviorController -Config $config -InitialX $initialX -MinX $minX -MaxX $maxX

$image.Source = $animator.GetCurrentFrame()

$window.Add_MouseLeftButtonDown({
    $behavior.HandleClick()
})

$window.Add_SourceInitialized({
    $window.Topmost = $true
})

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds($config.TickMs)

$stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
$lastTickSeconds = 0.0

$timer.Add_Tick({
    $currentSeconds = $stopwatch.Elapsed.TotalSeconds
    $delta = $currentSeconds - $lastTickSeconds
    if ($delta -le 0) {
        return
    }

    if ($delta -gt 0.1) {
        $delta = 0.1
    }

    $lastTickSeconds = $currentSeconds

    $workAreaNow = [System.Windows.SystemParameters]::WorkArea
    $newMinX = [double]$workAreaNow.Left
    $newMaxX = [double]($workAreaNow.Right - $catWidth)
    $newTop = [double]($workAreaNow.Bottom - $catHeight - $config.BottomMargin - $config.VerticalOffset)

    $behavior.SetBounds($newMinX, $newMaxX)
    if ([Math]::Abs($window.Top - $newTop) -gt 0.01) {
        $window.Top = $newTop
    }

    $result = $behavior.Step($delta)
    if ($result.StateChanged) {
        $animator.SetState($result.State)
    }

    $frameChanged = $animator.Step($delta)
    $forceRefresh = $behavior.ConsumeVisualRefresh()

    if ($result.PositionChanged) {
        $window.Left = $result.X
    }

    if ($frameChanged -or $result.StateChanged -or $forceRefresh) {
        $image.Source = $animator.GetCurrentFrame()
    }
})

$window.Add_Closed({
    $timer.Stop()
})

$timer.Start()
$window.Show()
[void][System.Windows.Threading.Dispatcher]::Run()
