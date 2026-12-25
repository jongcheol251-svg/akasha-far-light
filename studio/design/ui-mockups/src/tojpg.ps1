# PNG to JPG for the repository
Add-Type -AssemblyName System.Drawing
$codec = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$opt = New-Object Drawing.Imaging.EncoderParameters 1
$opt.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), 91L
Get-ChildItem "$PSScriptRoot\..\*.png", "$PSScriptRoot\..\shots\*.png" | ForEach-Object {
  $image = [Drawing.Image]::FromFile($_.FullName)
  $image.Save([IO.Path]::ChangeExtension($_.FullName, '.jpg'), $codec, $opt)
  $image.Dispose()
}
