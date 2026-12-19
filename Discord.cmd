@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "dcFile=%~f0"
set "dcMode=%~1"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "$s=[IO.File]::ReadAllText($env:dcFile); & ([scriptblock]::Create($s.Substring($s.LastIndexOf('#'+'PS_START'))))"
set "rc=%errorlevel%"
if not "%rc%"=="0" if "%~1"=="" pause
exit /b %rc%
#PS_START
$ErrorActionPreference='Stop'
$root=Split-Path -LiteralPath $env:dcFile
$admin=([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$programs=[Environment]::GetFolderPath('ProgramFiles')
if(![Environment]::Is64BitOperatingSystem){throw 'Windows x64 gerekli.'}
if(![Environment]::Is64BitProcess){$programs=$env:ProgramW6432}
$installDir=Join-Path $programs 'Discord-Servis'
$exe=Join-Path $installDir 'x86_64\goodbyedpi.exe'
$list=Join-Path $installDir 'discord-only.txt'
$curl="$env:SystemRoot\System32\curl.exe"
$sc="$env:SystemRoot\System32\sc.exe"
$tag='GoodbyeDPI.DiscordOnly.v1'
$domains='discord.com discord.gg discordapp.com discordapp.net discord.media discordcdn.com discordstatus.com discord.dev discord.gift discord.new discordactivities.com discordsays.com'.Split(' ')
$zones=@($domains)+@($domains | ForEach-Object {'.'+$_})
function RemoveOwned {
 foreach($r in Get-DnsClientNrptRule){
  if($r.Comment -eq $tag -and @($r.Namespace).Count -eq 1 -and $r.Namespace[0] -in $zones){
   Remove-DnsClientNrptRule -Name $r.Name -Force
  }
 }
}
$script:created=@()
function Set-DiscordDns {
 $rules=@(Get-DnsClientNrptRule)
 foreach($z in $zones){
  $match=@($rules | Where-Object {$_.Namespace -contains $z})
  if($match.Count -gt 0){
   if($match.Count -ne 1 -or $match[0].Comment -ne $tag -or ($match[0].NameServers -join ',') -ne '8.8.8.8'){throw "Mevcut DNS kuralı korunuyor: $z"}
   continue
  }
  $r=Add-DnsClientNrptRule -Namespace $z -NameServers '8.8.8.8' -Comment $tag -DisplayName "Discord DNS $z" -PassThru
  $script:created+=$r.Name
 }
 Start-Sleep 2
 foreach($d in 'discord.com','gateway.discord.gg','cdn.discordapp.com','updates.discord.com'){
  $ips=@([Net.Dns]::GetHostAddresses($d) | ForEach-Object {$_.IPAddressToString})
  Write-Host "$d  $ips"
  if(!$ips.Count -or '195.175.254.2' -in $ips -or '2a01:358:4014:a00::3' -in $ips){throw 'Windows DNS yanıtı doğrulanamadı.'}
 }
 Write-Host "Discord DNS hazır. Eklenen kural: $($script:created.Count)"
}
function Test-Access {
 $ok=$true
 foreach($test in @(
  @('discord.com/api/v10/gateway','^200 application/json'),
  @('cdn.discordapp.com/embed/avatars/0.png','^200 image/'),
  @('gateway.discord.gg/','^[234]\d\d '),
  @('media.discordapp.net/','^[234]\d\d ')
 )){
  $v=& $curl -q -s --noproxy '*' --max-time 6 -o NUL -w '%{http_code} %{content_type} %{size_download}' ('https://'+$test[0])
  $pass=$LASTEXITCODE -eq 0 -and $v -match $test[1]
  if($test[1].StartsWith('^200') -and $v -notmatch ' [1-9]\d*$'){$pass=$false}
  if(!$pass){$ok=$false}
  $status=if(!$pass){'HATA'}elseif($test[1].StartsWith('^200')){'OK'}else{'TLS OK'}
  Write-Host "  [$status] $($test[0])  $v"
 }
 return $ok
}
function Get-Svc {Get-CimInstance Win32_Service -Filter "Name='GoodbyeDPI'"}

function Check-Files($base=$root) {
 $hashes=@{
  'x86_64\goodbyedpi.exe'='8D412B094BB9C137FF25BA9A794D1122ECC84BB776DEBFF6C249723A13CC31CD'
  'x86_64\WinDivert.dll'='6110BFA44667405179C3E15E12AF1B62037E447ED59B054B19042032995E6C7E'
  'x86_64\WinDivert64.sys'='E69B5BA3F0CD6CFB2983E442636E7F0B342B61B15264B0328317D4559C82CF50'
 }
 foreach($k in $hashes.Keys){
  if(([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([IO.File]::ReadAllBytes((Join-Path $base $k)))).Replace('-','')) -ne $hashes[$k]){throw "Paket dosyası farklı: $k"}
 }
 if(Compare-Object $domains @(Get-Content -LiteralPath (Join-Path $base 'discord-only.txt'))){throw 'Özgün discord-only.txt gerekli.'}
 if(!(Test-Path -LiteralPath $curl)){throw 'Windows curl.exe eksik.'}
}
function Install-Files {
 Write-Host "Kurulum klasörü: $installDir" -ForegroundColor Cyan
 Write-Host 'Klasör yoksa oluşturulacak. Hizmet ve Discord listesi bu klasörden çalışacak.'
 $items=@('x86_64\goodbyedpi.exe','x86_64\WinDivert.dll','x86_64\WinDivert64.sys','discord-only.txt','Discord.cmd','licenses\LICENSE-getline.txt','licenses\LICENSE-goodbyedpi.txt','licenses\LICENSE-uthash.txt','licenses\LICENSE-windivert.txt')
 if(Test-Path -LiteralPath (Join-Path $root 'readme.txt') -PathType Leaf){$items+='readme.txt'}
 foreach($rel in $items){
  if(!(Test-Path -LiteralPath (Join-Path $root $rel) -PathType Leaf)){throw "Paket eksik: $rel"}
 }
 foreach($dir in @($installDir,(Join-Path $installDir 'x86_64'),(Join-Path $installDir 'licenses'))){
  if(!(Test-Path -LiteralPath $dir)){[void][IO.Directory]::CreateDirectory($dir)}
  if([IO.File]::GetAttributes($dir) -band [IO.FileAttributes]::ReparsePoint){throw "Bağlantılı klasör kullanılamıyor: $dir"}
 }
 foreach($rel in $items){
  $src=Join-Path $root $rel
  $dest=Join-Path $installDir $rel
  if(Test-Path -LiteralPath $dest){
   if([IO.File]::GetAttributes($dest) -band [IO.FileAttributes]::ReparsePoint){throw "Bağlantılı dosya: $dest"}
   if($src -eq $dest){continue}
   if([Convert]::ToBase64String([IO.File]::ReadAllBytes($src)) -eq [Convert]::ToBase64String([IO.File]::ReadAllBytes($dest))){continue}
   if($rel -like 'x86_64\*' -or $rel -eq 'discord-only.txt'){throw "Mevcut dosyanın içeriği farklı: $dest"}
  }
  $tmp=Join-Path (Split-Path -LiteralPath $dest) ([IO.Path]::GetRandomFileName())
  try{
   [IO.File]::Copy($src,$tmp,$false)
   if([IO.File]::Exists($dest)){[IO.File]::Replace($tmp,$dest,[NullString]::Value)}else{[IO.File]::Move($tmp,$dest)}
  }finally{if([IO.File]::Exists($tmp)){[IO.File]::Delete($tmp)}}
 }
 Check-Files $installDir
 Write-Host 'Program dosyaları doğrulandı.' -ForegroundColor Green
}
function New-Profile($name,$flags){
 $params=$flags+' --blacklist "'+$list+'"'
 [pscustomobject]@{Title=$name;Flags=$flags;Params=$params;Path='"'+$exe+'" '+$params}
}
$profiles=@(
 New-Profile 'Alternatif 2 / 4' '-5'
 New-Profile 'Alternatif 1 / 3' '--set-ttl 3'
 New-Profile 'Alternatif 5 / 6' '-8'
 New-Profile 'Standart' '-5 --set-ttl 5'
)
function Show-Status {
 $svc=Get-Svc
 $issues=@()
 if(!$svc){$issues+='GoodbyeDPI servisi bulunamadı'}
 else{
  Write-Host "Servis: $($svc.State) / $($svc.StartMode)"
  if($svc.State -ne 'Running'){$issues+='Servis çalışmıyor'}
  if($svc.StartMode -ne 'Auto'){$issues+='Otomatik başlatma kapalı'}
  $pattern='^\s*(?:"(?<bin>[A-Za-z]:\\[^"]+\\goodbyedpi\.exe)"|(?<bin>[A-Za-z]:\\\S+\\goodbyedpi\.exe))\s+(?<flags>-5|--set-ttl 3|-8|-5 --set-ttl 5)\s+--blacklist\s+(?:"(?<file>[A-Za-z]:\\[^"]+)"|(?<file>[A-Za-z]:\\\S+))\s*$'
  if($svc.PathName -match $pattern){
   $activeExe=$Matches.bin
   $activeList=$Matches.file
   $flags=$Matches.flags
   $profile=$profiles | Where-Object {$_.Flags -eq $flags}
   Write-Host "Profil: $($profile.Title) ($flags)"
   Write-Host "Program: $activeExe"
   Write-Host "Liste: $activeList"
   if($activeExe -ne $exe -or $activeList -ne $list){Write-Warning "Hizmet bu klasöre bağlı. Silmeden önce 1 ile $installDir konumuna kurun."}
   if(!(Test-Path -LiteralPath $activeExe -PathType Leaf)){$issues+='Servis programı bulunamadı'}
   try{
    $names=@(Get-Content -LiteralPath $activeList -ErrorAction Stop | ForEach-Object {$_.Trim()} | Where-Object {$_})
    if(Compare-Object $domains $names){$issues+='Servisin alan adı listesi beklenen Discord listesiyle eşleşmiyor'}
    else{Write-Host "[OK] Discord listesi ($($names.Count) alan adı)"}
   }catch{$issues+='Servisin kullandığı liste okunamadı'}
  }else{Write-Host $svc.PathName;$issues+='Servis komutunda desteklenen bir Discord profili doğrulanamadı'}
 }
 $rules=@(Get-DnsClientNrptRule | Where-Object {$_.Comment -eq $tag -and ($_.NameServers -join ',') -eq '8.8.8.8'} | ForEach-Object {$_.Namespace})
 $count=@($zones | Where-Object {$_ -in $rules}).Count
 Write-Host "Discord DNS: $count / $($zones.Count)"
 if($count -ne $zones.Count){$issues+='Discord DNS kuralları eksik'}
 if(!(Test-Access)){$issues+='Discord bağlantı testlerinden en az biri başarısız'}
 $v=& $curl -q -s --max-time 7 -o NUL -w '%{http_code} %{content_type} %{size_download}' 'https://pbs.twimg.com/profile_images/1683325380441128960/yRsRRjGO_normal.jpg'
 Write-Host "  X görseli: $v"
 if($v -notmatch '^200 image/.+ [1-9]\d*$'){Write-Warning 'X test görseli indirilemedi.'}
 if($issues.Count){throw ($issues -join " / ")}
 Write-Host 'Servis ve Discord bağlantısı doğrulandı.' -ForegroundColor Green
}
function Start-Dpi {
 Start-Service GoodbyeDPI
 Start-Sleep 2
 if((Get-Svc).State -ne 'Running'){throw 'GoodbyeDPI başlatılamadı.'}
}
function Delete-Dpi {
 $svc=Get-Svc
 if(!$svc){return}
 if($svc.State -ne 'Stopped'){
  & $sc stop GoodbyeDPI | Out-Null
  if($LASTEXITCODE){throw 'Servis durdurulamadı.'}
  for($i=0;$i -lt 40 -and (Get-Svc).State -ne 'Stopped';$i++){Start-Sleep -Milliseconds 400}
  if((Get-Svc).State -ne 'Stopped'){throw 'Servis durmadı.'}
 }
 & $sc delete GoodbyeDPI | Out-Null
 if($LASTEXITCODE){throw 'Hizmet silinemedi.'}
 for($i=0;$i -lt 40;$i++){
  & $sc query GoodbyeDPI *> $null
  if($LASTEXITCODE -eq 1060){return}
  Start-Sleep -Milliseconds 400
 }
 throw 'Servis silinmeyi bekliyor. Hizmetler penceresini kapatıp yeniden deneyin.'
}
function Create-Dpi($path,$start,$display,$description){
 $result=Invoke-CimMethod -ClassName Win32_Service -MethodName Create -Arguments @{
  Name='GoodbyeDPI';DisplayName=[string]$display;PathName=[string]$path
  ServiceType=[byte]16;ErrorControl=[byte]1;StartMode=[string]$start;DesktopInteract=$false
 }
 if($result.ReturnValue -ne 0){throw "Servis oluşturulamadı: $($result.ReturnValue)"}
 if($description){& $sc description GoodbyeDPI $description | Out-Null}
 if((Get-Svc).PathName -ne $path){throw 'Servis komutu eşleşmedi.'}
}
function Restore-Previous {
 foreach($id in $script:created){Remove-DnsClientNrptRule -Name $id -Force -ErrorAction Continue}
 $now=Get-Svc
 if($now -and $now.PathName -eq $script:installPath){Delete-Dpi;$now=$null}
 if($old){
  if(!$now){
   $mode=if($old.StartMode -eq 'Auto'){'Automatic'}else{$old.StartMode}
   Create-Dpi $old.PathName $mode $old.DisplayName $old.Description
   if($old.DelayedAutoStart){& $sc config GoodbyeDPI start= delayed-auto | Out-Null}
  }elseif($now.PathName -ne $old.PathName){throw 'Servis dışarıdan değiştirildi.'}
  if($old.State -eq 'Running' -and (Get-Svc).State -ne 'Running'){Start-Dpi}
 }
 Write-Host 'Önceki servis ve DNS durumu geri alındı.'
}

function Install-Discord {
 $script:created=@()
 Check-Files
 $old=Get-Svc
 if($old){
  if($old.StartName -ne 'LocalSystem' -or $old.State -notin 'Running','Stopped' -or $old.PathName -notmatch '^(?:"([^"]+\\goodbyedpi\.exe)"|([^"]+?\\goodbyedpi\.exe))(?:\s|$)'){throw 'Mevcut hizmet standart GoodbyeDPI değil. Değişiklik yapılmadı.'}
  $priorExe=if($Matches[1]){$Matches[1]}else{$Matches[2]}
  if(!(Test-Path -LiteralPath $priorExe)){if($old.State -ne 'Stopped'){throw 'Çalışan hizmetin dosyası bulunamadı.'};Write-Warning 'Eski program silinmiş. İptal durumunda yalnızca eski hizmet kaydı geri alınabilir.'}
  $reg=Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Services\GoodbyeDPI
  if($reg.DependOnService -or $reg.FailureActions -or $reg.Type -ne 16){throw 'Özel hizmet ayarları bulundu. Hizmet korunuyor.'}
 }
 if(Get-Process goodbyedpi -ErrorAction SilentlyContinue | Where-Object {$_.Id -ne $old.ProcessId}){throw 'Elle başlatılan GoodbyeDPI penceresini kapatın.'}
 Install-Files
 $script:installPath=$null
 $done=$false
 $good=@()
 try{
  if($old){Write-Host 'Mevcut GoodbyeDPI servisi kaldırılıyor...';Delete-Dpi;Write-Host 'Eski servis kaldırıldı.'}
  Set-DiscordDns
  Write-Host 'Test bitene kadar pencereyi kapatmayın. 5/6 için genel QUIC engeli çıkarıldı.'
  foreach($p in $profiles){
   Write-Host ("Deneme: "+$p.Title) -ForegroundColor Cyan
   $proc=$null
   try{
    $proc=Start-Process -FilePath $exe -ArgumentList $p.Params -WorkingDirectory (Split-Path $exe) -WindowStyle Hidden -PassThru
    Start-Sleep 2
    if(!$proc.HasExited -and (Test-Access) -and !$proc.HasExited){
     $good+=$p
     Write-Host 'Başarılı' -ForegroundColor Green
    }else{Write-Host 'Başarısız' -ForegroundColor Yellow}
   }finally{
    if($proc -and !$proc.HasExited){$proc.Kill();$proc.WaitForExit()}
   }
  }

  if(!$good.Count){throw 'Bağlantı kurabilen profil bulunamadı.'}
  Write-Host "Öneri: $($good[0].Title)" -ForegroundColor Green
  foreach($p in $good){
   $answer=Read-Host "$($p.Title) çalıştı. Otomatik servis olarak kullanmak ister misiniz? [E]vet / [S]onraki / [H]ayır"
   if($answer -eq 'S'){continue}
   if($answer -notin 'E','Evet'){return}
   $script:installPath=$p.Path
   Create-Dpi $p.Path 'Automatic' 'GoodbyeDPI' "Discord - $($p.Title)"
   Start-Dpi
   if((Get-Svc).StartMode -ne 'Auto' -or !(Test-Access)){throw 'Son servis kontrolü başarısız.'}
   $done=$true
   Write-Host "Hizmet konumu: $exe"
   if($root -ne $installDir){Write-Host "ZIP ve çıkardığınız klasör artık silinebilir. Yönetim için $installDir\Discord.cmd dosyasını kullanın."}
   Write-Host "Kuruldu: $($p.Title). Windows ile otomatik çalışacak." -ForegroundColor Green
   return
  }
 }finally{
  if(!$done){Restore-Previous}
 }
}
try{
 Write-Host 'Sürüm 1.1.0 | GoodbyeDPI 0.2.3rc3 | Windows x64'
 if($env:dcMode -eq 'check'){Show-Status;exit 0}
 if($env:dcMode -eq 'verify'){Check-Files;Write-Host 'Paket doğrulandı.';exit 0}
 while($true){
  Write-Host ''
  Write-Host 'Sadece Discord için GoodbyeDPI' -ForegroundColor Cyan
  Write-Host 'DPI ve DNS ayarları yalnızca listedeki Discord adreslerine uygulanır.'
  Write-Host 'Diğer sitelerin trafiği yönlendirilmez. Ağ kartının DNS ayarları değişmez.'
  Write-Host 'Hizmeti bir kez kurmanız yeterli. Windows ile otomatik başlar.'
  Write-Host 'Bu programı tekrar açmanız gerekmez.'
  Write-Host ''
  Write-Host "1  Profilleri dene ve hizmet kur ($installDir)"
  Write-Host '2  Servisi, DNS ayarlarını ve bağlantıyı kontrol et'
  Write-Host '3  GoodbyeDPI servisini ve Discord DNS kurallarını kaldır'
  Write-Host '0  Çıkış'
  $choice=Read-Host 'Seçim'
  if($null -eq $choice -or $choice -eq '0'){break}
  try{
   if($choice -eq '2'){Show-Status;continue}
   if($choice -notin '1','3'){Write-Host '0, 1, 2 veya 3 seçin.' -ForegroundColor Yellow;continue}
   if($choice -eq '1'){Write-Host 'Kurulum mevcut GoodbyeDPI servisini kaldırır. Test bitene kadar pencereyi kapatmayın.' -ForegroundColor Yellow}
   if($choice -eq '3'){
    $target=Get-Svc
    if($target){
     if($target.PathName -notmatch '^\s*(?:"[^"]+\\goodbyedpi\.exe"|[^\s"]+\\goodbyedpi\.exe)(?:\s|$)'){throw 'Kayıtlı program goodbyedpi.exe olarak doğrulanamadı.'}
     Write-Host "Kayıtlı servis: $($target.PathName)"
     $question='GoodbyeDPI servisi ve Discord DNS kuralları kaldırılsın mı? [E/H]'
    }else{$question='Servis yok. Discord DNS kuralları kaldırılsın mı? [E/H]'}
    if((Read-Host $question) -notin 'E','Evet'){Write-Host 'İptal edildi. Değişiklik yapılmadı.';continue}
   }
   if(!$admin){throw 'Sağ tık > Yönetici olarak çalıştır.'}
   $mutex=[Threading.Mutex]::new($false,'Global\DiscordOnlyGoodbyeDPISetup')
   if(!$mutex.WaitOne(0)){throw 'Başka bir kurulum açık.'}
   try{
    if($choice -eq '1'){Install-Discord}
    else{
     $svc=Get-Svc
     if($svc.PathName -ne $target.PathName){throw 'Servis onaydan sonra değişti. İşlem iptal edildi.'}
     if($svc){Delete-Dpi}
     RemoveOwned
     Write-Host 'Kaldırıldı.'
    }
   }finally{$mutex.ReleaseMutex();$mutex.Dispose()}
  }catch{Write-Host "Hata: $_" -ForegroundColor Red}
 }
 exit 0
}catch{Write-Host "Hata: $_" -ForegroundColor Red;exit 1}
