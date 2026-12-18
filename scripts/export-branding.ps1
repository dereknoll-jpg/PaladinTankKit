param([switch]$RuntimeOnly)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$projectRoot = Split-Path -Parent $PSScriptRoot
$brandingRoot = Join-Path $projectRoot 'Branding'
$mediaRoot = Join-Path $projectRoot 'PaladinTankKit\Media'

function Resize-Art($source, [int]$size) {
    if ($source.Width -ne $source.Height) { throw 'Brand source must be square.' }
    $bitmap = [Drawing.Bitmap]::new($size,$size,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [Drawing.Graphics]::FromImage($bitmap)
    $attributes = [Drawing.Imaging.ImageAttributes]::new()
    try {
        $graphics.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceCopy
        $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $attributes.SetWrapMode([Drawing.Drawing2D.WrapMode]::TileFlipXY)
        $rect = [Drawing.Rectangle]::new(0,0,$size,$size)
        $graphics.DrawImage($source,$rect,0,0,$source.Width,$source.Height,[Drawing.GraphicsUnit]::Pixel,$attributes)
    } catch {
        $bitmap.Dispose()
        throw
    } finally {
        $attributes.Dispose()
        $graphics.Dispose()
    }
    return $bitmap
}

function Write-GameTexture($bitmap, [string]$path) {
    # Uncompressed BGRA32 with a top origin. Write both bytes of each dimension.
    $header = [byte[]]::new(18)
    $header[2]=2; $header[16]=32; $header[17]=0x28
    [BitConverter]::GetBytes([uint16]$bitmap.Width).CopyTo($header,12)
    [BitConverter]::GetBytes([uint16]$bitmap.Height).CopyTo($header,14)
    $writer = [IO.BinaryWriter]::new([IO.File]::Create($path))
    try {
        $writer.Write($header)
        for ($y=0; $y -lt $bitmap.Height; $y++) {
            for ($x=0; $x -lt $bitmap.Width; $x++) {
                $pixel = $bitmap.GetPixel($x,$y)
                $writer.Write([byte]$pixel.B); $writer.Write([byte]$pixel.G)
                $writer.Write([byte]$pixel.R); $writer.Write([byte]$pixel.A)
            }
        }
    } finally { $writer.Dispose() }
}

$brandingSource = [Drawing.Image]::FromFile((Join-Path $brandingRoot 'PaladinTankKit-Master.png'))
try {
    $addon = Resize-Art $brandingSource 256
    try { Write-GameTexture $addon (Join-Path $mediaRoot 'AddonIcon.tga') }
    finally { $addon.Dispose() }

    # Blend the emblem into the header by fading its dark painted surround.
    $badge = Resize-Art $brandingSource 128
    try {
        for ($y=0; $y -lt $badge.Height; $y++) {
            for ($x=0; $x -lt $badge.Width; $x++) {
                $pixel = $badge.GetPixel($x,$y)
                $warmth = [Math]::Max($pixel.R,$pixel.G)
                $coverage = [Math]::Max(0.0,[Math]::Min(1.0,($warmth - 26) / 116))
                $distance = [Math]::Sqrt((($x+.5)/64-1)* ( ($x+.5)/64-1) + (($y+.5)/64-1)* (($y+.5)/64-1))
                $fade = [Math]::Max(0.0,[Math]::Min(1.0,(1.04-$distance)/.17))
                $alpha = [int][Math]::Round($pixel.A * [Math]::Pow($coverage,.72) * $fade)
                $badge.SetPixel($x,$y,[Drawing.Color]::FromArgb($alpha,$pixel))
            }
        }
        Write-GameTexture $badge (Join-Path $mediaRoot 'SettingsBadge.tga')
    } finally { $badge.Dispose() }

    if (!$RuntimeOnly) {
        foreach ($size in @(400,128,64,32,24)) {
            $bitmap = Resize-Art $brandingSource $size
            try {
                $name = if ($size -eq 400) { 'PaladinTankKit-CurseForge-400.png' } else { 'PaladinTankKit-' + $size + '.png' }
                $bitmap.Save((Join-Path $brandingRoot $name),[Drawing.Imaging.ImageFormat]::Png)
            } finally { $bitmap.Dispose() }
        }
    }
} finally { $brandingSource.Dispose() }

$rescueSource = [Drawing.Image]::FromFile((Join-Path $brandingRoot 'RescueIcon-source.png'))
try {
    $rescue = Resize-Art $rescueSource 128
    try { Write-GameTexture $rescue (Join-Path $mediaRoot 'RescueIcon.tga') }
    finally { $rescue.Dispose() }
} finally { $rescueSource.Dispose() }

Write-Output 'Exported high-resolution AddOns and Divine Intervention textures.'
