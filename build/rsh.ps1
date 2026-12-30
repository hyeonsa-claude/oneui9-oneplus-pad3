# Run a command in the test image's root shell over USB serial. Usage: rsh.ps1 -File <script> [-Sec 20]
param([string]$File,[int]$Sec=20)
$d = Get-PnpDevice -PresentOnly -Class Ports -ErrorAction SilentlyContinue | ? { $_.InstanceId -match 'VID_1D6B&PID_0105&MI_02' } | select -First 1
if (-not $d -or $d.FriendlyName -notmatch '\((COM\d+)\)') { "no shell port"; exit 2 }
$sp = New-Object System.IO.Ports.SerialPort $Matches[1],115200; $sp.ReadBufferSize=4194304; $sp.DtrEnable=$true; $sp.RtsEnable=$true; $sp.Open()
$sp.DiscardInBuffer(); $id=[guid]::NewGuid().ToString('N').Substring(0,8)
$b=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(([IO.File]::ReadAllText($File)).Replace("`r","")))
$sp.Write("rm -f /dev/p3c`n"); for($i=0;$i -lt $b.Length;$i+=800){ $sp.Write("echo '"+$b.Substring($i,[Math]::Min(800,$b.Length-$i))+"' >> /dev/p3c`n") }
$sp.Write("base64 -d /dev/p3c > /dev/p3s; sh /dev/p3s; echo __E''$id`n")
$t=(Get-Date).AddSeconds($Sec); $o=''
while((Get-Date) -lt $t -and $o -notmatch "__E$id"){ if($sp.BytesToRead){$o+=$sp.ReadExisting()}else{Start-Sleep -Milliseconds 20} }
$sp.Dispose(); $o -replace '(?s)^.*echo __E[^\n]*\n',''
if($o -notmatch "__E$id"){ "TIMEOUT"; exit 3 }
