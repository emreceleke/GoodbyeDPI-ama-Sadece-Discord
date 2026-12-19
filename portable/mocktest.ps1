$ErrorActionPreference='Stop'
$env:DISCORD_STAGE=(Resolve-Path .).Path
$worker=[IO.File]::ReadAllText((Resolve-Path portable\Worker.ps1))
$mock=@"
function Get-Svc {return `$script:sim}
function Get-ItemProperty {return [pscustomobject]@{Type=16}}
function Get-Process {}
function Start-Process {return [pscustomobject]@{HasExited=`$false} | Add-Member ScriptMethod Kill {} -PassThru | Add-Member ScriptMethod WaitForExit {} -PassThru}
function Start-Sleep {}
function Start-Dpi {`$script:sim.State='Running'}
function Delete-Dpi {`$script:sim=`$null;`$script:events+='delete '}
function Create-Dpi(`$path,`$start,`$display,`$description){
 if(`$script:sim){throw 'still installed'}
 `$script:events+='create '
 `$script:sim=[pscustomobject]@{PathName=`$path;StartMode='Auto';State='Stopped'}
}

"@
$mock+=[Environment]::NewLine
$mock+='$admin=$true
$script:sim=[pscustomobject]@{PathName=[char]34+$exe+[char]34+" -5";StartName="LocalSystem";State="Running";DisplayName="GoodbyeDPI";StartMode="Auto"}
function Get-DnsClientNrptRule {}
function Set-DiscordDns {}
function Install-Files {}
function RemoveOwned {[Console]::WriteLine("DNS removed")}
'
$index=$worker.IndexOf(' if($env:DISCORD_ACTION')
if($index -lt 0){throw 'bad test'}
$worker=$worker.Insert($index,$mock+[Environment]::NewLine)
$worker | Set-Content dist\mock-worker.ps1 -Encoding UTF8
foreach($case in 'install','cancel','next','fail','remove'){
 $env:DISCORD_ACTION=if($case -eq 'remove'){'remove'}else{'install'}
 $answers=switch($case){
 'install'{@('OK','FAIL','OK','OK','E','OK')}
 'next'{@('OK','FAIL','OK','OK','S','E','OK')}
 'cancel'{@('OK','FAIL','OK','OK','H')}
 'fail'{@('OK','FAIL','OK','OK','E','FAIL')}
 'remove'{@('')}
 }
 $output=$answers | powershell.exe -NoProfile -NonInteractive -Command "& ([scriptblock]::Create([IO.File]::ReadAllText('dist\mock-worker.ps1')))"
 $last=$LASTEXITCODE
 $output | Where-Object {$_ -match 'ASK|FAIL|created|DONE|CANCEL|removed'}
 if($last -ne $(if($case -eq 'cancel'){2}elseif($case -eq 'fail'){1}else{0})){throw "$case wrong code $last"}
 if($case -eq 'next' -and !($output -match 'ASK Alternatif 5')){throw 'Wrong selection'}
 Write-Host "$case passed"
}
