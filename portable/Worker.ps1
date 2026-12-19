[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false)
$ErrorActionPreference='Stop'
$env:dcFile=Join-Path $env:DISCORD_STAGE 'Discord.cmd'
$body=[IO.File]::ReadAllText($env:dcFile)
$body=$body.Substring($body.LastIndexOf('#PS_START'))
$body=$body.Substring(0,$body.LastIndexOf("try{"+[char]13+[char]10+" Write-Host 'Sürüm"))
. ([scriptblock]::Create($body))
function Read-Host($question){
 [Console]::WriteLine('ASK '+$p.Title)
 $answer=[Console]::ReadLine()
 if($answer -notin 'E','S'){return 'H'}
 return $answer
}
function Write-Host {
 param([Parameter(Position=0)]$Text,$ForegroundColor)
 if($Text -like 'Deneme:*' -or $Text -like 'Mevcut GoodbyeDPI*' -or $Text -like 'Discord DNS hazır*' -or $Text -like 'Kuruldu:*'){
  [Console]::WriteLine('STEP '+$Text)
 }
 if($Text -like 'Kuruldu:*'){$script:confirmed=$true}
}
function Test-Access {
 [Console]::WriteLine('PROBE')
 return ([Console]::ReadLine() -eq 'OK')
}
try{
 if($env:DISCORD_ACTION -eq 'verify'){Check-Files;[Console]::WriteLine('VERIFIED');exit 0}
 if(!$admin){throw 'Yönetici olarak başlatın.'}
 $mutex=[Threading.Mutex]::new($false,'Global\DiscordOnlyGoodbyeDPISetup')
 if(!$mutex.WaitOne(0)){throw 'Başka bir kurulum devam ediyor.'}
 try{
  if($env:DISCORD_ACTION -eq 'install'){
   Install-Discord
   if(!$script:confirmed){[Console]::WriteLine('CANCEL');exit 2}
  }elseif($env:DISCORD_ACTION -eq 'remove'){
   $svc=Get-Svc
   if($svc){
    if($svc.PathName -notmatch '^\s*(?:"[^"]+\\goodbyedpi\.exe"|[^\s"]+\\goodbyedpi\.exe)(?:\s|$)'){throw 'GoodbyeDPI hizmeti doğrulanamadı.'}
    Delete-Dpi
   }
   RemoveOwned
   if((Get-Svc) -or @(Get-DnsClientNrptRule | Where-Object {$_.Comment -eq $tag}).Count){throw 'Kaldırma tamamlanamadı.'}
  }else{throw 'Bilinmeyen işlem.'}
 }finally{$mutex.ReleaseMutex();$mutex.Dispose()}
 [Console]::WriteLine('DONE')
 exit 0
}catch{[Console]::WriteLine('FAIL '+($_.Exception.Message -replace '[\r\n]+',' '));exit 1}
