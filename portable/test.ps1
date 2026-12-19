$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
$asm=[Reflection.Assembly]::LoadFile((Resolve-Path 'dist\Sadece Discord için GoodbyeDPI.exe').Path)
$type=$asm.GetType('Portable')
$ui=[Activator]::CreateInstance($type)
$w=$ui.win
if(!$w.FindName('version').IsEnabled){throw 'Profile link disabled'}
$flags=[Reflection.BindingFlags]'NonPublic,Instance'
$root=$w.Content
function Snapshot($name){
 $size=[System.Windows.Size]::new(392,452)
 $root.Measure($size);$root.Arrange([Windows.Rect]::new($size));$root.UpdateLayout()
 $bmp=[System.Windows.Media.Imaging.RenderTargetBitmap]::new(392,452,96,96,[System.Windows.Media.PixelFormats]::Pbgra32)
 $bmp.Render($root)
 $png=[Windows.Media.Imaging.PngBitmapEncoder]::new()
 $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
 $stream=[IO.File]::Create((Join-Path (Resolve-Path dist) "$name.png"))
 try{$png.Save($stream)}finally{$stream.Dispose()}
}
$ui.Access($false);$ui.Paint([bool[]]@(1,0,1,1));Snapshot 'red'
if($w.FindName('install').IsEnabled -or $w.FindName('remove').IsEnabled){throw 'buttons'}
$ui.Access($true);$ui.Paint([bool[]]@(1,1,1,1));Snapshot 'green'
if(!$w.FindName('install').IsEnabled -or !$w.FindName('remove').IsEnabled){throw 'buttons'}
$type.GetMethod('RunWorker',$flags).Invoke($ui,@('verify')) | Out-Null
'Worker verify OK'
if($env:LIVE_TEST -eq 'yes'){
$task=$type.GetMethod('ProbeAll',[Reflection.BindingFlags]'NonPublic,Static').Invoke($null,$null)
$task.GetAwaiter().GetResult()
}
