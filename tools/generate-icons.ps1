# Regenerate platform icons from the Gamebox master artwork.
Add-Type -AssemblyName System.Drawing
$projectRoot = Split-Path $PSScriptRoot -Parent
$master = [System.Drawing.Image]::FromFile((Join-Path $projectRoot 'assets/branding/gamebox-icon.png'))
$script:iconCount = 0
function Write-IconPng([string]$relativePath, [int]$size, [double]$scale = 1.0) {
    $bitmap = [System.Drawing.Bitmap]::new($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    try {
        $rounded = $relativePath -notlike 'ios/*' -and $relativePath -notlike '*maskable*'
        if ($rounded) {
            $graphics.Clear([System.Drawing.Color]::Transparent)
            $diameter = [single]($size * 0.44)
            $clip = [System.Drawing.Drawing2D.GraphicsPath]::new()
            $clip.AddArc(0, 0, $diameter, $diameter, 180, 90)
            $clip.AddArc(($size - $diameter), 0, $diameter, $diameter, 270, 90)
            $clip.AddArc(($size - $diameter), ($size - $diameter), $diameter, $diameter, 0, 90)
            $clip.AddArc(0, ($size - $diameter), $diameter, $diameter, 90, 90)
            $clip.CloseFigure()
            $graphics.SetClip($clip)
            $clip.Dispose()
        } else {
            $graphics.Clear([System.Drawing.Color]::FromArgb(16, 19, 33))
        }
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $edge = [int]($size * $scale)
        $offset = [int](($size - $edge) / 2)
        $graphics.DrawImage($master, $offset, $offset, $edge, $edge)
        $target = Join-Path $projectRoot $relativePath
        [System.IO.Directory]::CreateDirectory((Split-Path $target -Parent)) | Out-Null
        $bitmap.Save($target, [System.Drawing.Imaging.ImageFormat]::Png)
        $script:iconCount++
    } finally {
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}
try {
    $densities = @{mdpi=48; hdpi=72; xhdpi=96; xxhdpi=144; xxxhdpi=192}
    foreach ($density in $densities.Keys) {
        Write-IconPng "android/app/src/main/res/mipmap-$density/ic_launcher.png" $densities[$density]
    }
    foreach ($platform in @('ios', 'macos')) {
        $catalogPath = "$platform/Runner/Assets.xcassets/AppIcon.appiconset"
        $catalog = Get-Content (Join-Path $projectRoot "$catalogPath/Contents.json") -Raw | ConvertFrom-Json
        foreach ($item in $catalog.images | Sort-Object filename -Unique) {
            $size = [int]([double]($item.size.Split('x')[0]) * [double]($item.scale.TrimEnd('x')))
            Write-IconPng "$catalogPath/$($item.filename)" $size
        }
    }
    foreach ($size in @(192, 512)) {
        Write-IconPng "web/icons/Icon-$size.png" $size
        # Keep artwork within the safe circle of maskable launcher icons.
        Write-IconPng "web/icons/Icon-maskable-$size.png" $size 0.75
    }
    Write-IconPng 'web/favicon.png' 32
    # Windows supports PNG-compressed images inside a multi-resolution ICO.
    $sizes = @(16, 24, 32, 48, 64, 128, 256)
    $images = @()
    foreach ($size in $sizes) {
        $relative = "build/icon-generation/icon-$size.png"
        Write-IconPng $relative $size
        $images += ,([System.IO.File]::ReadAllBytes((Join-Path $projectRoot $relative)))
    }
    $stream = [System.IO.File]::Create((Join-Path $projectRoot 'windows/runner/resources/app_icon.ico'))
    $writer = [System.IO.BinaryWriter]::new($stream)
    try {
        $writer.Write([uint16]0); $writer.Write([uint16]1); $writer.Write([uint16]$sizes.Count)
        $offset = 6 + 16 * $sizes.Count
        for ($i = 0; $i -lt $sizes.Count; $i++) {
            $dimension = if ($sizes[$i] -eq 256) { 0 } else { $sizes[$i] }
            $writer.Write([byte]$dimension); $writer.Write([byte]$dimension)
            $writer.Write([byte]0); $writer.Write([byte]0)
            $writer.Write([uint16]1); $writer.Write([uint16]32)
            $writer.Write([uint32]$images[$i].Length); $writer.Write([uint32]$offset)
            $offset += $images[$i].Length
        }
        foreach ($bytes in $images) { $writer.Write([byte[]]$bytes) }
    } finally { $writer.Dispose() }
    Write-Output "Generated $script:iconCount PNG assets and the Windows multi-resolution icon."
} finally { $master.Dispose() }
