param([switch]$Status)
$ErrorActionPreference='Stop'
$task='SonarPlaybackFix'
$homeDir=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'SonarFix-1.0'
$exe=Join-Path $homeDir 'SonarPlaybackFix.exe'
$root='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render'
$source=Get-Content -LiteralPath "$PSScriptRoot\SonarPlaybackFix.cs" -Raw
Add-Type -TypeDefinition $source
$ggDb=Join-Path $env:ProgramData 'SteelSeries\GG\db\ggez.db'
$backupDir=Join-Path $env:LOCALAPPDATA 'SonarFix\Backups'
function EngineOption([int]$want){
 if(!('EngineStartup' -as [type])){Add-Type -TypeDefinition (Get-Content -LiteralPath "$PSScriptRoot\EngineStartup.cs" -Raw)}
 $now=[EngineStartup]::Apply($ggDb,-1,$null)
 if($now){Write-Host 'Engine 自启已开启'}else{Write-Host 'Engine 自启已关闭（精简）'}
 if($want -eq -1 -or $now -eq $want){return}
 if($want -eq 0){
  Write-Host '适合不用赛睿外设的用户。关闭 Engine 自启，随它启动的 Prism 灯光也可能停用。保留 Sonar。'
 }else{Write-Host '将重新开启 Engine 自启，恢复外设管理。'}
 Write-Host '修改本机 GG 共享配置，所有用户均受影响。原值会单独备份。'
 if((Read-Host '输入 YES 确认，其他输入取消') -cne 'YES'){return}
 [void][EngineStartup]::Apply($ggDb,$want,$backupDir)
 Write-Host "已保存，请在通话结束后完全退出并重开 GG。原值备份目录 $backupDir"
}
function Devices {
 foreach($key in Get-ChildItem $root){
  $p=Get-Item "$($key.PSPath)\Properties"
  $n=$p.GetValue('{a45c254e-df1c-4efd-8020-67d146a850e0},2')
  $model=$p.GetValue('{b3f8fa53-0004-438e-9003-51a46e139bfc},6')
  [pscustomobject]@{Name="$n ($model)";Id=$key.PSChildName;State=$key.GetValue('DeviceState');Sonar=($n -cin @('SteelSeries Sonar - Gaming','SteelSeries Sonar - Chat'));Other=("$n $model" -notmatch 'SteelSeries Sonar')}
 }
}
function CurrentTask {Get-ScheduledTask -TaskPath '\' -TaskName $task -ErrorAction SilentlyContinue}
function ShowStatus {
 try{EngineOption -1}catch{Write-Host $_.Exception.Message -ForegroundColor Yellow}
 $job=CurrentTask
 if($job){Write-Host "登录任务 $($job.State)  $($job.Actions.Execute)"}else{Write-Host '未安装登录任务'}
 $all=@(Devices)
 foreach($v in $all | Where-Object Sonar){
  $s=switch($v.State){1{'已启用'} 268435457{'已禁用'} 2{'已禁用'} default{'未连接'}}
  Write-Host "$s   $($v.Name)"
 }
 foreach($role in 0,2){
  try{$id=[Audio]::Default(0,$role).Substring(17);$label=if($role){'通信'}else{'普通'}
  Write-Host "$label 播放  $(($all|Where-Object Id -eq $id).Name)"}catch{Write-Host '无法读取默认播放设备'}
 }
}
function InstallFix {
 if(CurrentTask){throw '同名任务已存在，已保留原有设置。'}
 $all=@(Devices)
 if(!($all|Where-Object Sonar)){throw '请先安装并启动 GG，开启 Sonar。'}
 $out=@($all|Where-Object {$_.Other -and $_.State -eq 1})
 if(!$out.Count){throw '请先连接扬声器或耳机。'}
 for($i=0;$i -lt $out.Count;$i++){Write-Host "[$($i+1)] $($out[$i].Name)"}
 $choice=Read-Host '选择备用播放设备编号，回车取消'
 if($choice -notmatch '^[1-9]\d*$' -or [int]$choice -gt $out.Count){return}
 $selected=$out[([int]$choice-1)]
 if((Read-Host "使用 $($selected.Name)，输入 YES 安装到 $homeDir") -cne 'YES'){return}
 if(Test-Path -LiteralPath $homeDir){throw '安装目录已经存在。请检查旧版文件并备份改名后重试。'}
 $compiler="$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
 if(!(Test-Path $compiler)){throw '缺少 Windows 64 位 .NET Framework 编译器'}
 New-Item -ItemType Directory -Path $homeDir|Out-Null
 & $compiler /nologo /target:winexe "/out:$exe" "$PSScriptRoot\SonarPlaybackFix.cs"
 if($LASTEXITCODE){throw '生成程序失败'}
 $selected.Id | Set-Content -LiteralPath "$homeDir\outputs.txt" -Encoding ascii
 Copy-Item -LiteralPath "$PSScriptRoot\Start.cmd","$PSScriptRoot\Setup.ps1","$PSScriptRoot\SonarPlaybackFix.cs","$PSScriptRoot\EngineStartup.cs" -Destination $homeDir
 $user=[Security.Principal.WindowsIdentity]::GetCurrent().Name
 $settings=New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 4)
 Register-ScheduledTask -TaskName $task -Action (New-ScheduledTaskAction -Execute $exe -WorkingDirectory $homeDir) -Trigger (New-ScheduledTaskTrigger -AtLogOn -User $user) -Principal (New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited) -Settings $settings -Description 'SonarFix 1.0' | Out-Null
 Start-ScheduledTask -TaskName $task -TaskPath '\'
 Write-Host '已安装并启动。'
}
function UndoFix {
 $job=CurrentTask
 if(!$job -or $job.Description -ne 'SonarFix 1.0' -or $job.Actions.Execute -ne $exe){throw '未找到本包安装的任务。旧版请用原撤销工具。'}
 if((Read-Host '输入 YES 移除任务并重新启用 Gaming 和 Chat') -cne 'YES'){return}
 $job | Stop-ScheduledTask
 foreach($v in Devices){if($v.Sonar -and $v.State -in 2,268435457){[Audio]::Show(('{0.0.0.00000000}.'+$v.Id),1)}}
 $job | Unregister-ScheduledTask -Confirm:$false
 Write-Host "已撤销。退出后可手动删除 $homeDir"
}
if($Status){ShowStatus;exit}
while($true){
 Write-Host 'SonarFix  |  赛睿 GG 播放修复  1.1' -ForegroundColor Cyan
 Write-Host '[1] 查看状态   [2] 安装登录修复   [3] 撤销播放修复'
 Write-Host '[4] 精简后台（关闭 Engine 自启）   [5] 恢复 Engine 自启   [0] 退出'
 $op=Read-Host '请选择'
 if($op -eq '0'){break}
 try{switch($op){1{ShowStatus} 2{InstallFix} 3{UndoFix} 4{EngineOption 0} 5{EngineOption 1}}}catch{Write-Host $_.Exception.Message -ForegroundColor Yellow}
}

