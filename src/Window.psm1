Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

function New-PixelCatWindow {
    param(
        [double]$Width,
        [double]$Height
    )

    $window = New-Object System.Windows.Window
    $window.Width = $Width
    $window.Height = $Height
    $window.WindowStyle = [System.Windows.WindowStyle]::None
    $window.ResizeMode = [System.Windows.ResizeMode]::NoResize
    $window.AllowsTransparency = $true
    $window.Background = [System.Windows.Media.Brushes]::Transparent
    $window.ShowInTaskbar = $false
    $window.Topmost = $true
    $window.ShowActivated = $false
    $window.Focusable = $false

    $image = New-Object System.Windows.Controls.Image
    $image.Width = $Width
    $image.Height = $Height
    $image.Stretch = [System.Windows.Media.Stretch]::Fill
    $image.SnapsToDevicePixels = $true
    $image.UseLayoutRounding = $true
    $image.HorizontalAlignment = [System.Windows.HorizontalAlignment]::Center
    $image.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
    [System.Windows.Media.RenderOptions]::SetBitmapScalingMode($image, [System.Windows.Media.BitmapScalingMode]::NearestNeighbor)

    $shadow = New-Object System.Windows.Shapes.Ellipse
    $shadow.Width = [Math]::Round($Width * 0.42)
    $shadow.Height = [Math]::Round($Height * 0.10)
    $shadow.Fill = New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.ColorConverter]::ConvertFromString('#000000'))
    $shadow.Fill.Opacity = 0.18
    $shadow.HorizontalAlignment = [System.Windows.HorizontalAlignment]::Center
    $shadow.VerticalAlignment = [System.Windows.VerticalAlignment]::Bottom
    $shadow.Margin = New-Object System.Windows.Thickness 0, 0, 0, ([Math]::Round($Height * 0.03))

    $root = New-Object System.Windows.Controls.Grid
    $root.Background = [System.Windows.Media.Brushes]::Transparent
    $root.Children.Add($shadow) | Out-Null
    $root.Children.Add($image) | Out-Null
    $window.Content = $root

    [pscustomobject]@{
        Window = $window
        Image = $image
    }
}

Export-ModuleMember -Function New-PixelCatWindow
