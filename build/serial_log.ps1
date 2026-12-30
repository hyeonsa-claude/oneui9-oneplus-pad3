# Save the tablet's early boot log from its USB serial port (VID 1D6B, PID 0104).
param([int]$Minutes = 60)
$out = "D:\oneui_port\logs\serial_$(Get-Date -Format MMdd_HHmmss).txt"
"waiting; log file $out"
$end = (Get-Date).AddMinutes($Minutes); $total = 0
while ((Get-Date) -lt $end) {
  $d = Get-PnpDevice -PresentOnly -Class Ports -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match 'VID_1D6B&PID_(0104|0105&MI_00)' } | Select-Object -First 1
  if (-not $d -or $d.FriendlyName -notmatch '\((COM\d+)\)') { Start-Sleep -Milliseconds 300; continue }
  $sp = New-Object System.IO.Ports.SerialPort $Matches[1],115200; $sp.ReadBufferSize = 1048576; $sp.DtrEnable = $true; $sp.RtsEnable = $true
  try {
    $sp.Open(); "$(Get-Date -Format T) connected $($sp.PortName)"
    $fs = [IO.File]::Open($out,'Append','Write','ReadWrite'); $buf = New-Object byte[] 65536; $n0 = $total
    while ($sp.IsOpen -and (Get-Date) -lt $end) {
      if ($sp.BytesToRead -gt 0) { $n = $sp.Read($buf,0,$buf.Length); $fs.Write($buf,0,$n); $fs.Flush(); $total += $n } else { Start-Sleep -Milliseconds 20 }
    }
  } catch { "$(Get-Date -Format T) port closed: $($_.Exception.Message)" }
  finally { if ($fs) { $fs.Close(); $fs = $null }; try { $sp.Dispose() } catch {} ; "$(Get-Date -Format T) received $total bytes" }
  Start-Sleep -Milliseconds 300
}
