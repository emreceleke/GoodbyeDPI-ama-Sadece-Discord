$ErrorActionPreference='Stop'
Push-Location (Join-Path $PSScriptRoot '..')
try{
 $title='Sadece Discord için GoodbyeDPI'
 $fx="$env:windir\Microsoft.NET\Framework64\v4.0.30319"
 $csc=Join-Path (Split-Path (Get-Command dotnet).Source) "sdk\$(dotnet --version)\Roslyn\bincore\csc.dll"
 $refs=@("mscorlib","System","System.Core","System.Net.Http","System.Xaml","System.Xml","WPF\WindowsBase","WPF\PresentationCore","WPF\PresentationFramework") | ForEach-Object {"/r:$fx\$_.dll"}
 $files=@('Discord.cmd','discord-only.txt','readme.txt','x86_64\goodbyedpi.exe','x86_64\WinDivert.dll','x86_64\WinDivert64.sys','licenses\LICENSE-getline.txt','licenses\LICENSE-goodbyedpi.txt','licenses\LICENSE-uthash.txt','licenses\LICENSE-windivert.txt')
 $resources=($files+@('portable\Worker.ps1','portable\Window.xaml')) | ForEach-Object {"/resource:$_,$([IO.Path]::GetFileName($_))"}
 New-Item -ItemType Directory -Force dist | Out-Null
 dotnet $csc /nologo /langversion:latest /nostdlib+ /deterministic+ /optimize+ /platform:x64 /target:winexe /win32icon:portable\app.ico /win32manifest:portable\app.manifest "/out:dist\$title.exe" @refs @resources portable\App.cs
 if($LASTEXITCODE){throw 'Derleme başarısız.'}
 Add-Type -AssemblyName System.IO.Compression.FileSystem
 $path=Join-Path (Resolve-Path dist) 'Sadece-Discord-icin-GoodbyeDPI-CMD-win-x64.zip'
 $stream=[IO.File]::Create($path)
 try{
  $zip=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Create,$true,[Text.Encoding]::UTF8)
  try{
   foreach($rel in $files){
    if($rel -eq 'readme.txt'){continue}
    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,(Resolve-Path $rel).Path,"$title/"+$rel.Replace('\','/'))
   }
  }finally{$zip.Dispose()}
 }finally{$stream.Dispose()}
}finally{Pop-Location}
