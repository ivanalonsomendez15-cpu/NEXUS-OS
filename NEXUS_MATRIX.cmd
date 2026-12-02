@echo off
setlocal
set "NEXUS_SELF=%~f0"
powershell.exe -NoLogo -NoProfile -Command "$s=Get-Content -LiteralPath $env:NEXUS_SELF -Raw; $p=$s.IndexOf([Environment]::NewLine+'# NEXUS_PAYLOAD'); if($p -lt 0){throw 'No se encuentra el codigo de Nexus'}; & ([ScriptBlock]::Create($s.Substring($p)))"
endlocal
exit /b
# NEXUS_PAYLOAD
$ErrorActionPreference='Continue'
$oldFg=$Host.UI.RawUI.ForegroundColor
$oldBg=$Host.UI.RawUI.BackgroundColor
$oldTitle=$Host.UI.RawUI.WindowTitle
$Host.UI.RawUI.BackgroundColor='Black'
$Host.UI.RawUI.ForegroundColor='Green'
$Host.UI.RawUI.WindowTitle='NEXUS MATRIX | Diagnostic Console'
function Banner {
    Clear-Host
    Write-Host '  _   _ _______  ___   _ ____  ' -ForegroundColor Green
    Write-Host ' | \ | | ____\ \/ / | | / ___| ' -ForegroundColor Green
    Write-Host ' |  \| |  _|  \  /| | | \___ \ ' -ForegroundColor Green
    Write-Host ' | |\  | |___ /  \| |_| |___) |' -ForegroundColor Green
    Write-Host ' |_| \_|_____/_/\_\\___/|____/ ' -ForegroundColor Green
    Write-Host ' MATRIX EDITION // 1.0 // 30 COMMANDS' -ForegroundColor Cyan
    Write-Host ' Windows diagnostic shell - read-only tools'
    Write-Host ' Type help for commands. Type exit to return to CMD.'
    Write-Host ''
}
function Matrix {
    $chars='0123456789ABCDEF01'
    $width=[Math]::Max(15,[Math]::Min(110,$Host.UI.RawUI.WindowSize.Width-2))
    for($i=0;$i -lt 55;$i++){
        $line=-join (1..$width | ForEach-Object { if((Get-Random -Maximum 5) -eq 0){' '}else{$chars[(Get-Random -Maximum $chars.Length)]} })
        $shade=if($i%4 -eq 0){'DarkGreen'}else{'Green'}
        Write-Host $line -ForegroundColor $shade
        Start-Sleep -Milliseconds 32
    }
}
$menu=[ordered]@{
    help='List all 30 commands'; matrix='Matrix animation'; cls='Clear and redraw'; exit='Return to CMD'
    wifi='Current Wi-Fi connection'; scan='Visible Wi-Fi networks'; ip='IP configuration'; dns='Configured DNS servers'; route='Routing table'; ping='Internet reachability test'; local='Loopback connectivity'; trace='Trace route to public test address'; ports='Local network connections'; mac='Network adapter MAC addresses'
    host='Computer name'; user='Current Windows user'; os='Windows version'; cpu='Processor information'; ram='Memory information'; disk='Disk space'; gpu='Graphics adapters'; bat='Battery information'; proc='Top processes'; up='System uptime'; time='Date and time'; svc='Running services'; drv='Installed drivers'; usb='USB devices'; net='Network traffic counters'; check='Network adapter and gateway overview'
}
$actions=@{
    help={foreach($k in $menu.Keys){Write-Host ('  {0,-8} {1}' -f $k,$menu[$k])}}
    matrix={Matrix}; cls={Banner}
    wifi={netsh wlan show interfaces}; scan={netsh wlan show networks}; ip={ipconfig /all}
    dns={Get-DnsClientServerAddress | Format-Table InterfaceAlias,AddressFamily,ServerAddresses -AutoSize}
    route={route.exe print}; ping={ping.exe -n 3 1.1.1.1}; local={ping.exe -n 3 127.0.0.1}; trace={tracert.exe -d -h 8 -w 500 1.1.1.1}; ports={netstat.exe -ano}; mac={getmac.exe /v}
    host={hostname.exe}; user={whoami.exe}; os={Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,OSArchitecture | Format-List}
    cpu={Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors,MaxClockSpeed | Format-List}
    ram={$o=Get-CimInstance Win32_OperatingSystem; [pscustomobject]@{TotalGB=[math]::Round($o.TotalVisibleMemorySize/1MB,2);FreeGB=[math]::Round($o.FreePhysicalMemory/1MB,2)} | Format-List}
    disk={Get-PSDrive -PSProvider FileSystem | Format-Table Name,Used,Free -AutoSize}
    gpu={Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,CurrentHorizontalResolution,CurrentVerticalResolution | Format-Table -AutoSize}
    bat={$b=Get-CimInstance Win32_Battery;if($b){$b|Select-Object Name,EstimatedChargeRemaining,BatteryStatus|Format-List}else{Write-Host 'No battery detected.'}}
    proc={Get-Process | Sort-Object CPU -Descending | Select-Object -First 15 Name,Id,CPU | Format-Table -AutoSize}
    up={New-TimeSpan -Start (Get-CimInstance Win32_OperatingSystem).LastBootUpTime | Format-List Days,Hours,Minutes,Seconds}
    time={Get-Date}; svc={Get-Service | Where-Object Status -eq Running | Format-Table Name,DisplayName -AutoSize}; drv={driverquery.exe}; usb={Get-CimInstance Win32_PnPEntity | Where-Object PNPDeviceID -like 'USB*' | Select-Object Name,Status | Format-Table -AutoSize}
    net={netstat.exe -e}; check={Get-NetIPConfiguration | Select-Object InterfaceAlias,IPv4Address,IPv4DefaultGateway | Format-List;Get-NetAdapter | Format-Table Name,Status,LinkSpeed -AutoSize}
}
try {
    Clear-Host; Matrix; Banner
    while($true){
        $raw=Read-Host 'NEXUS@SYSTEM ~'
        if($null -eq $raw){break}
        $c=$raw.Trim().ToLowerInvariant()
        if($c -eq 'exit'){break}
        if(!$c){continue}
        if($actions.ContainsKey($c)){
            Write-Host ('[RUN] '+$menu[$c]) -ForegroundColor Cyan
            try{& $actions[$c] | Out-Host}catch{Write-Host $_.Exception.Message -ForegroundColor Yellow}
        }else{Write-Host 'Unknown command. Type help.' -ForegroundColor Yellow}
        Write-Host ''
    }
}finally{
    $Host.UI.RawUI.ForegroundColor=$oldFg
    $Host.UI.RawUI.BackgroundColor=$oldBg
    $Host.UI.RawUI.WindowTitle=$oldTitle
}
