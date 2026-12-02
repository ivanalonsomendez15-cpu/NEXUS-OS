@echo off
setlocal
set "NEXUS_SELF=%~f0"
powershell.exe -NoLogo -NoProfile -Command "$s=Get-Content -LiteralPath $env:NEXUS_SELF -Raw -Encoding UTF8; $m=[regex]::Match($s,'(?m)^# NEXUS_PAYLOAD\r?$'); if(!$m.Success){throw 'NEXUS payload missing'}; & ([ScriptBlock]::Create($s.Substring($m.Index)))"
endlocal
exit /b
# NEXUS_PAYLOAD
$ErrorActionPreference='Stop'
$script:catalog=New-Object 'System.Collections.Generic.List[object]'
$script:lookup=@{}
$script:tone='Green'
$script:delay=60
$script:history=New-Object 'System.Collections.Generic.List[string]'
$script:rainChars='00110101010110100101ABCDEF'
$script:rng=New-Object System.Random
function Add-Command($name,$en,$es,$cat,$action) {
    $entry=[pscustomobject]@{Name=$name;EN=$en;ES=$es;Category=$cat;Action=$action;Class='';Property=''}
    $script:catalog.Add($entry); $script:lookup[$name]=$entry
}
function Add-Field($name,$en,$es,$cat,$cls,$prop) {
    $entry=[pscustomobject]@{Name=$name;EN=$en;ES=$es;Category=$cat;Action=$null;Class=$cls;Property=$prop}
    $script:catalog.Add($entry); $script:lookup[$name]=$entry
}
Add-Command 'help' 'Show ranked bilingual command catalog' 'Mostrar catalogo bilingue ordenado por utilidad' 'Core' '@help'
Add-Command 'auto' 'Run integrated network and PC diagnosis' 'Ejecutar diagnostico integrado de red y PC' 'Smart' { Invoke-NexusAuto }
Add-Command 'wdoctor' 'Infer likely network fault from layered tests' 'Inferir causa probable del fallo de red mediante pruebas por capas' 'WiFi' { Show-NexusNetwork }
Add-Command 'wfix' 'Diagnose and offer a targeted DNS repair with confirmation' 'Diagnosticar y ofrecer reparacion DNS dirigida con confirmacion' 'WiFi' { Invoke-NexusFix }
Add-Command 'wdeep' 'Show detailed connectivity and stability results' 'Mostrar conectividad y estabilidad detalladas' 'WiFi' { Show-NexusNetwork 12 }
Add-Command 'wstable' 'Measure latency, loss and jitter over repeated samples' 'Medir latencia, perdidas y variacion con muestras repetidas' 'WiFi' { Show-NexusStability 20 }
Add-Command 'wloss' 'Compare packet loss at gateway and public test IP' 'Comparar perdidas en puerta de enlace e IP publica' 'WiFi' { Show-NexusStability 12 }
Add-Command 'wlag' 'Compare local and internet round-trip times' 'Comparar latencias locales y de Internet' 'WiFi' { Show-NexusStability 8 }
Add-Command 'wdns' 'Compare system DNS with a fixed public resolver' 'Comparar DNS del sistema con un resolutor publico fijo' 'WiFi' { Show-NexusDns }
Add-Command 'wchannel' 'Count visible networks by channel and rank 2.4 GHz candidates' 'Contar redes visibles por canal y clasificar candidatos de 2,4 GHz' 'WiFi' { Show-NexusChannels }
Add-Command 'wsmart' 'Recommend stability changes from measured symptoms' 'Recomendar cambios de estabilidad a partir de sintomas medidos' 'WiFi' { Show-NexusNetwork 8 }
Add-Command 'wconflict' 'Flag possible local IP configuration conflicts' 'Detectar posibles conflictos de configuracion IP local' 'WiFi' { Show-NexusConflicts }
Add-Command 'wdriver' 'Correlate wireless adapter errors and driver state' 'Relacionar errores de adaptador inalambrico y estado de controlador' 'WiFi' { Show-NexusDrivers }
Add-Command 'wboost' 'Recommend Wi-Fi improvements without changing drivers' 'Recomendar mejoras Wi-Fi sin cambiar controladores' 'WiFi' { Show-NexusChannels; Show-NexusDrivers; Show-NexusNetwork 5 }
Add-Command 'wheat' 'Collect labelled signal samples and show a room coverage table' 'Recoger muestras de senal etiquetadas y mostrar tabla de cobertura' 'WiFi' { Add-NexusCoverage }
Add-Command 'wmap' 'Show recorded room coverage samples' 'Mostrar muestras de cobertura por estancia' 'WiFi' { Show-NexusCoverage }
Add-Command 'wclear' 'Clear in-memory coverage samples after confirmation' 'Borrar muestras de cobertura en memoria previa confirmacion' 'WiFi' { if(Confirm-Nexus 'Clear coverage samples / Borrar muestras'){ $script:coverage.Clear() } }
Add-Command 'wreport' 'Export measured network diagnosis to a local report' 'Exportar diagnostico de red medido a informe local' 'WiFi' { Save-NexusReport 'network' }
Add-Command 'wreset' 'Offer DNS cache cleanup and explain broader reset risks' 'Ofrecer limpieza de cache DNS y explicar riesgos de reinicios amplios' 'Repair' { Invoke-NexusFix }
Add-Command 'dnsflush' 'Clear local DNS cache after explicit consent' 'Vaciar cache DNS local tras consentimiento explicito' 'Repair' { Invoke-NexusFlush }
Add-Command 'router' 'Show gateway and supported manual router administration options' 'Mostrar puerta de enlace y opciones manuales de administracion' 'Router' { Show-NexusRouter }
Add-Command 'rinfo' 'Show active gateway and measured response' 'Mostrar puerta de enlace activa y respuesta medida' 'Router' { Show-NexusRouter }
Add-Command 'rhealth' 'Separate probable local, upstream and DNS faults' 'Distinguir posibles fallos locales, externos y DNS' 'Router' { Show-NexusNetwork 8 }
Add-Command 'ropt' 'Provide measured router tuning recommendations' 'Proporcionar recomendaciones de ajuste del router basadas en mediciones' 'Router' { Show-NexusChannels; Show-NexusNetwork 5 }
Add-Command 'rboost' 'Recommend router placement and channel changes' 'Recomendar ubicacion y canales del router' 'Router' { Show-NexusChannels; Paint 'Use Ethernet for comparison; place router high and unobstructed / Compara por cable; coloca el router alto y despejado.' }
Add-Command 'rchannel' 'Recommend channels; changes require router vendor interface' 'Recomendar canales; los cambios requieren interfaz del fabricante' 'Router' { Show-NexusChannels }
Add-Command 'rdns' 'Evaluate DNS results before manual router changes' 'Evaluar resultados DNS antes de cambios manuales del router' 'Router' { Show-NexusDns }
Add-Command 'rqos' 'Assess congestion indicators and explain manual QoS' 'Evaluar indicadores de congestion y explicar QoS manual' 'Router' { Show-NexusStability 12; Paint 'If delay grows under load, consult vendor SQM/QoS settings / Si aumenta con carga, consulta SQM/QoS del fabricante.' }
Add-Command 'rdevices' 'Show only local neighbor cache, not a full device inventory' 'Mostrar solo cache local de vecinos, no un inventario completo' 'Router' { Get-NetNeighbor -AddressFamily IPv4 | Where-Object {$_.State -in @('Reachable','Stale','Delay','Probe')} | Select-Object InterfaceAlias,IPAddress,State | Format-Table }
Add-Command 'rbackup' 'Explain vendor configuration backup requirements' 'Explicar requisitos de copia de configuracion del fabricante' 'Router' { Show-NexusRouter; Paint 'Use authenticated vendor backup menu; no universal export / Usa el menu de copia autenticado del fabricante.' }
Add-Command 'rfirmware' 'Explain safe vendor firmware identification workflow' 'Explicar identificacion segura del firmware del fabricante' 'Router' { Show-NexusRouter; Paint 'Check model and exact hardware revision in the authenticated vendor interface / Comprueba modelo y revision exacta en su interfaz autenticada.' }
Add-Command 'rrestart' 'Show manual restart guidance; do not remotely reboot' 'Mostrar pautas de reinicio manual; no reiniciar remotamente' 'Router' { Show-NexusRouter; Paint 'Restart only your router, after notifying users; never reset to factory / Reinicia solo tu router avisando a usuarios; no restaures de fabrica.' }
Add-Command 'health' 'Score measured PC resource and storage conditions' 'Puntuar estado medido de recursos y almacenamiento' 'Smart' { Show-NexusHealth }
Add-Command 'deephealth' 'Combine resource, storage and event diagnostics' 'Combinar diagnostico de recursos, almacenamiento y eventos' 'Smart' { Show-NexusHealth; Show-NexusCrashes }
Add-Command 'predict' 'Compare measurements against a saved in-session baseline' 'Comparar medidas con una referencia guardada en la sesion' 'Smart' { Compare-NexusBaseline }
Add-Command 'anomaly' 'Flag deviations from baseline, not a security verdict' 'Detectar desviaciones de referencia, no un veredicto de seguridad' 'Smart' { Compare-NexusBaseline }
Add-Command 'baseline' 'Save real PC measurements in memory' 'Guardar mediciones reales del PC en memoria' 'Performance' { $script:baseline=Get-NexusSample; $script:baseline | Format-List }
Add-Command 'compare' 'Compare current CPU RAM and disk against baseline' 'Comparar CPU RAM y disco actuales con referencia' 'Performance' { Compare-NexusBaseline }
Add-Command 'live' 'Display real CPU RAM and free storage repeatedly' 'Mostrar CPU RAM y almacenamiento libre reales repetidamente' 'Performance' { Show-NexusLive }
Add-Command 'autopilot' 'Monitor measured resource thresholds for ten samples' 'Supervisar umbrales de recursos medidos durante diez muestras' 'Performance' { Show-NexusLive 10 }
Add-Command 'bottle' 'Identify resource pressure without claiming exact game bottlenecks' 'Identificar presion de recursos sin afirmar cuellos exactos de juegos' 'Performance' { Show-NexusBottleneck }
Add-Command 'fpsboost' 'Find CPU and memory pressure and give gaming recommendations' 'Identificar presion CPU y memoria y recomendar mejoras para juegos' 'Performance' { Show-NexusBottleneck; Show-NexusTop }
Add-Command 'fps' 'Assess gaming resource pressure; no invented FPS' 'Evaluar presion de recursos en juegos; sin inventar FPS' 'Performance' { Show-NexusBottleneck }
Add-Command 'boost' 'Measure and recommend performance improvements' 'Medir y recomendar mejoras de rendimiento' 'Performance' { Show-NexusHealth; Show-NexusTop }
Add-Command 'gaming' 'Review resource pressure and available power plans' 'Revisar presion de recursos y planes de energia disponibles' 'Performance' { Show-NexusBottleneck; powercfg.exe /list }
Add-Command 'bench' 'Run a short measured CPU calculation benchmark' 'Ejecutar prueba breve y medida de calculo CPU' 'Performance' { Invoke-NexusBench }
Add-Command 'crash' 'Group recent system errors by source and event ID' 'Agrupar errores recientes por origen e identificador' 'Smart' { Show-NexusCrashes }
Add-Command 'repair' 'Check system integrity after confirmation; no forced changes' 'Comprobar integridad del sistema tras confirmacion; sin cambios forzados' 'Repair' { Invoke-NexusIntegrity }
Add-Command 'autofix' 'Run diagnosis and offer targeted confirmed repairs' 'Ejecutar diagnostico y ofrecer reparaciones dirigidas confirmadas' 'Repair' { Invoke-NexusAuto; Invoke-NexusFix }
Add-Command 'ultimate' 'Run integrated extended diagnostics' 'Ejecutar diagnostico integrado ampliado' 'Smart' { Invoke-NexusAuto; Show-NexusChannels; Show-NexusCrashes; Show-NexusTop }
Add-Command 'clean' 'Measure local temporary storage without deleting files' 'Medir almacenamiento temporal local sin borrar archivos' 'Performance' { Show-NexusTemp }
Add-Command 'rollback' 'Explain which operations are reversible in this version' 'Explicar operaciones reversibles en esta version' 'Repair' { Paint 'Use powerundo to restore the previous power plan. DNS cache regenerates; SFC/DISM repairs are not automatically reversible. / Usa powerundo para restaurar el plan anterior. La cache DNS se regenera; SFC/DISM no se deshacen automaticamente.' }
Add-Command 'security' 'Summarize firewall and Defender status without disabling protection' 'Resumir cortafuegos y Defender sin desactivar proteccion' 'Security' { Show-NexusSecurity }
Add-Command 'netmap' 'Draw local PC to gateway to public test endpoint status' 'Dibujar estado PC a puerta de enlace a destino publico de prueba' 'WiFi' { Show-NexusTopology }
Add-Command 'remote' 'Explain authorized remote support options without opening access' 'Explicar asistencia remota autorizada sin abrir accesos' 'Security' { Paint 'Use Windows Quick Assist with explicit consent or managed IT tools. No remote access is enabled / Usa Asistencia rapida con consentimiento o herramientas de TI. No se habilita acceso remoto.' }
Add-Command 'report' 'Export combined local diagnostic results after confirmation' 'Exportar resultados locales combinados tras confirmacion' 'Smart' { Save-NexusReport 'combined' }
Add-Command 'history' 'Show commands entered in the current session' 'Mostrar comandos introducidos en la sesion actual' 'Core' { $script:history | Select-Object -Last 25 }
Add-Command 'latency' 'Measure internet and gateway latency distributions' 'Medir distribuciones de latencia de Internet y puerta de enlace' 'WiFi' { Show-NexusStability 15 }
Add-Command 'wspeed' 'Measure local adapter throughput; not ISP download speed' 'Medir trafico actual del adaptador; no velocidad maxima del operador' 'WiFi' { Show-NexusThroughput }
Add-Command 'rtt' 'Measure gateway latency statistics' 'Medir estadisticas de latencia de puerta de enlace' 'WiFi' { $g=Get-NexusGateway;if($g){Measure-NexusPing $g 15 | Format-List}else{Paint 'No gateway / Sin puerta de enlace' Yellow} }
Add-Command 'loss' 'Measure public test endpoint packet loss' 'Medir perdidas hacia destino publico de prueba' 'WiFi' { Measure-NexusPing '1.1.1.1' 15 | Format-List }
Add-Command 'soundfx' 'Toggle optional startup and command confirmation sound' 'Alternar sonido opcional de arranque y confirmacion' 'Core' { $script:sound=-not $script:sound; Paint ('Sound / Sonido: '+$script:sound) }
Add-Command 'audit' 'Check command catalog uniqueness and module registrations' 'Comprobar unicidad del catalogo y registro de modulos' 'Core' { Paint ('Entries / Entradas: '+$script:catalog.Count); Paint ('Unique / Unicas: '+$script:lookup.Count); Paint ('Advanced / Avanzadas: '+$script:advancedCount) }
Add-Command 'poweropt' 'Select an existing power plan with confirmation and save previous plan' 'Seleccionar plan de energia existente con confirmacion y guardar el anterior' 'Performance' { Invoke-NexusPower }
Add-Command 'powerundo' 'Restore previous power plan during this session' 'Restaurar plan de energia anterior durante esta sesion' 'Repair' { Undo-NexusPower }
Add-Command 'sfcfix' 'Repair Windows protected files with explicit administrator consent' 'Reparar archivos protegidos de Windows con consentimiento de administrador' 'Repair' { Invoke-NexusWindowsRepair 'sfc' }
Add-Command 'imagecheck' 'Check Windows component store health without repairing it' 'Comprobar salud del almacen de componentes de Windows sin repararlo' 'Repair' { Invoke-NexusWindowsRepair 'check' }
Add-Command 'imagefix' 'Repair Windows component store with explicit administrator consent' 'Reparar almacen de componentes de Windows con consentimiento de administrador' 'Repair' { Invoke-NexusWindowsRepair 'dism' }
Add-Command 'gpulive' 'Sample actual Windows GPU engine utilization when available' 'Muestrear uso real de motores GPU si Windows lo ofrece' 'Performance' { Show-NexusGpu }
Add-Command 'nettrend' 'Monitor gateway and public latency across five windows' 'Supervisar latencia de puerta de enlace e Internet en cinco intervalos' 'WiFi' { for($i=1;$i -le 5;$i++){Paint ('Window / Intervalo '+$i); Show-NexusStability 3} }
Add-Command 'disktrend' 'Measure live disk read and write throughput' 'Medir lectura y escritura de disco en directo' 'Performance' { Show-NexusDiskTrend }
Add-Command 'hash' 'Calculate SHA256 of a user-selected local file' 'Calcular SHA256 de un archivo local seleccionado' 'Security' { $f=Read-Host 'Local file path / Ruta local'; if(Test-Path -LiteralPath $f -PathType Leaf){Get-FileHash -LiteralPath $f -Algorithm SHA256|Format-List}else{Paint 'File not found / Archivo no encontrado' Yellow} }
Add-Command 'check' 'Inspect network adapters and gateways' 'Revisar adaptadores y puertas de enlace' 'Core' { Get-NetIPConfiguration | Select-Object InterfaceAlias,IPv4Address,IPv4DefaultGateway | Format-List; Get-NetAdapter | Format-Table Name,Status,LinkSpeed }
Add-Command 'wifi' 'Show current Wi-Fi connection' 'Mostrar conexion Wi-Fi actual' 'Core' { netsh wlan show interfaces }
Add-Command 'scan' 'List visible Wi-Fi networks' 'Listar redes Wi-Fi visibles' 'Core' { netsh wlan show networks }
Add-Command 'ping' 'Test internet reachability' 'Comprobar conexion a Internet' 'Core' { ping.exe -n 3 1.1.1.1 }
Add-Command 'ip' 'Show IP configuration' 'Mostrar configuracion IP' 'Core' { ipconfig /all }
Add-Command 'dns' 'Show configured DNS servers' 'Mostrar servidores DNS configurados' 'Core' { Get-DnsClientServerAddress | Format-Table InterfaceAlias,AddressFamily,ServerAddresses -AutoSize }
Add-Command 'cpu' 'Show processor information' 'Mostrar informacion del procesador' 'Core' { Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors,MaxClockSpeed | Format-List }
Add-Command 'ram' 'Show total and free memory in GB' 'Mostrar memoria total y libre en GB' 'Core' { $o=Get-CimInstance Win32_OperatingSystem; [pscustomobject]@{TotalGB=[math]::Round($o.TotalVisibleMemorySize/1MB,2);FreeGB=[math]::Round($o.FreePhysicalMemory/1MB,2)} | Format-List }
Add-Command 'gpu' 'Show graphics adapters' 'Mostrar tarjetas graficas' 'Core' { Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,CurrentHorizontalResolution,CurrentVerticalResolution | Format-Table -AutoSize }
Add-Command 'disk' 'Show available disk space' 'Mostrar espacio disponible' 'Core' { Get-PSDrive -PSProvider FileSystem | Format-Table Name,Used,Free -AutoSize }
Add-Command 'os' 'Show Windows version' 'Mostrar version de Windows' 'Core' { Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,OSArchitecture | Format-List }
Add-Command 'proc' 'List processes by CPU time' 'Listar procesos por tiempo de CPU' 'Core' { Get-Process | Sort-Object CPU -Descending | Select-Object -First 15 Name,Id,CPU | Format-Table -AutoSize }
Add-Command 'net' 'Show local network traffic counters' 'Mostrar contadores de trafico local' 'Core' { netstat.exe -e }
Add-Command 'local' 'Test local loopback' 'Comprobar conexion local' 'Core' { ping.exe -n 3 127.0.0.1 }
Add-Command 'trace' 'Trace route to a public test address' 'Rastrear ruta a una direccion publica de prueba' 'Core' { tracert.exe -d -h 8 -w 500 1.1.1.1 }
Add-Command 'route' 'Show routing table' 'Mostrar tabla de rutas' 'Core' { route.exe print }
Add-Command 'ports' 'Show local network connections' 'Mostrar conexiones de red locales' 'Core' { netstat.exe -ano }
Add-Command 'mac' 'Show local adapter MAC addresses' 'Mostrar direcciones MAC de los adaptadores propios' 'Core' { getmac.exe /v }
Add-Command 'bat' 'Show battery information' 'Mostrar informacion de bateria' 'Core' { Get-CimInstance Win32_Battery | Select-Object Name,EstimatedChargeRemaining,BatteryStatus | Format-List }
Add-Command 'up' 'Show system uptime' 'Mostrar tiempo de actividad del sistema' 'Core' { New-TimeSpan -Start (Get-CimInstance Win32_OperatingSystem).LastBootUpTime | Format-List Days,Hours,Minutes,Seconds }
Add-Command 'drv' 'List installed drivers' 'Listar controladores instalados' 'Core' { driverquery.exe }
Add-Command 'svc' 'List running services' 'Listar servicios activos' 'Core' { Get-Service | Where-Object Status -eq Running | Format-Table Name,DisplayName -AutoSize }
Add-Command 'usb' 'List USB devices' 'Listar dispositivos USB' 'Core' { Get-CimInstance Win32_PnPEntity | Where-Object PNPDeviceID -like 'USB*' | Select-Object Name,Status | Format-Table -AutoSize }
Add-Command 'host' 'Show computer name' 'Mostrar nombre del equipo' 'Core' { hostname.exe }
Add-Command 'user' 'Show current Windows user' 'Mostrar usuario actual' 'Core' { whoami.exe }
Add-Command 'time' 'Show local date and time' 'Mostrar fecha y hora locales' 'Core' { Get-Date }
Add-Command 'matrix' 'Display full-screen animated Matrix rain; any key stops it' 'Mostrar lluvia Matrix animada; cualquier tecla la detiene' 'Core' '@matrix'
Add-Command 'cls' 'Redraw the dashboard' 'Redibujar el panel' 'Core' '@home'
Add-Command 'exit' 'Return to CMD' 'Volver a CMD' 'Core' '@exit'
Add-Command 'find' 'Search commands by name or bilingual description' 'Buscar comandos por nombre o descripcion bilingue' 'Core' '@find'
Add-Command 'about' 'Show version, architecture and limitations' 'Mostrar version, arquitectura y limites' 'Core' '@about'
Add-Command 'stats' 'Show actual catalog count and category totals' 'Mostrar numero real de comandos por categoria' 'Core' '@stats'
Add-Command 'speed' 'Set Matrix animation speed: slow, normal, fast' 'Ajustar velocidad Matrix: slow, normal, fast' 'Core' '@speed'
Add-Command 'theme' 'Set theme: green, cyan, amber' 'Cambiar tema: green, cyan, amber' 'Core' '@theme'
Add-Command 'adapter' 'Show network adapter link state' 'Mostrar estado de adaptadores de red' 'Network' { Get-NetAdapter | Format-Table Name,Status,LinkSpeed,MediaType }
Add-Command 'gw' 'Show default gateways' 'Mostrar puertas de enlace predeterminadas' 'Network' { Get-NetIPConfiguration | Select-Object InterfaceAlias,IPv4DefaultGateway,IPv6DefaultGateway | Format-List }
Add-Command 'ipv4' 'Show assigned IPv4 addresses' 'Mostrar direcciones IPv4 asignadas' 'Network' { Get-NetIPAddress -AddressFamily IPv4 | Format-Table InterfaceAlias,IPAddress,PrefixLength }
Add-Command 'ipv6' 'Show assigned IPv6 addresses' 'Mostrar direcciones IPv6 asignadas' 'Network' { Get-NetIPAddress -AddressFamily IPv6 | Format-Table InterfaceAlias,IPAddress,PrefixLength }
Add-Command 'dhcp' 'Show DHCP state' 'Mostrar estado de DHCP' 'Network' { Get-NetIPInterface -AddressFamily IPv4 | Format-Table InterfaceAlias,Dhcp,ConnectionState }
Add-Command 'resolve' 'Resolve example.com using DNS' 'Resolver example.com mediante DNS' 'Network' { Resolve-DnsName example.com | Format-Table Name,Type,IPAddress }
Add-Command 'wifiinfo' 'Show supported Wi-Fi driver capabilities' 'Mostrar capacidades del controlador Wi-Fi' 'Network' { netsh wlan show drivers }
Add-Command 'wifistate' 'Show wireless service status' 'Mostrar estado del servicio inalambrico' 'Network' { Get-Service WlanSvc | Format-List Name,Status,StartType }
Add-Command 'wifihelp' 'Explain safe Wi-Fi troubleshooting steps' 'Explicar pasos seguros de diagnostico Wi-Fi' 'Network' { Write-Host 'wifi: connection / conexion; scan: visible networks / redes visibles; check: gateway / puerta de enlace; ping: Internet; dns: DNS. Check airplane mode, router and Windows settings. / Revisa modo avion, router y configuracion.' }
Add-Command 'firewall' 'Show Windows firewall profile states' 'Mostrar estado de perfiles del cortafuegos' 'Network' { Get-NetFirewallProfile | Format-Table Name,Enabled }
Add-Command 'tcp' 'Show TCP connection state totals' 'Mostrar totales por estado TCP' 'Network' { Get-NetTCPConnection | Group-Object State | Sort-Object Count -Descending | Format-Table Name,Count }
Add-Command 'udp' 'Show local UDP endpoints' 'Mostrar extremos UDP locales' 'Network' { Get-NetUDPEndpoint | Select-Object -First 40 LocalAddress,LocalPort,OwningProcess | Format-Table }
Add-Command 'link' 'Show adapter link speed' 'Mostrar velocidad de enlace' 'Network' { Get-NetAdapter | Format-Table Name,LinkSpeed }
Add-Command 'rx' 'Show bytes received by adapter' 'Mostrar bytes recibidos por adaptador' 'Network' { Get-NetAdapterStatistics | Format-Table Name,ReceivedBytes }
Add-Command 'tx' 'Show bytes sent by adapter' 'Mostrar bytes enviados por adaptador' 'Network' { Get-NetAdapterStatistics | Format-Table Name,SentBytes }
Add-Command 'neterr' 'Show network packet errors' 'Mostrar errores de paquetes de red' 'Network' { Get-NetAdapterStatistics | Format-Table Name,ReceivedPacketErrors,OutboundPacketErrors }
Add-Command 'netdrop' 'Show discarded network packets' 'Mostrar paquetes de red descartados' 'Network' { Get-NetAdapterStatistics | Format-Table Name,ReceivedDiscardedPackets,OutboundDiscardedPackets }
Add-Command 'memtop' 'Show processes using most RAM' 'Mostrar procesos con mayor uso de RAM' 'Network' { Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 15 Name,Id,@{n='MB';e={[math]::Round($_.WorkingSet64/1MB)}} | Format-Table }
Add-Command 'threads' 'Show processes with most threads' 'Mostrar procesos con mas hilos' 'Utilities' { Get-Process | Sort-Object {$_.Threads.Count} -Descending | Select-Object -First 15 Name,Id,@{n='Threads';e={$_.Threads.Count}} | Format-Table }
Add-Command 'handles' 'Show processes with most handles' 'Mostrar procesos con mas identificadores' 'Utilities' { Get-Process | Sort-Object HandleCount -Descending | Select-Object -First 15 Name,Id,HandleCount | Format-Table }
Add-Command 'proccount' 'Count running processes' 'Contar procesos en ejecucion' 'Utilities' { (Get-Process).Count }
Add-Command 'stopped' 'List stopped services' 'Listar servicios detenidos' 'Utilities' { Get-Service | Where-Object Status -eq Stopped | Select-Object -First 50 Name,DisplayName | Format-Table }
Add-Command 'svcauto' 'List automatic services' 'Listar servicios de inicio automatico' 'Utilities' { Get-CimInstance Win32_Service -Filter "StartMode='Auto'" | Select-Object -First 50 Name,State | Format-Table }
Add-Command 'vol' 'List storage volumes' 'Listar volumenes de almacenamiento' 'Utilities' { Get-Volume | Format-Table DriveLetter,FileSystemLabel,FileSystem,HealthStatus,SizeRemaining,Size }
Add-Command 'part' 'List disk partitions' 'Listar particiones de disco' 'Utilities' { Get-Partition | Format-Table DiskNumber,PartitionNumber,DriveLetter,Size,Type }
Add-Command 'physical' 'Show physical disk health' 'Mostrar salud de discos fisicos' 'Utilities' { Get-PhysicalDisk | Format-Table FriendlyName,MediaType,HealthStatus,OperationalStatus,Size }
Add-Command 'diskpct' 'Show percentage of free disk space' 'Mostrar porcentaje de espacio libre' 'Utilities' { Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select-Object DeviceID,@{n='FreePercent';e={if($_.Size){[math]::Round(100*$_.FreeSpace/$_.Size,1)}}} | Format-Table }
Add-Command 'mempercent' 'Show used memory percentage' 'Mostrar porcentaje de memoria usada' 'Utilities' { $o=Get-CimInstance Win32_OperatingSystem; [math]::Round(100*(1-$o.FreePhysicalMemory/$o.TotalVisibleMemorySize),1) }
Add-Command 'cpuusage' 'Show CPU load estimate' 'Mostrar estimacion de carga CPU' 'Utilities' { Get-CimInstance Win32_Processor | Format-Table Name,LoadPercentage }
Add-Command 'page' 'Show page file usage' 'Mostrar uso del archivo de paginacion' 'Utilities' { Get-CimInstance Win32_PageFileUsage | Format-Table Name,AllocatedBaseSize,CurrentUsage,PeakUsage }
Add-Command 'board' 'Show motherboard information' 'Mostrar informacion de placa base' 'Utilities' { Get-CimInstance Win32_BaseBoard | Select-Object Manufacturer,Product,Version | Format-List }
Add-Command 'bios' 'Show BIOS version and vendor' 'Mostrar version y fabricante de BIOS' 'Utilities' { Get-CimInstance Win32_BIOS | Select-Object Manufacturer,SMBIOSBIOSVersion,ReleaseDate | Format-List }
Add-Command 'screen' 'Show active screen resolution' 'Mostrar resolucion activa' 'Utilities' { Get-CimInstance Win32_VideoController | Format-Table Name,CurrentHorizontalResolution,CurrentVerticalResolution,CurrentRefreshRate }
Add-Command 'sound' 'List sound devices' 'Listar dispositivos de sonido' 'Utilities' { Get-CimInstance Win32_SoundDevice | Format-Table Name,Status }
Add-Command 'printer' 'List installed printers' 'Listar impresoras instaladas' 'Utilities' { Get-CimInstance Win32_Printer | Format-Table Name,Default,PrinterStatus }
Add-Command 'keyboard' 'List keyboard devices' 'Listar teclados' 'Utilities' { Get-CimInstance Win32_Keyboard | Format-Table Name,Status }
Add-Command 'mouse' 'List pointing devices' 'Listar dispositivos apuntadores' 'Utilities' { Get-CimInstance Win32_PointingDevice | Format-Table Name,Status }
Add-Command 'power' 'Show active power plan' 'Mostrar plan de energia activo' 'Utilities' { powercfg.exe /getactivescheme }
Add-Command 'sleep' 'Show available sleep states' 'Mostrar estados de suspension disponibles' 'Utilities' { powercfg.exe /a }
Add-Command 'updates' 'List recently installed Windows hotfixes' 'Listar actualizaciones de Windows recientes' 'Utilities' { Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 15 HotFixID,Description,InstalledOn | Format-Table }
Add-Command 'errors' 'Show recent Windows system error summaries' 'Mostrar resumenes de errores recientes del sistema' 'Utilities' { Get-WinEvent -FilterHashtable @{LogName='System';Level=2} -MaxEvents 10 | Format-Table TimeCreated,Id,ProviderName -AutoSize }
Add-Command 'warnings' 'Show recent system warning summaries' 'Mostrar resumenes de advertencias recientes del sistema' 'Utilities' { Get-WinEvent -FilterHashtable @{LogName='System';Level=3} -MaxEvents 10 | Format-Table TimeCreated,Id,ProviderName -AutoSize }
Add-Command 'culture' 'Show current regional format' 'Mostrar formato regional actual' 'Utilities' { Get-Culture | Format-List Name,DisplayName }
Add-Command 'zone' 'Show current time zone' 'Mostrar zona horaria actual' 'Utilities' { Get-TimeZone | Format-List Id,DisplayName,BaseUtcOffset }
Add-Command 'utc' 'Show current UTC time' 'Mostrar hora UTC actual' 'Utilities' { [DateTime]::UtcNow.ToString('u') }
Add-Command 'psver' 'Show PowerShell version' 'Mostrar version de PowerShell' 'Utilities' { $PSVersionTable | Out-String }
Add-Command 'modules' 'List loaded PowerShell modules' 'Listar modulos PowerShell cargados' 'Utilities' { Get-Module | Format-Table Name,Version }
Add-Command 'apps' 'List Windows Store apps for current user' 'Listar aplicaciones de Store del usuario actual' 'Utilities' { Get-AppxPackage | Select-Object -First 40 Name,Version | Format-Table }
Add-Command 'directx' 'Show graphics driver model information' 'Mostrar informacion del controlador grafico' 'Utilities' { Get-CimInstance Win32_VideoController | Format-Table Name,VideoProcessor,DriverVersion }
Add-Command 'arch' 'Show system architecture' 'Mostrar arquitectura del sistema' 'Utilities' { [Environment]::Is64BitOperatingSystem; $env:PROCESSOR_ARCHITECTURE }
Add-Command 'cores' 'Show physical and logical core counts' 'Mostrar nucleos fisicos y logicos' 'Utilities' { Get-CimInstance Win32_Processor | Format-Table Name,NumberOfCores,NumberOfLogicalProcessors }
Add-Command 'devices' 'List devices reporting errors' 'Listar dispositivos que notifican errores' 'Utilities' { Get-CimInstance Win32_PnPEntity | Where-Object {$_.ConfigManagerErrorCode -gt 0} | Select-Object Name,ConfigManagerErrorCode | Format-Table }
Add-Command 'monitor' 'Show attached monitor devices' 'Mostrar monitores conectados' 'Utilities' { Get-CimInstance Win32_DesktopMonitor | Format-Table Name,MonitorManufacturer,Status }
Add-Command 'timezone' 'Show UTC offset in hours' 'Mostrar diferencia horaria respecto a UTC' 'Utilities' { (Get-TimeZone).BaseUtcOffset.TotalHours }
Add-Command 'netcount' 'Count network adapters by status' 'Contar adaptadores de red por estado' 'Utilities' { Get-NetAdapter | Group-Object Status | Format-Table Name,Count }
Add-Command 'ramsticks' 'Show installed RAM modules' 'Mostrar modulos de RAM instalados' 'Utilities' { Get-CimInstance Win32_PhysicalMemory | Select-Object BankLabel,Manufacturer,@{n='GB';e={[math]::Round($_.Capacity/1GB,2)}},Speed | Format-Table }
Add-Command 'diskmodel' 'Show disk model and capacity' 'Mostrar modelo y capacidad de discos' 'Utilities' { Get-CimInstance Win32_DiskDrive | Select-Object Model,MediaType,@{n='GB';e={[math]::Round($_.Size/1GB,2)}} | Format-Table }
Add-Command 'sys' 'Show system manufacturer and model' 'Mostrar fabricante y modelo del equipo' 'Utilities' { Get-CimInstance Win32_ComputerSystem | Format-List Manufacturer,Model,SystemType }
Add-Command 'res' 'Show screen size in pixels' 'Mostrar tamano de pantalla en pixeles' 'Utilities' { Add-Type -AssemblyName System.Windows.Forms; [Windows.Forms.Screen]::AllScreens | Select-Object DeviceName,Bounds,Primary | Format-Table }
Add-Command 'refresh' 'Show reported display refresh rates' 'Mostrar frecuencias de refresco notificadas' 'Utilities' { Get-CimInstance Win32_VideoController | Format-Table Name,CurrentRefreshRate,MinRefreshRate,MaxRefreshRate }
Add-Command 'taskcpu' 'Show CPU time of the current shell' 'Mostrar tiempo de CPU de la consola actual' 'Utilities' { Get-Process -Id $PID | Format-List Name,CPU,Id }
Add-Command 'random' 'Generate a random number from 0 to 999999' 'Generar un numero aleatorio entre 0 y 999999' 'Utilities' { Get-Random -Maximum 1000000 }
Add-Command 'coin' 'Flip a virtual coin' 'Lanzar una moneda virtual' 'Utilities' { Get-Random -InputObject @('Heads / Cara','Tails / Cruz') }
Add-Command 'dice' 'Roll a six-sided virtual die' 'Lanzar un dado virtual de seis caras' 'Utilities' { Get-Random -Minimum 1 -Maximum 7 }
Add-Command 'hex' 'Display a random hexadecimal number' 'Mostrar un numero hexadecimal aleatorio' 'Utilities' { '{0:X8}' -f (Get-Random -Maximum 2147483647) }
Add-Command 'binary' 'Display a random 16-bit binary number' 'Mostrar numero binario aleatorio de 16 bits' 'Utilities' { [Convert]::ToString((Get-Random -Maximum 65536),2).PadLeft(16,'0') }
Add-Command 'uuid' 'Generate a random unique identifier' 'Generar identificador unico aleatorio' 'Utilities' { [guid]::NewGuid().ToString() }
Add-Command 'stopwatch' 'Measure elapsed time until Enter' 'Medir tiempo transcurrido hasta pulsar Enter' 'Utilities' { $sw=[Diagnostics.Stopwatch]::StartNew(); [void](Read-Host 'Press Enter / Pulsa Enter'); $sw.Stop(); $sw.Elapsed }
Add-Command 'ascii' 'Display printable ASCII characters' 'Mostrar caracteres ASCII imprimibles' 'Utilities' { 32..126 | ForEach-Object {'{0,3}  {1}' -f $_,[char]$_} }
Add-Command 'colors' 'Show console color palette' 'Mostrar paleta de colores de consola' 'Utilities' { [Enum]::GetValues([ConsoleColor]) | ForEach-Object {Write-Host $_ -ForegroundColor $_} }
Add-Command 'calendar' 'Show dates for the current month' 'Mostrar fechas del mes actual' 'Utilities' { $d=Get-Date -Day 1; 0..([DateTime]::DaysInMonth($d.Year,$d.Month)-1) | ForEach-Object {$d.AddDays($_).ToString('ddd dd MMM')} }
Add-Command 'calc' 'Calculate an arithmetic expression with two numbers' 'Calcular una operacion aritmetica con dos numeros' 'Utilities' '@calc'
Add-Field 'pp1' 'Show CPU performance counters: processor usage percent' 'Mostrar contadores de rendimiento CPU: porcentaje de uso' 'CPU performance counters' 'Win32_PerfFormattedData_PerfOS_Processor' 'PercentProcessorTime'
Add-Field 'pmem1' 'Show memory performance counters: available MB' 'Mostrar contadores de memoria: MB disponibles' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'AvailableMBytes'
Add-Field 'pio1' 'Show disk performance counters: reads per second' 'Mostrar contadores de disco: lecturas por segundo' 'disk performance counters' 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' 'DiskReadsPersec'
Add-Field 'pn1' 'Show network performance counters: received bytes per second' 'Mostrar contadores de red: bytes recibidos por segundo' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'BytesReceivedPersec'
Add-Field 'ps1' 'Show system performance counters: process count' 'Mostrar contadores de sistema: numero de procesos' 'system performance counters' 'Win32_PerfFormattedData_PerfOS_System' 'Processes'
Add-Field 'n1' 'Show network adapter: name' 'Mostrar adaptador de red: nombre' 'network adapter' 'Win32_NetworkAdapter' 'Name'
Add-Field 'nc1' 'Show network configuration: description' 'Mostrar configuracion de red: descripcion' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'Description'
Add-Field 'c1' 'Show CPU: model' 'Mostrar CPU: modelo' 'CPU' 'Win32_Processor' 'Name'
Add-Field 'm1' 'Show RAM module: capacity bytes' 'Mostrar modulo RAM: capacidad en bytes' 'RAM module' 'Win32_PhysicalMemory' 'Capacity'
Add-Field 'g1' 'Show GPU: model' 'Mostrar GPU: modelo' 'GPU' 'Win32_VideoController' 'Name'
Add-Field 'd1' 'Show physical disk: model' 'Mostrar disco fisico: modelo' 'physical disk' 'Win32_DiskDrive' 'Model'
Add-Field 'l1' 'Show logical drive: drive letter' 'Mostrar unidad logica: letra de unidad' 'logical drive' 'Win32_LogicalDisk' 'DeviceID'
Add-Field 'w1' 'Show Windows: edition' 'Mostrar Windows: edicion' 'Windows' 'Win32_OperatingSystem' 'Caption'
Add-Field 's1' 'Show computer: manufacturer' 'Mostrar equipo: fabricante' 'computer' 'Win32_ComputerSystem' 'Manufacturer'
Add-Field 'p1' 'Show partition: disk index' 'Mostrar particion: indice del disco' 'partition' 'Win32_DiskPartition' 'DiskIndex'
Add-Field 'b1' 'Show BIOS: manufacturer' 'Mostrar BIOS: fabricante' 'BIOS' 'Win32_BIOS' 'Manufacturer'
Add-Field 'mb1' 'Show motherboard: manufacturer' 'Mostrar placa base: fabricante' 'motherboard' 'Win32_BaseBoard' 'Manufacturer'
Add-Field 'bt1' 'Show battery: name' 'Mostrar bateria: nombre' 'battery' 'Win32_Battery' 'Name'
Add-Field 'dm1' 'Show monitor: name' 'Mostrar monitor: nombre' 'monitor' 'Win32_DesktopMonitor' 'Name'
Add-Field 'au1' 'Show sound device: name' 'Mostrar dispositivo de sonido: nombre' 'sound device' 'Win32_SoundDevice' 'Name'
Add-Field 'pr1' 'Show printer: name' 'Mostrar impresora: nombre' 'printer' 'Win32_Printer' 'Name'
Add-Field 'kb1' 'Show keyboard: name' 'Mostrar teclado: nombre' 'keyboard' 'Win32_Keyboard' 'Name'
Add-Field 'ms1' 'Show pointing device: name' 'Mostrar dispositivo apuntador: nombre' 'pointing device' 'Win32_PointingDevice' 'Name'
Add-Field 'pf1' 'Show page file: path' 'Mostrar archivo de paginacion: ruta' 'page file' 'Win32_PageFileUsage' 'Name'
Add-Field 'pm1' 'Show RAM array: slot count' 'Mostrar conjunto de RAM: numero de ranuras' 'RAM array' 'Win32_PhysicalMemoryArray' 'MemoryDevices'
Add-Field 'vc1' 'Show display driver: installed display drivers' 'Mostrar controlador de pantalla: controladores de pantalla instalados' 'display driver' 'Win32_VideoController' 'InstalledDisplayDrivers'
Add-Field 'ud1' 'Show USB controller: name' 'Mostrar controlador USB: nombre' 'USB controller' 'Win32_USBController' 'Name'
Add-Field 'tz1' 'Show time zone: caption' 'Mostrar zona horaria: descripcion' 'time zone' 'Win32_TimeZone' 'Caption'
Add-Field 'cd1' 'Show optical drive: name' 'Mostrar unidad optica: nombre' 'optical drive' 'Win32_CDROMDrive' 'Name'
Add-Field 'pd1' 'Show PnP devices: name' 'Mostrar dispositivos PnP: nombre' 'PnP devices' 'Win32_PnPEntity' 'Name'
Add-Field 'sd1' 'Show system drivers: service name' 'Mostrar controladores del sistema: nombre del servicio' 'system drivers' 'Win32_SystemDriver' 'Name'
Add-Field 'sv1' 'Show services: service name' 'Mostrar servicios: nombre de servicio' 'services' 'Win32_Service' 'Name'
Add-Field 'ch1' 'Show chassis: manufacturer' 'Mostrar chasis: fabricante' 'chassis' 'Win32_SystemEnclosure' 'Manufacturer'
Add-Field 'ca1' 'Show cache memory: name' 'Mostrar memoria cache: nombre' 'cache memory' 'Win32_CacheMemory' 'Name'
Add-Field 'fa1' 'Show fan: name' 'Mostrar ventilador: nombre' 'fan' 'Win32_Fan' 'Name'
Add-Field 'tp1' 'Show temperature probe: name' 'Mostrar sensor de temperatura: nombre' 'temperature probe' 'Win32_TemperatureProbe' 'Name'
Add-Field 'pp2' 'Show CPU performance counters: idle percent' 'Mostrar contadores de rendimiento CPU: porcentaje inactivo' 'CPU performance counters' 'Win32_PerfFormattedData_PerfOS_Processor' 'PercentIdleTime'
Add-Field 'pmem2' 'Show memory performance counters: committed bytes' 'Mostrar contadores de memoria: bytes comprometidos' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'CommittedBytes'
Add-Field 'pio2' 'Show disk performance counters: writes per second' 'Mostrar contadores de disco: escrituras por segundo' 'disk performance counters' 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' 'DiskWritesPersec'
Add-Field 'pn2' 'Show network performance counters: sent bytes per second' 'Mostrar contadores de red: bytes enviados por segundo' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'BytesSentPersec'
Add-Field 'ps2' 'Show system performance counters: thread count' 'Mostrar contadores de sistema: numero de hilos' 'system performance counters' 'Win32_PerfFormattedData_PerfOS_System' 'Threads'
Add-Field 'n2' 'Show network adapter: connection label' 'Mostrar adaptador de red: nombre de conexion' 'network adapter' 'Win32_NetworkAdapter' 'NetConnectionID'
Add-Field 'nc2' 'Show network configuration: DHCP enabled' 'Mostrar configuracion de red: DHCP habilitado' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'DHCPEnabled'
Add-Field 'c2' 'Show CPU: manufacturer' 'Mostrar CPU: fabricante' 'CPU' 'Win32_Processor' 'Manufacturer'
Add-Field 'm2' 'Show RAM module: rated speed' 'Mostrar modulo RAM: velocidad nominal' 'RAM module' 'Win32_PhysicalMemory' 'Speed'
Add-Field 'g2' 'Show GPU: video processor' 'Mostrar GPU: procesador de video' 'GPU' 'Win32_VideoController' 'VideoProcessor'
Add-Field 'd2' 'Show physical disk: manufacturer' 'Mostrar disco fisico: fabricante' 'physical disk' 'Win32_DiskDrive' 'Manufacturer'
Add-Field 'l2' 'Show logical drive: file system' 'Mostrar unidad logica: sistema de archivos' 'logical drive' 'Win32_LogicalDisk' 'FileSystem'
Add-Field 'w2' 'Show Windows: version' 'Mostrar Windows: version' 'Windows' 'Win32_OperatingSystem' 'Version'
Add-Field 's2' 'Show computer: model' 'Mostrar equipo: modelo' 'computer' 'Win32_ComputerSystem' 'Model'
Add-Field 'p2' 'Show partition: partition index' 'Mostrar particion: indice de particion' 'partition' 'Win32_DiskPartition' 'Index'
Add-Field 'b2' 'Show BIOS: name' 'Mostrar BIOS: nombre' 'BIOS' 'Win32_BIOS' 'Name'
Add-Field 'mb2' 'Show motherboard: model' 'Mostrar placa base: modelo' 'motherboard' 'Win32_BaseBoard' 'Product'
Add-Field 'bt2' 'Show battery: charge percent' 'Mostrar bateria: porcentaje de carga' 'battery' 'Win32_Battery' 'EstimatedChargeRemaining'
Add-Field 'dm2' 'Show monitor: manufacturer' 'Mostrar monitor: fabricante' 'monitor' 'Win32_DesktopMonitor' 'MonitorManufacturer'
Add-Field 'au2' 'Show sound device: manufacturer' 'Mostrar dispositivo de sonido: fabricante' 'sound device' 'Win32_SoundDevice' 'Manufacturer'
Add-Field 'pr2' 'Show printer: driver name' 'Mostrar impresora: nombre del controlador' 'printer' 'Win32_Printer' 'DriverName'
Add-Field 'kb2' 'Show keyboard: description' 'Mostrar teclado: descripcion' 'keyboard' 'Win32_Keyboard' 'Description'
Add-Field 'ms2' 'Show pointing device: manufacturer' 'Mostrar dispositivo apuntador: fabricante' 'pointing device' 'Win32_PointingDevice' 'Manufacturer'
Add-Field 'pf2' 'Show page file: allocated MB' 'Mostrar archivo de paginacion: MB asignados' 'page file' 'Win32_PageFileUsage' 'AllocatedBaseSize'
Add-Field 'pm2' 'Show RAM array: maximum capacity KB' 'Mostrar conjunto de RAM: capacidad maxima KB' 'RAM array' 'Win32_PhysicalMemoryArray' 'MaxCapacity'
Add-Field 'vc2' 'Show display driver: INF filename' 'Mostrar controlador de pantalla: nombre de INF' 'display driver' 'Win32_VideoController' 'InfFilename'
Add-Field 'ud2' 'Show USB controller: manufacturer' 'Mostrar controlador USB: fabricante' 'USB controller' 'Win32_USBController' 'Manufacturer'
Add-Field 'tz2' 'Show time zone: offset minutes' 'Mostrar zona horaria: desfase en minutos' 'time zone' 'Win32_TimeZone' 'Bias'
Add-Field 'cd2' 'Show optical drive: drive letter' 'Mostrar unidad optica: letra de unidad' 'optical drive' 'Win32_CDROMDrive' 'Drive'
Add-Field 'pd2' 'Show PnP devices: manufacturer' 'Mostrar dispositivos PnP: fabricante' 'PnP devices' 'Win32_PnPEntity' 'Manufacturer'
Add-Field 'sd2' 'Show system drivers: display name' 'Mostrar controladores del sistema: nombre visible' 'system drivers' 'Win32_SystemDriver' 'DisplayName'
Add-Field 'sv2' 'Show services: display name' 'Mostrar servicios: nombre visible' 'services' 'Win32_Service' 'DisplayName'
Add-Field 'ch2' 'Show chassis: model' 'Mostrar chasis: modelo' 'chassis' 'Win32_SystemEnclosure' 'Model'
Add-Field 'ca2' 'Show cache memory: installed KB' 'Mostrar memoria cache: KB instalados' 'cache memory' 'Win32_CacheMemory' 'InstalledSize'
Add-Field 'fa2' 'Show fan: desired speed' 'Mostrar ventilador: velocidad deseada' 'fan' 'Win32_Fan' 'DesiredSpeed'
Add-Field 'tp2' 'Show temperature probe: reported reading' 'Mostrar sensor de temperatura: lectura notificada' 'temperature probe' 'Win32_TemperatureProbe' 'CurrentReading'
Add-Field 'pp3' 'Show CPU performance counters: user time percent' 'Mostrar contadores de rendimiento CPU: porcentaje en modo usuario' 'CPU performance counters' 'Win32_PerfFormattedData_PerfOS_Processor' 'PercentUserTime'
Add-Field 'pmem3' 'Show memory performance counters: commit limit' 'Mostrar contadores de memoria: limite de memoria comprometida' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'CommitLimit'
Add-Field 'pio3' 'Show disk performance counters: read bytes per second' 'Mostrar contadores de disco: bytes leidos por segundo' 'disk performance counters' 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' 'DiskReadBytesPersec'
Add-Field 'pn3' 'Show network performance counters: total bytes per second' 'Mostrar contadores de red: bytes totales por segundo' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'BytesTotalPersec'
Add-Field 'ps3' 'Show system performance counters: processor queue length' 'Mostrar contadores de sistema: longitud de cola de CPU' 'system performance counters' 'Win32_PerfFormattedData_PerfOS_System' 'ProcessorQueueLength'
Add-Field 'n3' 'Show network adapter: adapter type' 'Mostrar adaptador de red: tipo de adaptador' 'network adapter' 'Win32_NetworkAdapter' 'AdapterType'
Add-Field 'nc3' 'Show network configuration: DHCP server' 'Mostrar configuracion de red: servidor DHCP' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'DHCPServer'
Add-Field 'c3' 'Show CPU: physical cores' 'Mostrar CPU: nucleos fisicos' 'CPU' 'Win32_Processor' 'NumberOfCores'
Add-Field 'm3' 'Show RAM module: configured speed' 'Mostrar modulo RAM: velocidad configurada' 'RAM module' 'Win32_PhysicalMemory' 'ConfiguredClockSpeed'
Add-Field 'g3' 'Show GPU: vendor' 'Mostrar GPU: fabricante' 'GPU' 'Win32_VideoController' 'AdapterCompatibility'
Add-Field 'd3' 'Show physical disk: capacity bytes' 'Mostrar disco fisico: capacidad en bytes' 'physical disk' 'Win32_DiskDrive' 'Size'
Add-Field 'l3' 'Show logical drive: capacity bytes' 'Mostrar unidad logica: capacidad en bytes' 'logical drive' 'Win32_LogicalDisk' 'Size'
Add-Field 'w3' 'Show Windows: build number' 'Mostrar Windows: numero de compilacion' 'Windows' 'Win32_OperatingSystem' 'BuildNumber'
Add-Field 's3' 'Show computer: system type' 'Mostrar equipo: tipo de sistema' 'computer' 'Win32_ComputerSystem' 'SystemType'
Add-Field 'p3' 'Show partition: name' 'Mostrar particion: nombre' 'partition' 'Win32_DiskPartition' 'Name'
Add-Field 'b3' 'Show BIOS: version' 'Mostrar BIOS: version' 'BIOS' 'Win32_BIOS' 'Version'
Add-Field 'mb3' 'Show motherboard: version' 'Mostrar placa base: version' 'motherboard' 'Win32_BaseBoard' 'Version'
Add-Field 'bt3' 'Show battery: estimated runtime minutes' 'Mostrar bateria: autonomia estimada en minutos' 'battery' 'Win32_Battery' 'EstimatedRunTime'
Add-Field 'dm3' 'Show monitor: type' 'Mostrar monitor: tipo' 'monitor' 'Win32_DesktopMonitor' 'MonitorType'
Add-Field 'au3' 'Show sound device: product name' 'Mostrar dispositivo de sonido: nombre de producto' 'sound device' 'Win32_SoundDevice' 'ProductName'
Add-Field 'pr3' 'Show printer: port name' 'Mostrar impresora: nombre de puerto' 'printer' 'Win32_Printer' 'PortName'
Add-Field 'kb3' 'Show keyboard: layout' 'Mostrar teclado: distribucion' 'keyboard' 'Win32_Keyboard' 'Layout'
Add-Field 'ms3' 'Show pointing device: button count' 'Mostrar dispositivo apuntador: numero de botones' 'pointing device' 'Win32_PointingDevice' 'NumberOfButtons'
Add-Field 'pf3' 'Show page file: current MB' 'Mostrar archivo de paginacion: MB actuales' 'page file' 'Win32_PageFileUsage' 'CurrentUsage'
Add-Field 'pm3' 'Show RAM array: extended maximum capacity KB' 'Mostrar conjunto de RAM: capacidad maxima ampliada KB' 'RAM array' 'Win32_PhysicalMemoryArray' 'MaxCapacityEx'
Add-Field 'vc3' 'Show display driver: INF section' 'Mostrar controlador de pantalla: seccion INF' 'display driver' 'Win32_VideoController' 'InfSection'
Add-Field 'ud3' 'Show USB controller: protocol code' 'Mostrar controlador USB: codigo de protocolo' 'USB controller' 'Win32_USBController' 'ProtocolSupported'
Add-Field 'tz3' 'Show time zone: standard name' 'Mostrar zona horaria: nombre estandar' 'time zone' 'Win32_TimeZone' 'StandardName'
Add-Field 'cd3' 'Show optical drive: manufacturer' 'Mostrar unidad optica: fabricante' 'optical drive' 'Win32_CDROMDrive' 'Manufacturer'
Add-Field 'pd3' 'Show PnP devices: device class' 'Mostrar dispositivos PnP: clase de dispositivo' 'PnP devices' 'Win32_PnPEntity' 'PNPClass'
Add-Field 'sd3' 'Show system drivers: state' 'Mostrar controladores del sistema: estado' 'system drivers' 'Win32_SystemDriver' 'State'
Add-Field 'sv3' 'Show services: state' 'Mostrar servicios: estado' 'services' 'Win32_Service' 'State'
Add-Field 'ch3' 'Show chassis: name' 'Mostrar chasis: nombre' 'chassis' 'Win32_SystemEnclosure' 'Name'
Add-Field 'ca3' 'Show cache memory: maximum KB' 'Mostrar memoria cache: KB maximos' 'cache memory' 'Win32_CacheMemory' 'MaxCacheSize'
Add-Field 'fa3' 'Show fan: variable speed support' 'Mostrar ventilador: compatibilidad de velocidad variable' 'fan' 'Win32_Fan' 'VariableSpeed'
Add-Field 'tp3' 'Show temperature probe: maximum readable value' 'Mostrar sensor de temperatura: valor maximo legible' 'temperature probe' 'Win32_TemperatureProbe' 'MaxReadable'
Add-Field 'pp4' 'Show CPU performance counters: kernel time percent' 'Mostrar contadores de rendimiento CPU: porcentaje en modo nucleo' 'CPU performance counters' 'Win32_PerfFormattedData_PerfOS_Processor' 'PercentPrivilegedTime'
Add-Field 'pmem4' 'Show memory performance counters: committed usage percent' 'Mostrar contadores de memoria: porcentaje comprometido' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'PercentCommittedBytesInUse'
Add-Field 'pio4' 'Show disk performance counters: written bytes per second' 'Mostrar contadores de disco: bytes escritos por segundo' 'disk performance counters' 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' 'DiskWriteBytesPersec'
Add-Field 'pn4' 'Show network performance counters: received packets per second' 'Mostrar contadores de red: paquetes recibidos por segundo' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'PacketsReceivedPersec'
Add-Field 'ps4' 'Show system performance counters: context switches per second' 'Mostrar contadores de sistema: cambios de contexto por segundo' 'system performance counters' 'Win32_PerfFormattedData_PerfOS_System' 'ContextSwitchesPersec'
Add-Field 'n4' 'Show network adapter: manufacturer' 'Mostrar adaptador de red: fabricante' 'network adapter' 'Win32_NetworkAdapter' 'Manufacturer'
Add-Field 'nc4' 'Show network configuration: lease start' 'Mostrar configuracion de red: inicio de concesion' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'DHCPLeaseObtained'
Add-Field 'c4' 'Show CPU: enabled cores' 'Mostrar CPU: nucleos habilitados' 'CPU' 'Win32_Processor' 'NumberOfEnabledCore'
Add-Field 'm4' 'Show RAM module: manufacturer' 'Mostrar modulo RAM: fabricante' 'RAM module' 'Win32_PhysicalMemory' 'Manufacturer'
Add-Field 'g4' 'Show GPU: reported video memory bytes (may be capped)' 'Mostrar GPU: memoria de video notificada en bytes (puede estar limitada)' 'GPU' 'Win32_VideoController' 'AdapterRAM'
Add-Field 'd4' 'Show physical disk: media type' 'Mostrar disco fisico: tipo de medio' 'physical disk' 'Win32_DiskDrive' 'MediaType'
Add-Field 'l4' 'Show logical drive: free bytes' 'Mostrar unidad logica: bytes libres' 'logical drive' 'Win32_LogicalDisk' 'FreeSpace'
Add-Field 'w4' 'Show Windows: architecture' 'Mostrar Windows: arquitectura' 'Windows' 'Win32_OperatingSystem' 'OSArchitecture'
Add-Field 's4' 'Show computer: physical memory bytes' 'Mostrar equipo: memoria fisica en bytes' 'computer' 'Win32_ComputerSystem' 'TotalPhysicalMemory'
Add-Field 'p4' 'Show partition: capacity bytes' 'Mostrar particion: capacidad en bytes' 'partition' 'Win32_DiskPartition' 'Size'
Add-Field 'b4' 'Show BIOS: SMBIOS BIOS version' 'Mostrar BIOS: version BIOS SMBIOS' 'BIOS' 'Win32_BIOS' 'SMBIOSBIOSVersion'
Add-Field 'mb4' 'Show motherboard: name' 'Mostrar placa base: nombre' 'motherboard' 'Win32_BaseBoard' 'Name'
Add-Field 'bt4' 'Show battery: state code' 'Mostrar bateria: codigo de estado' 'battery' 'Win32_Battery' 'BatteryStatus'
Add-Field 'dm4' 'Show monitor: reported width' 'Mostrar monitor: ancho notificado' 'monitor' 'Win32_DesktopMonitor' 'ScreenWidth'
Add-Field 'au4' 'Show sound device: status' 'Mostrar dispositivo de sonido: estado' 'sound device' 'Win32_SoundDevice' 'Status'
Add-Field 'pr4' 'Show printer: default printer flag' 'Mostrar impresora: indicador de impresora predeterminada' 'printer' 'Win32_Printer' 'Default'
Add-Field 'kb4' 'Show keyboard: function key count' 'Mostrar teclado: numero de teclas de funcion' 'keyboard' 'Win32_Keyboard' 'NumberOfFunctionKeys'
Add-Field 'ms4' 'Show pointing device: pointing type code' 'Mostrar dispositivo apuntador: codigo de tipo' 'pointing device' 'Win32_PointingDevice' 'PointingType'
Add-Field 'pf4' 'Show page file: peak MB' 'Mostrar archivo de paginacion: MB maximos' 'page file' 'Win32_PageFileUsage' 'PeakUsage'
Add-Field 'pm4' 'Show RAM array: error correction code' 'Mostrar conjunto de RAM: codigo de correccion de errores' 'RAM array' 'Win32_PhysicalMemoryArray' 'MemoryErrorCorrection'
Add-Field 'vc4' 'Show display driver: device error code' 'Mostrar controlador de pantalla: codigo de error del dispositivo' 'display driver' 'Win32_VideoController' 'ConfigManagerErrorCode'
Add-Field 'ud4' 'Show USB controller: maximum devices' 'Mostrar controlador USB: numero maximo de dispositivos' 'USB controller' 'Win32_USBController' 'MaxNumberControlled'
Add-Field 'tz4' 'Show time zone: daylight name' 'Mostrar zona horaria: nombre de verano' 'time zone' 'Win32_TimeZone' 'DaylightName'
Add-Field 'cd4' 'Show optical drive: media loaded flag' 'Mostrar unidad optica: indicador de medio insertado' 'optical drive' 'Win32_CDROMDrive' 'MediaLoaded'
Add-Field 'pd4' 'Show PnP devices: driver service' 'Mostrar dispositivos PnP: servicio del controlador' 'PnP devices' 'Win32_PnPEntity' 'Service'
Add-Field 'sd4' 'Show system drivers: start mode' 'Mostrar controladores del sistema: modo de inicio' 'system drivers' 'Win32_SystemDriver' 'StartMode'
Add-Field 'sv4' 'Show services: start mode' 'Mostrar servicios: modo de inicio' 'services' 'Win32_Service' 'StartMode'
Add-Field 'ch4' 'Show chassis: chassis type codes' 'Mostrar chasis: codigos de tipo de chasis' 'chassis' 'Win32_SystemEnclosure' 'ChassisTypes'
Add-Field 'ca4' 'Show cache memory: cache level code' 'Mostrar memoria cache: codigo de nivel' 'cache memory' 'Win32_CacheMemory' 'Level'
Add-Field 'fa4' 'Show fan: active cooling flag' 'Mostrar ventilador: indicador de refrigeracion activa' 'fan' 'Win32_Fan' 'ActiveCooling'
Add-Field 'tp4' 'Show temperature probe: minimum readable value' 'Mostrar sensor de temperatura: valor minimo legible' 'temperature probe' 'Win32_TemperatureProbe' 'MinReadable'
Add-Field 'pp5' 'Show CPU performance counters: interrupt time percent' 'Mostrar contadores de rendimiento CPU: porcentaje en interrupciones' 'CPU performance counters' 'Win32_PerfFormattedData_PerfOS_Processor' 'PercentInterruptTime'
Add-Field 'pmem5' 'Show memory performance counters: cache bytes' 'Mostrar contadores de memoria: bytes de cache' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'CacheBytes'
Add-Field 'pio5' 'Show disk performance counters: transfers per second' 'Mostrar contadores de disco: transferencias por segundo' 'disk performance counters' 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' 'DiskTransfersPersec'
Add-Field 'pn5' 'Show network performance counters: sent packets per second' 'Mostrar contadores de red: paquetes enviados por segundo' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'PacketsSentPersec'
Add-Field 'ps5' 'Show system performance counters: system calls per second' 'Mostrar contadores de sistema: llamadas de sistema por segundo' 'system performance counters' 'Win32_PerfFormattedData_PerfOS_System' 'SystemCallsPersec'
Add-Field 'n5' 'Show network adapter: link speed bps' 'Mostrar adaptador de red: velocidad de enlace bps' 'network adapter' 'Win32_NetworkAdapter' 'Speed'
Add-Field 'nc5' 'Show network configuration: lease expiration' 'Mostrar configuracion de red: caducidad de concesion' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'DHCPLeaseExpires'
Add-Field 'c5' 'Show CPU: logical processors' 'Mostrar CPU: procesadores logicos' 'CPU' 'Win32_Processor' 'NumberOfLogicalProcessors'
Add-Field 'm5' 'Show RAM module: part number' 'Mostrar modulo RAM: referencia' 'RAM module' 'Win32_PhysicalMemory' 'PartNumber'
Add-Field 'g5' 'Show GPU: driver version' 'Mostrar GPU: version del controlador' 'GPU' 'Win32_VideoController' 'DriverVersion'
Add-Field 'd5' 'Show physical disk: interface type' 'Mostrar disco fisico: tipo de interfaz' 'physical disk' 'Win32_DiskDrive' 'InterfaceType'
Add-Field 'l5' 'Show logical drive: volume label' 'Mostrar unidad logica: etiqueta de volumen' 'logical drive' 'Win32_LogicalDisk' 'VolumeName'
Add-Field 'w5' 'Show Windows: installation date' 'Mostrar Windows: fecha de instalacion' 'Windows' 'Win32_OperatingSystem' 'InstallDate'
Add-Field 's5' 'Show computer: processor count' 'Mostrar equipo: numero de procesadores' 'computer' 'Win32_ComputerSystem' 'NumberOfProcessors'
Add-Field 'p5' 'Show partition: starting offset bytes' 'Mostrar particion: desplazamiento inicial en bytes' 'partition' 'Win32_DiskPartition' 'StartingOffset'
Add-Field 'b5' 'Show BIOS: release date' 'Mostrar BIOS: fecha de lanzamiento' 'BIOS' 'Win32_BIOS' 'ReleaseDate'
Add-Field 'mb5' 'Show motherboard: reported model' 'Mostrar placa base: modelo notificado' 'motherboard' 'Win32_BaseBoard' 'Model'
Add-Field 'bt5' 'Show battery: chemistry code' 'Mostrar bateria: codigo de quimica' 'battery' 'Win32_Battery' 'Chemistry'
Add-Field 'dm5' 'Show monitor: reported height' 'Mostrar monitor: alto notificado' 'monitor' 'Win32_DesktopMonitor' 'ScreenHeight'
Add-Field 'au5' 'Show sound device: availability code' 'Mostrar dispositivo de sonido: codigo de disponibilidad' 'sound device' 'Win32_SoundDevice' 'Availability'
Add-Field 'pr5' 'Show printer: local flag' 'Mostrar impresora: indicador local' 'printer' 'Win32_Printer' 'Local'
Add-Field 'kb5' 'Show keyboard: status' 'Mostrar teclado: estado' 'keyboard' 'Win32_Keyboard' 'Status'
Add-Field 'ms5' 'Show pointing device: interface code' 'Mostrar dispositivo apuntador: codigo de interfaz' 'pointing device' 'Win32_PointingDevice' 'DeviceInterface'
Add-Field 'pf5' 'Show page file: temporary flag' 'Mostrar archivo de paginacion: indicador temporal' 'page file' 'Win32_PageFileUsage' 'TempPageFile'
Add-Field 'pm5' 'Show RAM array: location code' 'Mostrar conjunto de RAM: codigo de ubicacion' 'RAM array' 'Win32_PhysicalMemoryArray' 'Location'
Add-Field 'vc5' 'Show display driver: acceleration capabilities' 'Mostrar controlador de pantalla: capacidades de aceleracion' 'display driver' 'Win32_VideoController' 'AcceleratorCapabilities'
Add-Field 'ud5' 'Show USB controller: availability code' 'Mostrar controlador USB: codigo de disponibilidad' 'USB controller' 'Win32_USBController' 'Availability'
Add-Field 'tz5' 'Show time zone: standard offset' 'Mostrar zona horaria: desfase estandar' 'time zone' 'Win32_TimeZone' 'StandardBias'
Add-Field 'cd5' 'Show optical drive: media type' 'Mostrar unidad optica: tipo de medio' 'optical drive' 'Win32_CDROMDrive' 'MediaType'
Add-Field 'pd5' 'Show PnP devices: status' 'Mostrar dispositivos PnP: estado' 'PnP devices' 'Win32_PnPEntity' 'Status'
Add-Field 'sd5' 'Show system drivers: started flag' 'Mostrar controladores del sistema: indicador iniciado' 'system drivers' 'Win32_SystemDriver' 'Started'
Add-Field 'sv5' 'Show services: started flag' 'Mostrar servicios: indicador iniciado' 'services' 'Win32_Service' 'Started'
Add-Field 'ch5' 'Show chassis: power cord count' 'Mostrar chasis: numero de cables de energia' 'chassis' 'Win32_SystemEnclosure' 'NumberOfPowerCords'
Add-Field 'ca5' 'Show cache memory: cache type code' 'Mostrar memoria cache: codigo de tipo' 'cache memory' 'Win32_CacheMemory' 'CacheType'
Add-Field 'fa5' 'Show fan: availability code' 'Mostrar ventilador: codigo de disponibilidad' 'fan' 'Win32_Fan' 'Availability'
Add-Field 'tp5' 'Show temperature probe: accuracy' 'Mostrar sensor de temperatura: precision' 'temperature probe' 'Win32_TemperatureProbe' 'Accuracy'
Add-Field 'pp6' 'Show CPU performance counters: interrupts per second' 'Mostrar contadores de rendimiento CPU: interrupciones por segundo' 'CPU performance counters' 'Win32_PerfFormattedData_PerfOS_Processor' 'InterruptsPersec'
Add-Field 'pmem6' 'Show memory performance counters: pages per second' 'Mostrar contadores de memoria: paginas por segundo' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'PagesPersec'
Add-Field 'pio6' 'Show disk performance counters: current queue length' 'Mostrar contadores de disco: longitud de cola actual' 'disk performance counters' 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' 'CurrentDiskQueueLength'
Add-Field 'pn6' 'Show network performance counters: packets per second' 'Mostrar contadores de red: paquetes por segundo' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'PacketsPersec'
Add-Field 'ps6' 'Show system performance counters: uptime seconds' 'Mostrar contadores de sistema: segundos de actividad' 'system performance counters' 'Win32_PerfFormattedData_PerfOS_System' 'SystemUpTime'
Add-Field 'n6' 'Show network adapter: max speed bps' 'Mostrar adaptador de red: velocidad maxima bps' 'network adapter' 'Win32_NetworkAdapter' 'MaxSpeed'
Add-Field 'nc6' 'Show network configuration: assigned IP addresses' 'Mostrar configuracion de red: direcciones IP asignadas' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'IPAddress'
Add-Field 'c6' 'Show CPU: maximum MHz' 'Mostrar CPU: frecuencia maxima MHz' 'CPU' 'Win32_Processor' 'MaxClockSpeed'
Add-Field 'm6' 'Show RAM module: bank label' 'Mostrar modulo RAM: etiqueta de banco' 'RAM module' 'Win32_PhysicalMemory' 'BankLabel'
Add-Field 'g6' 'Show GPU: driver date' 'Mostrar GPU: fecha del controlador' 'GPU' 'Win32_VideoController' 'DriverDate'
Add-Field 'd6' 'Show physical disk: firmware revision' 'Mostrar disco fisico: revision de firmware' 'physical disk' 'Win32_DiskDrive' 'FirmwareRevision'
Add-Field 'l6' 'Show logical drive: drive type code' 'Mostrar unidad logica: codigo de tipo de unidad' 'logical drive' 'Win32_LogicalDisk' 'DriveType'
Add-Field 'w6' 'Show Windows: last boot time' 'Mostrar Windows: ultimo arranque' 'Windows' 'Win32_OperatingSystem' 'LastBootUpTime'
Add-Field 's6' 'Show computer: logical processor count' 'Mostrar equipo: numero de procesadores logicos' 'computer' 'Win32_ComputerSystem' 'NumberOfLogicalProcessors'
Add-Field 'p6' 'Show partition: type' 'Mostrar particion: tipo' 'partition' 'Win32_DiskPartition' 'Type'
Add-Field 'b6' 'Show BIOS: SMBIOS major version' 'Mostrar BIOS: version principal SMBIOS' 'BIOS' 'Win32_BIOS' 'SMBIOSMajorVersion'
Add-Field 'mb6' 'Show motherboard: hosting board flag' 'Mostrar placa base: indicador de placa anfitriona' 'motherboard' 'Win32_BaseBoard' 'HostingBoard'
Add-Field 'bt6' 'Show battery: design capacity' 'Mostrar bateria: capacidad de diseno' 'battery' 'Win32_Battery' 'DesignCapacity'
Add-Field 'dm6' 'Show monitor: horizontal logical DPI' 'Mostrar monitor: DPI logicos horizontales' 'monitor' 'Win32_DesktopMonitor' 'PixelsPerXLogicalInch'
Add-Field 'au6' 'Show sound device: device error code' 'Mostrar dispositivo de sonido: codigo de error del dispositivo' 'sound device' 'Win32_SoundDevice' 'ConfigManagerErrorCode'
Add-Field 'pr6' 'Show printer: network flag' 'Mostrar impresora: indicador de red' 'printer' 'Win32_Printer' 'Network'
Add-Field 'kb6' 'Show keyboard: device error code' 'Mostrar teclado: codigo de error del dispositivo' 'keyboard' 'Win32_Keyboard' 'ConfigManagerErrorCode'
Add-Field 'ms6' 'Show pointing device: hardware type' 'Mostrar dispositivo apuntador: tipo de hardware' 'pointing device' 'Win32_PointingDevice' 'HardwareType'
Add-Field 'pf6' 'Show page file: installation date' 'Mostrar archivo de paginacion: fecha de instalacion' 'page file' 'Win32_PageFileUsage' 'InstallDate'
Add-Field 'pm6' 'Show RAM array: usage code' 'Mostrar conjunto de RAM: codigo de uso' 'RAM array' 'Win32_PhysicalMemoryArray' 'Use'
Add-Field 'vc6' 'Show display driver: protocol code' 'Mostrar controlador de pantalla: codigo de protocolo' 'display driver' 'Win32_VideoController' 'ProtocolSupported'
Add-Field 'ud6' 'Show USB controller: status' 'Mostrar controlador USB: estado' 'USB controller' 'Win32_USBController' 'Status'
Add-Field 'tz6' 'Show time zone: daylight offset' 'Mostrar zona horaria: desfase de verano' 'time zone' 'Win32_TimeZone' 'DaylightBias'
Add-Field 'cd6' 'Show optical drive: transfer rate' 'Mostrar unidad optica: tasa de transferencia' 'optical drive' 'Win32_CDROMDrive' 'TransferRate'
Add-Field 'pd6' 'Show PnP devices: device error code' 'Mostrar dispositivos PnP: codigo de error' 'PnP devices' 'Win32_PnPEntity' 'ConfigManagerErrorCode'
Add-Field 'sd6' 'Show system drivers: service type' 'Mostrar controladores del sistema: tipo de servicio' 'system drivers' 'Win32_SystemDriver' 'ServiceType'
Add-Field 'sv6' 'Show services: process ID' 'Mostrar servicios: identificador de proceso' 'services' 'Win32_Service' 'ProcessId'
Add-Field 'ch6' 'Show chassis: lock presence' 'Mostrar chasis: presencia de bloqueo' 'chassis' 'Win32_SystemEnclosure' 'LockPresent'
Add-Field 'ca6' 'Show cache memory: associativity code' 'Mostrar memoria cache: codigo de asociatividad' 'cache memory' 'Win32_CacheMemory' 'Associativity'
Add-Field 'fa6' 'Show fan: status' 'Mostrar ventilador: estado' 'fan' 'Win32_Fan' 'Status'
Add-Field 'tp6' 'Show temperature probe: resolution' 'Mostrar sensor de temperatura: resolucion' 'temperature probe' 'Win32_TemperatureProbe' 'Resolution'
Add-Field 'pp7' 'Show CPU performance counters: DPC time percent' 'Mostrar contadores de rendimiento CPU: porcentaje DPC' 'CPU performance counters' 'Win32_PerfFormattedData_PerfOS_Processor' 'PercentDPCTime'
Add-Field 'pmem7' 'Show memory performance counters: page faults per second' 'Mostrar contadores de memoria: fallos de pagina por segundo' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'PageFaultsPersec'
Add-Field 'pio7' 'Show disk performance counters: disk busy percent' 'Mostrar contadores de disco: porcentaje de ocupacion' 'disk performance counters' 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' 'PercentDiskTime'
Add-Field 'pn7' 'Show network performance counters: bandwidth bps' 'Mostrar contadores de red: ancho de banda bps' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'CurrentBandwidth'
Add-Field 'ps7' 'Show system performance counters: file reads per second' 'Mostrar contadores de sistema: lecturas de archivo por segundo' 'system performance counters' 'Win32_PerfFormattedData_PerfOS_System' 'FileReadOperationsPersec'
Add-Field 'n7' 'Show network adapter: enabled flag' 'Mostrar adaptador de red: indicador habilitado' 'network adapter' 'Win32_NetworkAdapter' 'NetEnabled'
Add-Field 'nc7' 'Show network configuration: subnet masks' 'Mostrar configuracion de red: mascaras de subred' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'IPSubnet'
Add-Field 'c7' 'Show CPU: current MHz' 'Mostrar CPU: frecuencia actual MHz' 'CPU' 'Win32_Processor' 'CurrentClockSpeed'
Add-Field 'm7' 'Show RAM module: slot locator' 'Mostrar modulo RAM: localizador de ranura' 'RAM module' 'Win32_PhysicalMemory' 'DeviceLocator'
Add-Field 'g7' 'Show GPU: horizontal resolution' 'Mostrar GPU: resolucion horizontal' 'GPU' 'Win32_VideoController' 'CurrentHorizontalResolution'
Add-Field 'd7' 'Show physical disk: partition count' 'Mostrar disco fisico: numero de particiones' 'physical disk' 'Win32_DiskDrive' 'Partitions'
Add-Field 'l7' 'Show logical drive: compression state' 'Mostrar unidad logica: estado de compresion' 'logical drive' 'Win32_LogicalDisk' 'Compressed'
Add-Field 'w7' 'Show Windows: local time' 'Mostrar Windows: hora local' 'Windows' 'Win32_OperatingSystem' 'LocalDateTime'
Add-Field 's7' 'Show computer: hypervisor presence' 'Mostrar equipo: presencia de hipervisor' 'computer' 'Win32_ComputerSystem' 'HypervisorPresent'
Add-Field 'p7' 'Show partition: boot partition flag' 'Mostrar particion: indicador de arranque' 'partition' 'Win32_DiskPartition' 'BootPartition'
Add-Field 'b7' 'Show BIOS: SMBIOS minor version' 'Mostrar BIOS: version secundaria SMBIOS' 'BIOS' 'Win32_BIOS' 'SMBIOSMinorVersion'
Add-Field 'mb7' 'Show motherboard: removable flag' 'Mostrar placa base: indicador extraible' 'motherboard' 'Win32_BaseBoard' 'Removable'
Add-Field 'bt7' 'Show battery: design voltage' 'Mostrar bateria: voltaje de diseno' 'battery' 'Win32_Battery' 'DesignVoltage'
Add-Field 'dm7' 'Show monitor: vertical logical DPI' 'Mostrar monitor: DPI logicos verticales' 'monitor' 'Win32_DesktopMonitor' 'PixelsPerYLogicalInch'
Add-Field 'au7' 'Show sound device: power management support' 'Mostrar dispositivo de sonido: compatibilidad de gestion energetica' 'sound device' 'Win32_SoundDevice' 'PowerManagementSupported'
Add-Field 'pr7' 'Show printer: printer state code' 'Mostrar impresora: codigo de estado' 'printer' 'Win32_Printer' 'PrinterStatus'
Add-Field 'kb7' 'Show keyboard: availability code' 'Mostrar teclado: codigo de disponibilidad' 'keyboard' 'Win32_Keyboard' 'Availability'
Add-Field 'ms7' 'Show pointing device: reported resolution' 'Mostrar dispositivo apuntador: resolucion notificada' 'pointing device' 'Win32_PointingDevice' 'Resolution'
Add-Field 'pf7' 'Show page file: status' 'Mostrar archivo de paginacion: estado' 'page file' 'Win32_PageFileUsage' 'Status'
Add-Field 'pm7' 'Show RAM array: status' 'Mostrar conjunto de RAM: estado' 'RAM array' 'Win32_PhysicalMemoryArray' 'Status'
Add-Field 'vc7' 'Show display driver: dither code' 'Mostrar controlador de pantalla: codigo de tramado' 'display driver' 'Win32_VideoController' 'DitherType'
Add-Field 'ud7' 'Show USB controller: device error code' 'Mostrar controlador USB: codigo de error' 'USB controller' 'Win32_USBController' 'ConfigManagerErrorCode'
Add-Field 'tz7' 'Show time zone: daylight month' 'Mostrar zona horaria: mes de verano' 'time zone' 'Win32_TimeZone' 'DaylightMonth'
Add-Field 'cd7' 'Show optical drive: capacity bytes' 'Mostrar unidad optica: capacidad en bytes' 'optical drive' 'Win32_CDROMDrive' 'Size'
Add-Field 'pd7' 'Show PnP devices: presence flag' 'Mostrar dispositivos PnP: indicador de presencia' 'PnP devices' 'Win32_PnPEntity' 'Present'
Add-Field 'sd7' 'Show system drivers: status' 'Mostrar controladores del sistema: estado' 'system drivers' 'Win32_SystemDriver' 'Status'
Add-Field 'sv7' 'Show services: service type' 'Mostrar servicios: tipo de servicio' 'services' 'Win32_Service' 'ServiceType'
Add-Field 'ch7' 'Show chassis: security state code' 'Mostrar chasis: codigo de estado de seguridad' 'chassis' 'Win32_SystemEnclosure' 'SecurityStatus'
Add-Field 'ca7' 'Show cache memory: block size' 'Mostrar memoria cache: tamano de bloque' 'cache memory' 'Win32_CacheMemory' 'BlockSize'
Add-Field 'tp7' 'Show temperature probe: tolerance' 'Mostrar sensor de temperatura: tolerancia' 'temperature probe' 'Win32_TemperatureProbe' 'Tolerance'
Add-Field 'pp8' 'Show CPU performance counters: DPC queue rate' 'Mostrar contadores de rendimiento CPU: tasa de cola DPC' 'CPU performance counters' 'Win32_PerfFormattedData_PerfOS_Processor' 'DPCsQueuedPersec'
Add-Field 'pmem8' 'Show memory performance counters: page reads per second' 'Mostrar contadores de memoria: lecturas de pagina por segundo' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'PageReadsPersec'
Add-Field 'pio8' 'Show disk performance counters: idle percent' 'Mostrar contadores de disco: porcentaje inactivo' 'disk performance counters' 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' 'PercentIdleTime'
Add-Field 'pn8' 'Show network performance counters: output queue length' 'Mostrar contadores de red: longitud de cola de salida' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'OutputQueueLength'
Add-Field 'ps8' 'Show system performance counters: file writes per second' 'Mostrar contadores de sistema: escrituras de archivo por segundo' 'system performance counters' 'Win32_PerfFormattedData_PerfOS_System' 'FileWriteOperationsPersec'
Add-Field 'n8' 'Show network adapter: connection state code' 'Mostrar adaptador de red: codigo de estado de conexion' 'network adapter' 'Win32_NetworkAdapter' 'NetConnectionStatus'
Add-Field 'nc8' 'Show network configuration: default gateways' 'Mostrar configuracion de red: puertas de enlace' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'DefaultIPGateway'
Add-Field 'c8' 'Show CPU: load percent' 'Mostrar CPU: porcentaje de carga' 'CPU' 'Win32_Processor' 'LoadPercentage'
Add-Field 'm8' 'Show RAM module: form factor code' 'Mostrar modulo RAM: codigo de formato' 'RAM module' 'Win32_PhysicalMemory' 'FormFactor'
Add-Field 'g8' 'Show GPU: vertical resolution' 'Mostrar GPU: resolucion vertical' 'GPU' 'Win32_VideoController' 'CurrentVerticalResolution'
Add-Field 'd8' 'Show physical disk: bytes per sector' 'Mostrar disco fisico: bytes por sector' 'physical disk' 'Win32_DiskDrive' 'BytesPerSector'
Add-Field 'l8' 'Show logical drive: quota support' 'Mostrar unidad logica: compatibilidad con cuotas' 'logical drive' 'Win32_LogicalDisk' 'SupportsDiskQuotas'
Add-Field 'w8' 'Show Windows: process count' 'Mostrar Windows: numero de procesos' 'Windows' 'Win32_OperatingSystem' 'NumberOfProcesses'
Add-Field 's8' 'Show computer: PC type code' 'Mostrar equipo: codigo de tipo de PC' 'computer' 'Win32_ComputerSystem' 'PCSystemType'
Add-Field 'p8' 'Show partition: bootable flag' 'Mostrar particion: indicador de arranque posible' 'partition' 'Win32_DiskPartition' 'Bootable'
Add-Field 'b8' 'Show BIOS: SMBIOS presence' 'Mostrar BIOS: presencia de SMBIOS' 'BIOS' 'Win32_BIOS' 'SMBIOSPresent'
Add-Field 'mb8' 'Show motherboard: replaceable flag' 'Mostrar placa base: indicador reemplazable' 'motherboard' 'Win32_BaseBoard' 'Replaceable'
Add-Field 'bt8' 'Show battery: full charge capacity' 'Mostrar bateria: capacidad de carga completa' 'battery' 'Win32_Battery' 'FullChargeCapacity'
Add-Field 'dm8' 'Show monitor: display type code' 'Mostrar monitor: codigo de pantalla' 'monitor' 'Win32_DesktopMonitor' 'DisplayType'
Add-Field 'au8' 'Show sound device: DMA buffer size' 'Mostrar dispositivo de sonido: tamano del bufer DMA' 'sound device' 'Win32_SoundDevice' 'DMABufferSize'
Add-Field 'pr8' 'Show printer: offline flag' 'Mostrar impresora: indicador sin conexion' 'printer' 'Win32_Printer' 'WorkOffline'
Add-Field 'kb8' 'Show keyboard: lock flag' 'Mostrar teclado: indicador de bloqueo' 'keyboard' 'Win32_Keyboard' 'IsLocked'
Add-Field 'ms8' 'Show pointing device: sample rate' 'Mostrar dispositivo apuntador: frecuencia de muestreo' 'pointing device' 'Win32_PointingDevice' 'SampleRate'
Add-Field 'vc8' 'Show display driver: color intent code' 'Mostrar controlador de pantalla: codigo de intencion de color' 'display driver' 'Win32_VideoController' 'ICMIntent'
Add-Field 'tz8' 'Show time zone: standard month' 'Mostrar zona horaria: mes estandar' 'time zone' 'Win32_TimeZone' 'StandardMonth'
Add-Field 'cd8' 'Show optical drive: status' 'Mostrar unidad optica: estado' 'optical drive' 'Win32_CDROMDrive' 'Status'
Add-Field 'pd8' 'Show PnP devices: device class GUID' 'Mostrar dispositivos PnP: GUID de clase' 'PnP devices' 'Win32_PnPEntity' 'ClassGuid'
Add-Field 'sd8' 'Show system drivers: exit code' 'Mostrar controladores del sistema: codigo de salida' 'system drivers' 'Win32_SystemDriver' 'ExitCode'
Add-Field 'sv8' 'Show services: pause supported' 'Mostrar servicios: pausa admitida' 'services' 'Win32_Service' 'AcceptPause'
Add-Field 'ch8' 'Show chassis: asset tag' 'Mostrar chasis: etiqueta de inventario' 'chassis' 'Win32_SystemEnclosure' 'SMBIOSAssetTag'
Add-Field 'ca8' 'Show cache memory: block count' 'Mostrar memoria cache: numero de bloques' 'cache memory' 'Win32_CacheMemory' 'NumberOfBlocks'
Add-Field 'tp8' 'Show temperature probe: status' 'Mostrar sensor de temperatura: estado' 'temperature probe' 'Win32_TemperatureProbe' 'Status'
Add-Field 'pmem9' 'Show memory performance counters: page writes per second' 'Mostrar contadores de memoria: escrituras de pagina por segundo' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'PageWritesPersec'
Add-Field 'pio9' 'Show disk performance counters: average bytes per read' 'Mostrar contadores de disco: media de bytes por lectura' 'disk performance counters' 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' 'AvgDiskBytesPerRead'
Add-Field 'pn9' 'Show network performance counters: received packet errors' 'Mostrar contadores de red: errores de recepcion' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'PacketsReceivedErrors'
Add-Field 'ps9' 'Show system performance counters: file control operations per second' 'Mostrar contadores de sistema: operaciones de control de archivos por segundo' 'system performance counters' 'Win32_PerfFormattedData_PerfOS_System' 'FileControlOperationsPersec'
Add-Field 'n9' 'Show network adapter: physical adapter flag' 'Mostrar adaptador de red: indicador fisico' 'network adapter' 'Win32_NetworkAdapter' 'PhysicalAdapter'
Add-Field 'nc9' 'Show network configuration: DNS server list' 'Mostrar configuracion de red: lista de servidores DNS' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'DNSServerSearchOrder'
Add-Field 'c9' 'Show CPU: L2 cache KB' 'Mostrar CPU: cache L2 KB' 'CPU' 'Win32_Processor' 'L2CacheSize'
Add-Field 'm9' 'Show RAM module: memory type code' 'Mostrar modulo RAM: codigo de tipo de memoria' 'RAM module' 'Win32_PhysicalMemory' 'SMBIOSMemoryType'
Add-Field 'g9' 'Show GPU: refresh rate' 'Mostrar GPU: frecuencia de refresco' 'GPU' 'Win32_VideoController' 'CurrentRefreshRate'
Add-Field 'd9' 'Show physical disk: sector count' 'Mostrar disco fisico: numero de sectores' 'physical disk' 'Win32_DiskDrive' 'TotalSectors'
Add-Field 'l9' 'Show logical drive: file compression support' 'Mostrar unidad logica: compatibilidad con compresion de archivos' 'logical drive' 'Win32_LogicalDisk' 'SupportsFileBasedCompression'
Add-Field 'w9' 'Show Windows: user count' 'Mostrar Windows: numero de usuarios' 'Windows' 'Win32_OperatingSystem' 'NumberOfUsers'
Add-Field 's9' 'Show computer: extended PC type' 'Mostrar equipo: tipo de PC ampliado' 'computer' 'Win32_ComputerSystem' 'PCSystemTypeEx'
Add-Field 'p9' 'Show partition: primary partition flag' 'Mostrar particion: indicador de particion primaria' 'partition' 'Win32_DiskPartition' 'PrimaryPartition'
Add-Field 'b9' 'Show BIOS: version strings' 'Mostrar BIOS: cadenas de version' 'BIOS' 'Win32_BIOS' 'BIOSVersion'
Add-Field 'mb9' 'Show motherboard: hot swap support' 'Mostrar placa base: compatibilidad de cambio en caliente' 'motherboard' 'Win32_BaseBoard' 'HotSwappable'
Add-Field 'bt9' 'Show battery: time to full charge' 'Mostrar bateria: tiempo hasta carga completa' 'battery' 'Win32_Battery' 'TimeToFullCharge'
Add-Field 'dm9' 'Show monitor: reported bandwidth' 'Mostrar monitor: ancho de banda notificado' 'monitor' 'Win32_DesktopMonitor' 'Bandwidth'
Add-Field 'pr9' 'Show printer: horizontal DPI' 'Mostrar impresora: DPI horizontal' 'printer' 'Win32_Printer' 'HorizontalResolution'
Add-Field 'ms9' 'Show pointing device: status' 'Mostrar dispositivo apuntador: estado' 'pointing device' 'Win32_PointingDevice' 'Status'
Add-Field 'vc9' 'Show display driver: color management code' 'Mostrar controlador de pantalla: codigo de gestion de color' 'display driver' 'Win32_VideoController' 'ICMMethod'
Add-Field 'tz9' 'Show time zone: daylight hour' 'Mostrar zona horaria: hora de verano' 'time zone' 'Win32_TimeZone' 'DaylightHour'
Add-Field 'cd9' 'Show optical drive: availability code' 'Mostrar unidad optica: codigo de disponibilidad' 'optical drive' 'Win32_CDROMDrive' 'Availability'
Add-Field 'sv9' 'Show services: stop supported' 'Mostrar servicios: parada admitida' 'services' 'Win32_Service' 'AcceptStop'
Add-Field 'ch9' 'Show chassis: status' 'Mostrar chasis: estado' 'chassis' 'Win32_SystemEnclosure' 'Status'
Add-Field 'ca9' 'Show cache memory: write policy code' 'Mostrar memoria cache: codigo de politica de escritura' 'cache memory' 'Win32_CacheMemory' 'WritePolicy'
Add-Field 'pmem10' 'Show memory performance counters: nonpaged pool bytes' 'Mostrar contadores de memoria: bytes de reserva no paginada' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'PoolNonpagedBytes'
Add-Field 'pio10' 'Show disk performance counters: average bytes per write' 'Mostrar contadores de disco: media de bytes por escritura' 'disk performance counters' 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' 'AvgDiskBytesPerWrite'
Add-Field 'pn10' 'Show network performance counters: outbound packet errors' 'Mostrar contadores de red: errores de envio' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'PacketsOutboundErrors'
Add-Field 'n10' 'Show network adapter: interface index' 'Mostrar adaptador de red: indice de interfaz' 'network adapter' 'Win32_NetworkAdapter' 'InterfaceIndex'
Add-Field 'nc10' 'Show network configuration: DNS suffix' 'Mostrar configuracion de red: sufijo DNS' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'DNSDomain'
Add-Field 'c10' 'Show CPU: L3 cache KB' 'Mostrar CPU: cache L3 KB' 'CPU' 'Win32_Processor' 'L3CacheSize'
Add-Field 'm10' 'Show RAM module: data width' 'Mostrar modulo RAM: ancho de datos' 'RAM module' 'Win32_PhysicalMemory' 'DataWidth'
Add-Field 'g10' 'Show GPU: minimum refresh rate' 'Mostrar GPU: refresco minimo' 'GPU' 'Win32_VideoController' 'MinRefreshRate'
Add-Field 'd10' 'Show physical disk: cylinder count' 'Mostrar disco fisico: numero de cilindros' 'physical disk' 'Win32_DiskDrive' 'TotalCylinders'
Add-Field 'l10' 'Show logical drive: max filename component length' 'Mostrar unidad logica: longitud maxima de nombre' 'logical drive' 'Win32_LogicalDisk' 'MaximumComponentLength'
Add-Field 'w10' 'Show Windows: visible memory in KB' 'Mostrar Windows: memoria visible en KB' 'Windows' 'Win32_OperatingSystem' 'TotalVisibleMemorySize'
Add-Field 's10' 'Show computer: system family' 'Mostrar equipo: familia del sistema' 'computer' 'Win32_ComputerSystem' 'SystemFamily'
Add-Field 'p10' 'Show partition: block size' 'Mostrar particion: tamano de bloque' 'partition' 'Win32_DiskPartition' 'BlockSize'
Add-Field 'b10' 'Show BIOS: capability codes' 'Mostrar BIOS: codigos de capacidades' 'BIOS' 'Win32_BIOS' 'BiosCharacteristics'
Add-Field 'mb10' 'Show motherboard: power flag' 'Mostrar placa base: indicador de energia' 'motherboard' 'Win32_BaseBoard' 'PoweredOn'
Add-Field 'bt10' 'Show battery: expected life' 'Mostrar bateria: vida esperada' 'battery' 'Win32_Battery' 'ExpectedBatteryLife'
Add-Field 'dm10' 'Show monitor: availability code' 'Mostrar monitor: codigo de disponibilidad' 'monitor' 'Win32_DesktopMonitor' 'Availability'
Add-Field 'pr10' 'Show printer: vertical DPI' 'Mostrar impresora: DPI vertical' 'printer' 'Win32_Printer' 'VerticalResolution'
Add-Field 'ms10' 'Show pointing device: device error code' 'Mostrar dispositivo apuntador: codigo de error' 'pointing device' 'Win32_PointingDevice' 'ConfigManagerErrorCode'
Add-Field 'tz10' 'Show time zone: standard hour' 'Mostrar zona horaria: hora estandar' 'time zone' 'Win32_TimeZone' 'StandardHour'
Add-Field 'cd10' 'Show optical drive: capability codes' 'Mostrar unidad optica: codigos de capacidades' 'optical drive' 'Win32_CDROMDrive' 'Capabilities'
Add-Field 'sv10' 'Show services: exit code' 'Mostrar servicios: codigo de salida' 'services' 'Win32_Service' 'ExitCode'
Add-Field 'ch10' 'Show chassis: reported height' 'Mostrar chasis: altura notificada' 'chassis' 'Win32_SystemEnclosure' 'Height'
Add-Field 'ca10' 'Show cache memory: read policy code' 'Mostrar memoria cache: codigo de politica de lectura' 'cache memory' 'Win32_CacheMemory' 'ReadPolicy'
Add-Field 'pmem11' 'Show memory performance counters: paged pool bytes' 'Mostrar contadores de memoria: bytes de reserva paginada' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'PoolPagedBytes'
Add-Field 'pn11' 'Show network performance counters: discarded received packets' 'Mostrar contadores de red: paquetes recibidos descartados' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'PacketsReceivedDiscarded'
Add-Field 'n11' 'Show network adapter: adapter index' 'Mostrar adaptador de red: indice de adaptador' 'network adapter' 'Win32_NetworkAdapter' 'Index'
Add-Field 'nc11' 'Show network configuration: DNS suffix search order' 'Mostrar configuracion de red: orden de sufijos DNS' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'DNSDomainSuffixSearchOrder'
Add-Field 'c11' 'Show CPU: address width' 'Mostrar CPU: ancho de direccion' 'CPU' 'Win32_Processor' 'AddressWidth'
Add-Field 'm11' 'Show RAM module: total width' 'Mostrar modulo RAM: ancho total' 'RAM module' 'Win32_PhysicalMemory' 'TotalWidth'
Add-Field 'g11' 'Show GPU: maximum refresh rate' 'Mostrar GPU: refresco maximo' 'GPU' 'Win32_VideoController' 'MaxRefreshRate'
Add-Field 'd11' 'Show physical disk: head count' 'Mostrar disco fisico: numero de cabezales' 'physical disk' 'Win32_DiskDrive' 'TotalHeads'
Add-Field 'l11' 'Show logical drive: media type code' 'Mostrar unidad logica: codigo de medio' 'logical drive' 'Win32_LogicalDisk' 'MediaType'
Add-Field 'w11' 'Show Windows: free RAM in KB' 'Mostrar Windows: RAM libre en KB' 'Windows' 'Win32_OperatingSystem' 'FreePhysicalMemory'
Add-Field 's11' 'Show computer: system SKU' 'Mostrar equipo: referencia del sistema' 'computer' 'Win32_ComputerSystem' 'SystemSKUNumber'
Add-Field 'p11' 'Show partition: block count' 'Mostrar particion: numero de bloques' 'partition' 'Win32_DiskPartition' 'NumberOfBlocks'
Add-Field 'b11' 'Show BIOS: system BIOS major version' 'Mostrar BIOS: version principal BIOS del sistema' 'BIOS' 'Win32_BIOS' 'SystemBiosMajorVersion'
Add-Field 'mb11' 'Show motherboard: daughterboard requirement' 'Mostrar placa base: requisito de placa hija' 'motherboard' 'Win32_BaseBoard' 'RequiresDaughterBoard'
Add-Field 'bt11' 'Show battery: availability code' 'Mostrar bateria: codigo de disponibilidad' 'battery' 'Win32_Battery' 'Availability'
Add-Field 'dm11' 'Show monitor: status' 'Mostrar monitor: estado' 'monitor' 'Win32_DesktopMonitor' 'Status'
Add-Field 'pr11' 'Show printer: color support' 'Mostrar impresora: compatibilidad con color' 'printer' 'Win32_Printer' 'ColorSupported'
Add-Field 'sv11' 'Show services: delayed auto start' 'Mostrar servicios: inicio automatico retrasado' 'services' 'Win32_Service' 'DelayedAutoStart'
Add-Field 'ch11' 'Show chassis: reported width' 'Mostrar chasis: anchura notificada' 'chassis' 'Win32_SystemEnclosure' 'Width'
Add-Field 'ca11' 'Show cache memory: location code' 'Mostrar memoria cache: codigo de ubicacion' 'cache memory' 'Win32_CacheMemory' 'Location'
Add-Field 'pmem12' 'Show memory performance counters: resident system cache bytes' 'Mostrar contadores de memoria: bytes de cache residente' 'memory performance counters' 'Win32_PerfFormattedData_PerfOS_Memory' 'SystemCacheResidentBytes'
Add-Field 'pn12' 'Show network performance counters: discarded outbound packets' 'Mostrar contadores de red: paquetes enviados descartados' 'network performance counters' 'Win32_PerfFormattedData_Tcpip_NetworkInterface' 'PacketsOutboundDiscarded'
Add-Field 'n12' 'Show network adapter: driver service' 'Mostrar adaptador de red: servicio del controlador' 'network adapter' 'Win32_NetworkAdapter' 'ServiceName'
Add-Field 'nc12' 'Show network configuration: IP enabled' 'Mostrar configuracion de red: IP habilitada' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'IPEnabled'
Add-Field 'c12' 'Show CPU: data width' 'Mostrar CPU: ancho de datos' 'CPU' 'Win32_Processor' 'DataWidth'
Add-Field 'm12' 'Show RAM module: configured millivolts' 'Mostrar modulo RAM: milivoltios configurados' 'RAM module' 'Win32_PhysicalMemory' 'ConfiguredVoltage'
Add-Field 'g12' 'Show GPU: bits per pixel' 'Mostrar GPU: bits por pixel' 'GPU' 'Win32_VideoController' 'CurrentBitsPerPixel'
Add-Field 'd12' 'Show physical disk: track count' 'Mostrar disco fisico: numero de pistas' 'physical disk' 'Win32_DiskDrive' 'TotalTracks'
Add-Field 'l12' 'Show logical drive: status' 'Mostrar unidad logica: estado' 'logical drive' 'Win32_LogicalDisk' 'Status'
Add-Field 'w12' 'Show Windows: total virtual memory in KB' 'Mostrar Windows: memoria virtual total en KB' 'Windows' 'Win32_OperatingSystem' 'TotalVirtualMemorySize'
Add-Field 's12' 'Show computer: boot state' 'Mostrar equipo: estado de arranque' 'computer' 'Win32_ComputerSystem' 'BootupState'
Add-Field 'p12' 'Show partition: status' 'Mostrar particion: estado' 'partition' 'Win32_DiskPartition' 'Status'
Add-Field 'b12' 'Show BIOS: system BIOS minor version' 'Mostrar BIOS: version secundaria BIOS del sistema' 'BIOS' 'Win32_BIOS' 'SystemBiosMinorVersion'
Add-Field 'mb12' 'Show motherboard: status' 'Mostrar placa base: estado' 'motherboard' 'Win32_BaseBoard' 'Status'
Add-Field 'bt12' 'Show battery: status' 'Mostrar bateria: estado' 'battery' 'Win32_Battery' 'Status'
Add-Field 'pr12' 'Show printer: duplex support' 'Mostrar impresora: compatibilidad doble cara' 'printer' 'Win32_Printer' 'Duplex'
Add-Field 'sv12' 'Show services: status' 'Mostrar servicios: estado' 'services' 'Win32_Service' 'Status'
Add-Field 'ch12' 'Show chassis: reported depth' 'Mostrar chasis: profundidad notificada' 'chassis' 'Win32_SystemEnclosure' 'Depth'
Add-Field 'ca12' 'Show cache memory: status' 'Mostrar memoria cache: estado' 'cache memory' 'Win32_CacheMemory' 'Status'
Add-Field 'n13' 'Show network adapter: availability code' 'Mostrar adaptador de red: codigo de disponibilidad' 'network adapter' 'Win32_NetworkAdapter' 'Availability'
Add-Field 'nc13' 'Show network configuration: interface index' 'Mostrar configuracion de red: indice de interfaz' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'InterfaceIndex'
Add-Field 'c13' 'Show CPU: architecture code' 'Mostrar CPU: codigo de arquitectura' 'CPU' 'Win32_Processor' 'Architecture'
Add-Field 'm13' 'Show RAM module: minimum millivolts' 'Mostrar modulo RAM: milivoltios minimos' 'RAM module' 'Win32_PhysicalMemory' 'MinVoltage'
Add-Field 'g13' 'Show GPU: video mode' 'Mostrar GPU: modo de video' 'GPU' 'Win32_VideoController' 'VideoModeDescription'
Add-Field 'd13' 'Show physical disk: tracks per cylinder' 'Mostrar disco fisico: pistas por cilindro' 'physical disk' 'Win32_DiskDrive' 'TracksPerCylinder'
Add-Field 'w13' 'Show Windows: free virtual memory in KB' 'Mostrar Windows: memoria virtual libre en KB' 'Windows' 'Win32_OperatingSystem' 'FreeVirtualMemory'
Add-Field 's13' 'Show computer: power state code' 'Mostrar equipo: codigo de estado de energia' 'computer' 'Win32_ComputerSystem' 'PowerState'
Add-Field 'b13' 'Show BIOS: embedded controller major version' 'Mostrar BIOS: version principal del controlador integrado' 'BIOS' 'Win32_BIOS' 'EmbeddedControllerMajorVersion'
Add-Field 'pr13' 'Show printer: paper size codes' 'Mostrar impresora: codigos de formatos de papel' 'printer' 'Win32_Printer' 'PaperSizesSupported'
Add-Field 'n14' 'Show network adapter: status' 'Mostrar adaptador de red: estado' 'network adapter' 'Win32_NetworkAdapter' 'Status'
Add-Field 'nc14' 'Show network configuration: MTU' 'Mostrar configuracion de red: MTU' 'network configuration' 'Win32_NetworkAdapterConfiguration' 'MTU'
Add-Field 'c14' 'Show CPU: socket' 'Mostrar CPU: socket' 'CPU' 'Win32_Processor' 'SocketDesignation'
Add-Field 'm14' 'Show RAM module: maximum millivolts' 'Mostrar modulo RAM: milivoltios maximos' 'RAM module' 'Win32_PhysicalMemory' 'MaxVoltage'
Add-Field 'g14' 'Show GPU: status' 'Mostrar GPU: estado' 'GPU' 'Win32_VideoController' 'Status'
Add-Field 'd14' 'Show physical disk: sectors per track' 'Mostrar disco fisico: sectores por pista' 'physical disk' 'Win32_DiskDrive' 'SectorsPerTrack'
Add-Field 'w14' 'Show Windows: page file capacity in KB' 'Mostrar Windows: capacidad de paginacion en KB' 'Windows' 'Win32_OperatingSystem' 'SizeStoredInPagingFiles'
Add-Field 's14' 'Show computer: power supply state' 'Mostrar equipo: estado de alimentacion' 'computer' 'Win32_ComputerSystem' 'PowerSupplyState'
Add-Field 'b14' 'Show BIOS: embedded controller minor version' 'Mostrar BIOS: version secundaria del controlador integrado' 'BIOS' 'Win32_BIOS' 'EmbeddedControllerMinorVersion'
Add-Field 'pr14' 'Show printer: print processor' 'Mostrar impresora: procesador de impresion' 'printer' 'Win32_Printer' 'PrintProcessor'
Add-Field 'n15' 'Show network adapter: last reset time' 'Mostrar adaptador de red: hora del ultimo reinicio' 'network adapter' 'Win32_NetworkAdapter' 'TimeOfLastReset'
function Paint($text,$color=$script:tone) { Write-Host $text -ForegroundColor $color }

$script:coverage=New-Object 'System.Collections.Generic.List[object]'
$script:baseline=$null
$script:sound=$false
$script:advancedCount=71
function Confirm-Nexus($message){
    Paint $message Yellow
    return ((Read-Host 'Type YES / Escribe SI') -in @('YES','SI'))
}
function Get-NexusGateway {
    $route=Get-NetRoute -AddressFamily IPv4 -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | Where-Object {$_.NextHop -ne '0.0.0.0'} | Sort-Object RouteMetric | Select-Object -First 1
    if($route){return [string]$route.NextHop}
    return ''
}
function Measure-NexusPing($target,$count=5) {
    $values=New-Object 'System.Collections.Generic.List[double]'
    $p=New-Object System.Net.NetworkInformation.Ping
    try {
        for($i=0;$i -lt $count;$i++){
            try{$r=$p.Send($target,850);if($r.Status -eq 'Success'){$values.Add([double]$r.RoundtripTime)}}catch{}
            if($i -lt $count-1){Start-Sleep -Milliseconds 100}
        }
    }finally{$p.Dispose()}
    $avg=$null;$min=$null;$max=$null;$jitter=$null;$p95=$null
    if($values.Count){
        $m=$values | Measure-Object -Average -Minimum -Maximum
        $avg=[math]::Round($m.Average,2);$min=$m.Minimum;$max=$m.Maximum
        $sorted=@($values | Sort-Object);$p95=$sorted[[math]::Max(0,[math]::Ceiling($sorted.Count*.95)-1)]
        if($values.Count -gt 1){$diffs=for($j=1;$j -lt $values.Count;$j++){[math]::Abs($values[$j]-$values[$j-1])};$jitter=[math]::Round(($diffs|Measure-Object -Average).Average,2)}
    }
    [pscustomobject]@{Target=$target;Sent=$count;Received=$values.Count;LossPct=[math]::Round(100*($count-$values.Count)/$count,1);AverageMs=$avg;MinMs=$min;MaxMs=$max;P95Ms=$p95;JitterMs=$jitter}
}
function Test-NexusDns($server=''){
    $sw=[Diagnostics.Stopwatch]::StartNew()
    $ok=$false
    try{
        $args2=@{Name='example.com';Type='A';DnsOnly=$true;QuickTimeout=$true;ErrorAction='Stop'}
        if($server){$args2.Server=$server}
        $answer=@(Resolve-DnsName @args2 | Where-Object {$_.IPAddress})
        $ok=$answer.Count -gt 0
    }catch{}
    $sw.Stop()
    [pscustomobject]@{Resolver=$(if($server){$server}else{'System'});Success=$ok;ElapsedMs=$sw.ElapsedMilliseconds}
}
function Get-NexusNetwork($samples=4){
    $g=Get-NexusGateway
    $gp=if($g){Measure-NexusPing $g $samples}else{$null}
    $ip=Measure-NexusPing '1.1.1.1' $samples
    $dns=Test-NexusDns
    $public=Test-NexusDns '1.1.1.1'
    $aps=@(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object {$_.IPAddress -like '169.254.*'})
    $tcp=$false
    $client=New-Object System.Net.Sockets.TcpClient
    try{$ar=$client.BeginConnect('1.1.1.1',443,$null,$null);if($ar.AsyncWaitHandle.WaitOne(1800)){$client.EndConnect($ar);$tcp=$client.Connected};$ar.AsyncWaitHandle.Close()}catch{}finally{$client.Dispose()}
    $cause='No clear fault in sampled tests / Sin fallo claro en las pruebas'
    if(!$g){$cause='No default gateway: check Wi-Fi association or IP configuration / Sin puerta de enlace: revisar conexion o IP'}
    elseif(!$dns.Success -and ($public.Success -or $tcp)){$cause='Possible system DNS fault / Posible fallo DNS del sistema'}
    elseif(!$tcp -and $ip.Received -eq 0){$cause='Internet endpoint unreachable or filtered; compare another device / Destino inaccesible o filtrado; compara otro equipo'}
    elseif($gp -and $gp.Received -gt 0 -and $gp.LossPct -ge 20){$cause='Possible local link instability / Posible inestabilidad local'}
    elseif($ip.Received -gt 0 -and ($ip.LossPct -ge 20 -or $ip.JitterMs -gt 25)){$cause='Possible upstream congestion or ICMP filtering / Posible congestion externa o filtrado ICMP'}
    elseif(!$dns.Success){$cause='DNS test failed; cause uncertain / Fallo de prueba DNS; causa incierta'}
    [pscustomobject]@{Gateway=$g;GatewayPing=$gp;InternetPing=$ip;SystemDNS=$dns;PublicDNS=$public;Tcp443=$tcp;LinkLocalCount=$aps.Count;Finding=$cause;Timestamp=(Get-Date)}
}
function Show-NexusNetwork($samples=4){
    Paint 'LAYERED NETWORK DIAGNOSIS / DIAGNOSTICO POR CAPAS'
    $r=Get-NexusNetwork $samples
    @($r.GatewayPing,$r.InternetPing)|Where-Object {$_}|Format-Table -AutoSize|Out-Host
    @($r.SystemDNS,$r.PublicDNS)|Format-Table -AutoSize|Out-Host
    Paint ('Gateway / Puerta de enlace: '+$r.Gateway)
    Paint ('TCP 443: '+$r.Tcp443+' | Link-local addresses: '+$r.LinkLocalCount)
    Paint $r.Finding Yellow
    Paint 'ICMP can be filtered; sample is not a guarantee / ICMP puede estar filtrado; la muestra no es garantia.' Gray
}
function Show-NexusStability($n=10){
    $g=Get-NexusGateway
    if($g){Measure-NexusPing $g $n|Format-List|Out-Host}
    Measure-NexusPing '1.1.1.1' $n|Format-List|Out-Host
    Paint 'Jitter = mean difference between successful RTT samples / variacion media entre muestras correctas.' Gray
}
function Show-NexusDns {
    @((Test-NexusDns),(Test-NexusDns '1.1.1.1'))|Format-Table -AutoSize
    Paint 'Results include cache and network effects; public DNS may be blocked by policy / Incluye efectos de cache y red; DNS publico puede estar bloqueado.' Gray
}
function Invoke-NexusFlush {
    if(!(Confirm-Nexus 'Clear only this PC DNS cache? / Vaciar solo la cache DNS de este PC?')){Paint 'Cancelled / Cancelado';return}
    Clear-DnsClientCache -ErrorAction Stop
    Paint 'Cache cleared / Cache vaciada'
    Test-NexusDns|Format-List
}
function Invoke-NexusFix {
    $before=Get-NexusNetwork 4
    Paint $before.Finding Yellow
    if(!$before.SystemDNS.Success -and ($before.PublicDNS.Success -or $before.Tcp443)){
        Paint 'DNS cache cleanup may help; it does not change DNS configuration / Vaciar cache puede ayudar; no cambia configuracion DNS.'
        Invoke-NexusFlush
        $after=Get-NexusNetwork 4
        @([pscustomobject]@{Stage='Before';DNS=$before.SystemDNS.Success;TCP=$before.Tcp443},[pscustomobject]@{Stage='After';DNS=$after.SystemDNS.Success;TCP=$after.Tcp443})|Format-Table
        Paint $after.Finding
    }else{Paint 'No targeted safe automatic repair indicated. Check adapter, router or provider / No se indica reparacion automatica segura. Revisa adaptador, router u operador.'}
}
function Show-NexusChannels {
    $lines=@(netsh.exe wlan show networks mode=bssid 2>&1)
    $channels=foreach($line in $lines){if("$line" -match '^\s*(Channel|Canal|Kanal|Canale)\s*:\s*(\d+)\s* {
    $builder=New-Object System.Text.StringBuilder
    for($i=0;$i -lt $width;$i++){if($script:rng.Next(5) -eq 0){[void]$builder.Append(' ')}else{[void]$builder.Append($script:rainChars[$script:rng.Next($script:rainChars.Length)])}}
    $builder.ToString()
}
function Console-Ready {
    try { return (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected -and [Console]::WindowWidth -ge 35 -and [Console]::WindowHeight -ge 13) } catch {return $false}
}
function Write-At($x,$y,$value,$color) {
    try {
        $top=[Console]::WindowTop
        $left=[Console]::WindowLeft
        $max=[Math]::Max(0,[Console]::WindowWidth-$x-1)
        if($y -ge [Console]::WindowHeight -or $max -eq 0){return}
        [Console]::SetCursorPosition($left+$x,$top+$y)
        [Console]::ForegroundColor=$color
        $str=[string]$value
        if($str.Length -gt $max){$str=$str.Substring(0,$max)}
        [Console]::Write($str.PadRight($max))
    }catch{}
}
function Animate-Rain($full=$false) {
    if(!(Console-Ready)){Paint 'Matrix animation unavailable in this console.';return}
    Clear-Host
    $w=[Math]::Min(160,[Console]::WindowWidth-1)
    $h=[Math]::Min(50,[Console]::WindowHeight-1)
    $heads=@(0..($w-1)|ForEach-Object {Get-Random -Minimum 0 -Maximum $h})
    $lens=@(0..($w-1)|ForEach-Object {Get-Random -Minimum 3 -Maximum 12})
    $oldCursor=[Console]::CursorVisible
    try {
        [Console]::CursorVisible=$false
        while($true){
            if([Console]::KeyAvailable){[void][Console]::ReadKey($true);break}
            for($x=0;$x -lt $w;$x+=2){
                $y=$heads[$x]
                foreach($d in @(0,1,$lens[$x])){
                    $row=($y-$d+$h)%$h
                    if($row -eq 0){continue}
                    try {
                        [Console]::SetCursorPosition([Console]::WindowLeft+$x,[Console]::WindowTop+$row)
                        if($d -eq 0){[Console]::ForegroundColor='White';[Console]::Write($script:rainChars[$script:rng.Next($script:rainChars.Length)])}
                        elseif($d -eq 1){[Console]::ForegroundColor=$script:tone;[Console]::Write($script:rainChars[$script:rng.Next($script:rainChars.Length)])}
                        else{[Console]::Write(' ')}
                    }catch{}
                }
                $heads[$x]=($y+1)%$h
            }
            Write-At 0 0 ' NEXUS MATRIX // RAIN MODE // ANY KEY TO EXIT ' $script:tone
            Start-Sleep -Milliseconds $script:delay
        }
    }finally{[Console]::CursorVisible=$oldCursor;Clear-Host}
}
function Read-Nexus {
    Clear-Host
    if(!(Console-Ready)){Paint ('NEXUS MATRIX OS 3.0 | '+$script:catalog.Count+' COMMANDS');return (Read-Host 'NEXUS@SYSTEM')}
    $buffer=''
    $index=$script:history.Count
    $tick=0
    $rainRows=@('','','','','','','','')
    $oldCursor=[Console]::CursorVisible
    try {
        [Console]::CursorVisible=$false
        while($true){
            $w=[Math]::Min(150,[Console]::WindowWidth-2)
            if($w -lt 30){return (Read-Host 'NEXUS')}
            $h=[Console]::WindowHeight
            if($h -lt 13){return (Read-Host 'NEXUS')}
            $rainRows=@((Get-RainLine $w)) + @($rainRows[0..6])
            for($y=0;$y -lt 3;$y++){Write-At 0 $y $rainRows[$y] $(if(($y+$tick)%3 -eq 0){'DarkGreen'}else{$script:tone})}
            Write-At 0 3 ('=' * $w) 'DarkGreen'
            Write-At 0 4 '     N E X U S   / /   M A T R I X   O S   3.0' $script:tone
            Write-At 0 5 ('     ONLINE  |  '+$script:catalog.Count+' COMMANDS  |  '+(Get-Date -Format 'HH:mm:ss')) 'White'
            Write-At 0 6 '     [OK] DIAGNOSTICS   [OK] COMMAND ENGINE   [OK] RAIN' $script:tone
            Write-At 0 7 '     help | auto | wdoctor | live | matrix | exit' 'Gray'
            Write-At 0 8 ('=' * $w) 'DarkGreen'
            $shown=$buffer
            if($shown.Length -gt ($w-19)){$shown=$shown.Substring($shown.Length-($w-19))}
            $cursor=if($tick%12 -lt 6){'_'}else{' '}
            Write-At 0 9 ('NEXUS@SYSTEM > '+$shown+$cursor) $script:tone
            for($y=10;$y -lt [Math]::Min($h-1,15);$y++){Write-At 0 $y $rainRows[$y-7] 'DarkGreen'}
            while([Console]::KeyAvailable){
                $k=[Console]::ReadKey($true)
                switch($k.Key){
                    'Enter' {return $buffer}
                    'Backspace' {if($buffer.Length){$buffer=$buffer.Substring(0,$buffer.Length-1)}}
                    'Escape' {$buffer=''}
                    'Tab' {if($buffer -and $buffer -notmatch '\s'){ $suggest=@($script:catalog|Where-Object {$_.Name.StartsWith($buffer,[StringComparison]::OrdinalIgnoreCase)}|Select-Object -First 1);if($suggest.Count){$buffer=$suggest[0].Name}}}
                    'UpArrow' {if($index -gt 0){$index--; $buffer=$script:history[$index]}}
                    'DownArrow' {if($index -lt $script:history.Count-1){$index++;$buffer=$script:history[$index]}else{$index=$script:history.Count;$buffer=''}}
                    default {if(-not [char]::IsControl($k.KeyChar) -and $buffer.Length -lt 240){$buffer+=$k.KeyChar}}
                }
            }
            $tick++;Start-Sleep -Milliseconds $script:delay
        }
    }finally{[Console]::CursorVisible=$oldCursor}
}
function Show-Catalog($filter=''){
    $matches=@($script:catalog | Where-Object { !$filter -or $_.Name -like "*$filter*" -or $_.EN -like "*$filter*" -or $_.ES -like "*$filter*" -or $_.Category -like "*$filter*" })
    if(!$matches.Count){Paint 'No matches / Sin resultados' Yellow;return}
    $size=12
    $page=0
    $pages=[Math]::Ceiling($matches.Count/$size)
    while($true){
        Clear-Host
        Paint ('NEXUS // HELP EN + ES // PAGE '+($page+1)+'/'+$pages+' // '+$matches.Count+' RESULTS')
        Paint 'Ranked by general utility / Ordenados por utilidad general' Gray
        $end=[Math]::Min($matches.Count,($page+1)*$size)
        for($i=$page*$size;$i -lt $end;$i++){
            $e=$matches[$i]
            Paint ('{0,3}. {1,-13} [{2}]' -f ($script:catalog.IndexOf($e)+1),$e.Name,$e.Category)
            Write-Host ('     EN: '+$e.EN) -ForegroundColor White
            Write-Host ('     ES: '+$e.ES) -ForegroundColor Gray
        }
        $choice=Read-Host '[N] Next / Siguiente  [P] Previous / Anterior  [number] Page  [Q] Exit / Salir'
        if($choice -eq 'q' -or !$choice){break}
        if($choice -eq 'n'){$page=[Math]::Min($pages-1,$page+1)}
        elseif($choice -eq 'p'){$page=[Math]::Max(0,$page-1)}
        elseif($choice -match '^\d{1,3}$'){$page=[Math]::Max(0,[Math]::Min($pages-1,[int]$choice-1))}
    }
}
function Invoke-Field($entry){
    $items=@(Get-CimInstance -ClassName $entry.Class -ErrorAction Stop)
    if(!$items.Count){Paint 'No matching device or counter / Sin dispositivo o contador disponible' Yellow;return}
    $p=$entry.Property
    if(!($items[0].CimInstanceProperties.Name -contains $p)){Paint 'Property not supported on this Windows version / Propiedad no compatible' Yellow;return}
    $rows=foreach($item in ($items | Select-Object -First 60)){
        $value=$item.$p
        $label=$item.Name
        if(!$label){$label=$item.DeviceID}
        if(!$label){$label=$entry.Class}
        if($null -eq $value){$value='N/A / No disponible'}
        elseif($value -is [array]){$value=$value -join ', '}
        [pscustomobject]@{Item=$label;Value=$value}
    }
    $rows | Format-Table -AutoSize -Wrap
    if($items.Count -gt 60){Paint 'Showing first 60 items / Primeros 60 elementos' Gray}
}
function Invoke-Calc($argText){
    if($argText -notmatch '^\s*(-?\d+(?:\.\d+)?)\s*([+*/-])\s*(-?\d+(?:\.\d+)?)\s*$'){Paint 'Usage / Uso: calc 12 * 8' Yellow;return}
    $a=[double]::Parse($Matches[1],[Globalization.CultureInfo]::InvariantCulture)
    $op=$Matches[2];$b=[double]::Parse($Matches[3],[Globalization.CultureInfo]::InvariantCulture)
    switch($op){'+'{$a+$b};'-'{$a-$b};'*'{$a*$b};'/'{if($b -eq 0){Paint 'Cannot divide by zero / Division por cero' Yellow}else{$a/$b}}}
}
$oldFg=$Host.UI.RawUI.ForegroundColor
$oldBg=$Host.UI.RawUI.BackgroundColor
$oldTitle=$Host.UI.RawUI.WindowTitle
try {
    $Host.UI.RawUI.BackgroundColor='Black'
    $Host.UI.RawUI.ForegroundColor=$script:tone
    $Host.UI.RawUI.WindowTitle='NEXUS MATRIX OS 3.0 | '+$script:catalog.Count+' COMMANDS'
    if($script:catalog.Count -ne 571 -or $script:lookup.Count -ne 571){throw 'Catalog integrity error'}
    while($true){
        $line=Read-Nexus
        if($null -eq $line){break}
        $line=$line.Trim()
        if(!$line){continue}
        $script:history.Add($line)
        if($script:sound){try{[Console]::Beep(880,45)}catch{}}
        $parts=$line -split '\s+',2
        $name=$parts[0].ToLowerInvariant()
        $argText=if($parts.Count -gt 1){$parts[1]}else{''}
        if($name -eq 'exit'){break}
        if($name -eq 'cls'){continue}
        if($name -eq 'matrix'){Animate-Rain $true;continue}
        if($name -eq 'help' -or $name -eq 'find'){Show-Catalog $argText;continue}
        Clear-Host
        if(!$script:lookup.ContainsKey($name)){Paint ('Unknown command / Comando desconocido: '+$name) Yellow;[void](Read-Host 'Enter to return / Pulsa Enter');continue}
        $e=$script:lookup[$name]
        Paint ('[ NEXUS // '+$name.ToUpperInvariant()+' ]')
        Write-Host ('EN: '+$e.EN)
        Write-Host ('ES: '+$e.ES)
        Write-Host ''
        try {
            if($e.Class){Invoke-Field $e | Out-Host}
            elseif($name -eq 'about'){Paint 'NEXUS MATRIX OS 3.0 - Windows diagnostic shell';Write-Host 'Not a standalone OS / No es un sistema operativo independiente.';Write-Host 'Diagnostics; changes require consent. Hardware support varies. / Diagnostico; los cambios requieren permiso. Compatibilidad variable.'}
            elseif($name -eq 'stats'){$script:catalog | Group-Object Category | Sort-Object Count -Descending | Format-Table Name,Count | Out-Host;Paint ('TOTAL: '+$script:catalog.Count)}
            elseif($name -eq 'speed'){switch($argText.ToLowerInvariant()){'slow'{$script:delay=130};'normal'{$script:delay=60};'fast'{$script:delay=25};default{Paint 'speed slow | normal | fast' Yellow}};Paint ('Frame delay / Intervalo: '+$script:delay+' ms')}
            elseif($name -eq 'theme'){switch($argText.ToLowerInvariant()){'green'{$script:tone='Green'};'cyan'{$script:tone='Cyan'};'amber'{$script:tone='Yellow'};default{Paint 'theme green | cyan | amber' Yellow}};Paint ('Theme / Tema: '+$script:tone)}
            elseif($name -eq 'calc'){Invoke-Calc $argText | Out-Host}
            else{& $e.Action | Out-Host}
        }catch{Paint ('Unavailable / No disponible: '+$_.Exception.Message) Yellow}
        Write-Host '';[void](Read-Host 'Enter to return / Pulsa Enter para volver')
    }
}finally{
    $Host.UI.RawUI.ForegroundColor=$oldFg
    $Host.UI.RawUI.BackgroundColor=$oldBg
    $Host.UI.RawUI.WindowTitle=$oldTitle
}
){[int]$Matches[2]}}
    $channels=@($channels)
    if(!$channels.Count){Paint 'No channel observations; Windows location access, adapter or language may limit results / Sin observaciones; permisos, adaptador o idioma pueden limitar resultados.' Yellow;return}
    $channels|Group-Object|Sort-Object {[int]$_.Name}|Select-Object @{n='Channel';e={$_.Name}},Count|Format-Table|Out-Host
    $scores=foreach($candidate in @(1,6,11)){
        $weight=0
        foreach($c in $channels){if($c -le 14){$weight+=[math]::Max(0,5-[math]::Abs($c-$candidate))}}
        [pscustomobject]@{Channel=$candidate;OverlapIndex=$weight}
    }
    $scores|Sort-Object OverlapIndex|Format-Table|Out-Host
    Paint 'Approximate 2.4 GHz overlap, assuming 20 MHz; channel number alone cannot always identify band. Not a spectrum analyzer / Solapamiento aproximado, no analizador de espectro.' Gray
}
function Show-NexusConflicts {
    $ips=@(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue)
    $duplicates=@($ips|Where-Object {$_.IPAddress -notmatch '^(127\.|169\.254\.)'}|Group-Object IPAddress|Where-Object Count -gt 1)
    if($duplicates.Count){$duplicates|Select-Object Name,Count|Format-Table}else{Paint 'No duplicate configured IPv4 across local interfaces / Sin IPv4 configuradas duplicadas en interfaces locales'}
    $ips|Where-Object {$_.AddressState -in @('Duplicate','Tentative') -or $_.IPAddress -like '169.254.*'}|Format-Table InterfaceAlias,IPAddress,AddressState
    Paint 'This does not prove absence of conflicts on other devices / No demuestra ausencia de conflictos en otros dispositivos.' Gray
}
function Show-NexusDrivers {
    Get-NetAdapter | Select-Object Name,Status,LinkSpeed,DriverInformation | Format-Table -Wrap|Out-Host
    Get-CimInstance Win32_PnPEntity | Where-Object {$_.PNPClass -eq 'Net' -and $_.ConfigManagerErrorCode -gt 0} | Select-Object Name,ConfigManagerErrorCode|Format-Table|Out-Host
    Paint 'Use Windows Update or device manufacturer for driver updates / Usa Windows Update o fabricante para actualizar.' Gray
}
function Add-NexusCoverage {
    $label=Read-Host 'Room or location / Estancia o lugar'
    if(!$label.Trim()){return}
    $raw=@(netsh.exe wlan show interfaces 2>&1)
    $signals=@(foreach($l in $raw){if("$l" -match '^\s*(Signal|Se.al|Signalst.rke|Segnale)\s*:\s*(\d+)%'){[int]$Matches[2]}})
    if(!$signals.Count){Paint 'Signal unavailable / Senal no disponible' Yellow;return}
    $script:coverage.Add([pscustomobject]@{Location=$label;SignalPct=$signals[0];Time=(Get-Date -Format 'HH:mm:ss')})
    Show-NexusCoverage
}
function Show-NexusCoverage {
    if(!$script:coverage.Count){Paint 'No samples; use wheat / Sin muestras; usa wheat';return}
    foreach($e in ($script:coverage|Sort-Object SignalPct -Descending)){Paint ('{0,-20} {1,3}% {2}' -f $e.Location,$e.SignalPct,('#'*[int]($e.SignalPct/5)))}
    Paint 'Signal percentage is adapter-reported; no floorplan interpolation / Porcentaje notificado por adaptador; sin interpolacion de plano.' Gray
}
function Show-NexusRouter {
    $g=Get-NexusGateway
    if(!$g){Paint 'No default IPv4 gateway / Sin puerta de enlace IPv4' Yellow;return}
    Paint ('Local gateway / Puerta de enlace: '+$g)
    Measure-NexusPing $g 3 | Format-List|Out-Host
    Paint ('Possible admin address / Posible direccion de administracion: https://'+$g)
    Paint 'Only manage your own authorized router with its normal credentials. Model-specific controls are not automated / Solo administra tu router autorizado con credenciales normales; no se automatizan ajustes especificos.' Gray
}
function Get-NexusSample {
    $os=Get-CimInstance Win32_OperatingSystem
    $cpu=Get-CimInstance Win32_Processor|Measure-Object LoadPercentage -Average
    $disk=Get-CimInstance Win32_LogicalDisk -Filter ("DeviceID='"+$env:SystemDrive+"'")|Select-Object -First 1
    $c=$null;$ram=$null;$free=$null
    if($null -ne $cpu.Average){$c=[math]::Round($cpu.Average,1)}
    if($os.TotalVisibleMemorySize){$ram=[math]::Round(100*(1-$os.FreePhysicalMemory/$os.TotalVisibleMemorySize),1)}
    if($disk.Size){$free=[math]::Round(100*$disk.FreeSpace/$disk.Size,1)}
    [pscustomobject]@{CPU=$c;RAM=$ram;DiskFree=$free;Timestamp=(Get-Date)}
}
function Show-NexusHealth {
    $m=Get-NexusSample
    $m|Format-List|Out-Host
    $score=100
    $known=0
    if($null -ne $m.CPU){$known++;if($m.CPU -gt 85){$score-=20}}
    if($null -ne $m.RAM){$known++;if($m.RAM -gt 90){$score-=30}elseif($m.RAM -gt 80){$score-=15}}
    if($null -ne $m.DiskFree){$known++;if($m.DiskFree -lt 10){$score-=35}elseif($m.DiskFree -lt 20){$score-=15}}
    if($known -eq 3){Paint ('Resource headroom index / Indice de margen de recursos: '+$score+'/100')}else{Paint 'Insufficient readings for score / Mediciones insuficientes' Yellow}
    Paint 'Heuristic snapshot, not hardware health guarantee / Indice orientativo instantaneo, no garantia de salud fisica.' Gray
    try{Get-PhysicalDisk | Select-Object FriendlyName,HealthStatus,OperationalStatus|Format-Table|Out-Host}catch{Paint 'Physical disk status unavailable / Estado de disco no disponible' Gray}
}
function Compare-NexusBaseline {
    if(!$script:baseline){Paint 'Run baseline first / Ejecuta baseline primero' Yellow;return}
    $now=Get-NexusSample
    foreach($p in @('CPU','RAM','DiskFree')){
        $before=$script:baseline.$p;$after=$now.$p
        $delta=if($null -ne $before -and $null -ne $after){[math]::Round($after-$before,1)}else{'N/A'}
        [pscustomobject]@{Metric=$p;Before=$before;Now=$after;DeltaPoints=$delta}
    }
    Paint 'Differences are not proof of optimization / Las diferencias no demuestran una optimizacion.' Gray
}
function Show-NexusLive($n=15){
    for($i=0;$i -lt $n;$i++){
        $m=Get-NexusSample
        foreach($p in @('CPU','RAM','DiskFree')){
            $v=$m.$p
            if($null -eq $v){Paint ($p+': N/A');continue}
            $bars=[math]::Max(0,[math]::Min(20,[int]($v/5)))
            $color=if(($p -eq 'DiskFree' -and $v -lt 10)-or($p -ne 'DiskFree' -and $v -gt 90)){'Yellow'}else{$script:tone}
            Paint ('{0,-9} {1,5}% [{2}{3}]' -f $p,$v,('#'*$bars),('.'*(20-$bars))) $color
        }
        Write-Host ('Sample / Muestra '+($i+1)+'/'+$n+' '+(Get-Date -Format HH:mm:ss))
        if($i -lt $n-1){Start-Sleep -Milliseconds 900}
    }
}
function Show-NexusBottleneck {
    $samples=@(1..3|ForEach-Object {Get-NexusSample;Start-Sleep -Milliseconds 350})
    $samples|Format-Table|Out-Host
    $cpu=($samples|Measure-Object CPU -Average).Average;$ram=($samples|Measure-Object RAM -Average).Average
    if($null -ne $cpu -and $cpu -ge 85){Paint 'CPU pressure observed / Presion CPU observada' Yellow}
    if($null -ne $ram -and $ram -ge 85){Paint 'RAM pressure observed / Presion RAM observada' Yellow}
    if($null -ne $cpu -and $null -ne $ram -and $cpu -lt 85 -and $ram -lt 85){Paint 'No sustained CPU/RAM saturation in this short sample / Sin saturacion CPU/RAM en esta muestra breve'}
    Paint 'GPU/FPS require game-specific frame telemetry; no exact bottleneck claim / GPU/FPS requieren telemetria del juego; no se afirma cuello exacto.' Gray
}
function Show-NexusTop {
    $a=@{};Get-Process|ForEach-Object {if($null -ne $_.CPU){$a[$_.Id]=$_.CPU}}
    $sw=[Diagnostics.Stopwatch]::StartNew();Start-Sleep -Milliseconds 1000
    $rows=foreach($p in Get-Process){if($a.ContainsKey($p.Id) -and $null -ne $p.CPU){[pscustomobject]@{Name=$p.ProcessName;PID=$p.Id;CPU_Pct=[math]::Round([math]::Max(0,100*($p.CPU-$a[$p.Id])/([math]::Max(.1,$sw.Elapsed.TotalSeconds)*[Environment]::ProcessorCount)),1);RAM_MB=[math]::Round($p.WorkingSet64/1MB)}}}
    $rows|Sort-Object CPU_Pct -Descending|Select-Object -First 12|Format-Table
}
function Invoke-NexusBench {
    $iterations=200000;$sum=0.0
    $sw=[Diagnostics.Stopwatch]::StartNew()
    for($i=1;$i -le $iterations;$i++){$sum+=[math]::Sqrt($i)}
    $sw.Stop()
    [pscustomobject]@{Iterations=$iterations;Seconds=[math]::Round($sw.Elapsed.TotalSeconds,4);OperationsPerSecond=[math]::Round($iterations/[math]::Max(.000001,$sw.Elapsed.TotalSeconds))}
    Paint 'PowerShell microbenchmark, not a gaming or hardware score / Microprueba PowerShell, no puntuacion de juegos.' Gray
}
function Show-NexusCrashes {
    try{
        $events=@(Get-WinEvent -FilterHashtable @{LogName='System';Level=1,2;StartTime=(Get-Date).AddDays(-7)} -MaxEvents 300 -ErrorAction Stop)
        $events|Group-Object ProviderName,Id|Sort-Object Count -Descending|Select-Object -First 12 Count,Name|Format-Table -Wrap
    }catch{Paint 'No accessible matching events, or event log unavailable / Sin eventos accesibles o registro no disponible' Gray}
    Paint 'Repeated sources indicate correlation, not causation / Fuentes repetidas indican correlacion, no causalidad.' Gray
}
function Invoke-NexusIntegrity {
    $admin=([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if(!$admin){Paint 'Requires authorized administrator session / Requiere sesion de administrador autorizada' Yellow;return}
    if(Confirm-Nexus 'Run SFC verify-only? / Ejecutar comprobacion SFC sin reparacion?'){sfc.exe /verifyonly;Paint ('Exit code / Codigo: '+$LASTEXITCODE)}
}
function Show-NexusTemp {
    $files=@(Get-ChildItem -LiteralPath $env:TEMP -File -ErrorAction SilentlyContinue)
    $bytes=($files|Measure-Object Length -Sum).Sum
    Paint ('Top-level temp files / Archivos temporales nivel superior: '+$files.Count+' | MB: '+[math]::Round($bytes/1MB,2))
    Paint 'Read-only estimate, subfolders excluded / Estimacion de solo lectura, subcarpetas excluidas.' Gray
}
function Show-NexusSecurity {
    try{Get-NetFirewallProfile|Format-Table Name,Enabled|Out-Host}catch{Paint 'Firewall state unavailable / Cortafuegos no disponible' Gray}
    try{Get-MpComputerStatus|Select-Object AntivirusEnabled,RealTimeProtectionEnabled,AntivirusSignatureLastUpdated|Format-List|Out-Host}catch{Paint 'Defender status unavailable / Defender no disponible' Gray}
    Paint 'No settings changed / No se modifican ajustes' Gray
}
function Show-NexusTopology {
    $r=Get-NexusNetwork 3
    Paint ('[ THIS PC ] --> [ GATEWAY '+$r.Gateway+' ] --> [ INTERNET TEST ]')
    Paint ('Gateway ICMP / ICMP puerta de enlace: '+$(if($r.GatewayPing){$r.GatewayPing.Received}else{'N/A'}))
    Paint ('Public ICMP replies / Respuestas ICMP publicas: '+$r.InternetPing.Received+' | TCP 443: '+$r.Tcp443)
    Paint $r.Finding Yellow
}
function Show-NexusThroughput {
    $first=@{};Get-NetAdapterStatistics|ForEach-Object {$first[$_.Name]=$_}
    $sw=[Diagnostics.Stopwatch]::StartNew();Start-Sleep -Seconds 2;$sw.Stop()
    foreach($a in Get-NetAdapterStatistics){
        if($first.ContainsKey($a.Name)){
            $b=$first[$a.Name]
            [pscustomobject]@{Adapter=$a.Name;RX_Mbps=[math]::Round([math]::Max(0,($a.ReceivedBytes-$b.ReceivedBytes)*8/1e6/$sw.Elapsed.TotalSeconds),3);TX_Mbps=[math]::Round([math]::Max(0,($a.SentBytes-$b.SentBytes)*8/1e6/$sw.Elapsed.TotalSeconds),3)}
        }
    }
    Paint 'Current traffic only, not a maximum speed test / Solo trafico actual, no prueba de velocidad maxima.' Gray
}
function Invoke-NexusAuto {
    Paint '[1/3] NETWORK / RED';Show-NexusNetwork 4
    Paint '[2/3] RESOURCE HEALTH / RECURSOS';Show-NexusHealth
    Paint '[3/3] SECURITY STATUS / SEGURIDAD';Show-NexusSecurity
}
function Save-NexusReport($kind){
    if(!(Confirm-Nexus 'Save diagnostic report locally? It may include local IP addresses / Guardar informe local? Puede incluir direcciones IP locales.')){return}
    $data=[ordered]@{Version='3.0';Created=(Get-Date);Network=(Get-NexusNetwork 5)}
    if($kind -eq 'combined'){$data.PC=Get-NexusSample}
    $folder=[Environment]::GetFolderPath('MyDocuments')
    if(!$folder){$folder=$env:TEMP}
    $file=Join-Path $folder ('NEXUS-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.json')
    $data|ConvertTo-Json -Depth 6|Set-Content -LiteralPath $file -Encoding UTF8
    Paint ('Saved / Guardado: '+$file)
}


$script:previousPower=$null
$script:powerChanged=$null
function Get-NexusActivePower {
    $out=@(powercfg.exe /getactivescheme)
    $found=[regex]::Match(($out -join ' '),'(?i)\b[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\b')
    if($found.Success){return $found.Value}
    return ''
}
function Invoke-NexusPower {
    $active=Get-NexusActivePower
    if(!$active){Paint 'Cannot determine current plan / No se identifica plan actual' Yellow;return}
    $list=@(powercfg.exe /list)
    $plans=@(foreach($line in $list){
        $m=[regex]::Match($line,'(?i)\b[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\b')
        if($m.Success){[pscustomobject]@{Id=$m.Value;Text=$line.Trim()}}
    })
    for($i=0;$i -lt $plans.Count;$i++){Write-Host (($i+1).ToString()+'. '+$plans[$i].Text)}
    $choice=Read-Host 'Choose existing plan number / Numero de plan existente'
    if($choice -notmatch '^\d{1,2} {
    $builder=New-Object System.Text.StringBuilder
    for($i=0;$i -lt $width;$i++){if($script:rng.Next(5) -eq 0){[void]$builder.Append(' ')}else{[void]$builder.Append($script:rainChars[$script:rng.Next($script:rainChars.Length)])}}
    $builder.ToString()
}
function Console-Ready {
    try { return (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected -and [Console]::WindowWidth -ge 35 -and [Console]::WindowHeight -ge 13) } catch {return $false}
}
function Write-At($x,$y,$value,$color) {
    try {
        $top=[Console]::WindowTop
        $left=[Console]::WindowLeft
        $max=[Math]::Max(0,[Console]::WindowWidth-$x-1)
        if($y -ge [Console]::WindowHeight -or $max -eq 0){return}
        [Console]::SetCursorPosition($left+$x,$top+$y)
        [Console]::ForegroundColor=$color
        $str=[string]$value
        if($str.Length -gt $max){$str=$str.Substring(0,$max)}
        [Console]::Write($str.PadRight($max))
    }catch{}
}
function Animate-Rain($full=$false) {
    if(!(Console-Ready)){Paint 'Matrix animation unavailable in this console.';return}
    Clear-Host
    $w=[Math]::Min(160,[Console]::WindowWidth-1)
    $h=[Math]::Min(50,[Console]::WindowHeight-1)
    $heads=@(0..($w-1)|ForEach-Object {Get-Random -Minimum 0 -Maximum $h})
    $lens=@(0..($w-1)|ForEach-Object {Get-Random -Minimum 3 -Maximum 12})
    $oldCursor=[Console]::CursorVisible
    try {
        [Console]::CursorVisible=$false
        while($true){
            if([Console]::KeyAvailable){[void][Console]::ReadKey($true);break}
            for($x=0;$x -lt $w;$x+=2){
                $y=$heads[$x]
                foreach($d in @(0,1,$lens[$x])){
                    $row=($y-$d+$h)%$h
                    if($row -eq 0){continue}
                    try {
                        [Console]::SetCursorPosition([Console]::WindowLeft+$x,[Console]::WindowTop+$row)
                        if($d -eq 0){[Console]::ForegroundColor='White';[Console]::Write($script:rainChars[$script:rng.Next($script:rainChars.Length)])}
                        elseif($d -eq 1){[Console]::ForegroundColor=$script:tone;[Console]::Write($script:rainChars[$script:rng.Next($script:rainChars.Length)])}
                        else{[Console]::Write(' ')}
                    }catch{}
                }
                $heads[$x]=($y+1)%$h
            }
            Write-At 0 0 ' NEXUS MATRIX // RAIN MODE // ANY KEY TO EXIT ' $script:tone
            Start-Sleep -Milliseconds $script:delay
        }
    }finally{[Console]::CursorVisible=$oldCursor;Clear-Host}
}
function Read-Nexus {
    Clear-Host
    if(!(Console-Ready)){Paint 'NEXUS MATRIX OS 3.0 | 500 COMMANDS';return (Read-Host 'NEXUS@SYSTEM')}
    $buffer=''
    $index=$script:history.Count
    $tick=0
    $rainRows=@('','','','','','','','')
    $oldCursor=[Console]::CursorVisible
    try {
        [Console]::CursorVisible=$false
        while($true){
            $w=[Math]::Min(150,[Console]::WindowWidth-2)
            if($w -lt 30){return (Read-Host 'NEXUS')}
            $h=[Console]::WindowHeight
            if($h -lt 13){return (Read-Host 'NEXUS')}
            $rainRows=@((Get-RainLine $w)) + @($rainRows[0..6])
            for($y=0;$y -lt 3;$y++){Write-At 0 $y $rainRows[$y] $(if(($y+$tick)%3 -eq 0){'DarkGreen'}else{$script:tone})}
            Write-At 0 3 ('=' * $w) 'DarkGreen'
            Write-At 0 4 '     N E X U S   / /   M A T R I X   O S   2.0' $script:tone
            Write-At 0 5 ('     ONLINE  |  '+$script:catalog.Count+' COMMANDS  |  '+(Get-Date -Format 'HH:mm:ss')) 'White'
            Write-At 0 6 '     [OK] DIAGNOSTICS   [OK] COMMAND ENGINE   [OK] RAIN' $script:tone
            Write-At 0 7 '     help | find wifi | check | cpu | matrix | stats | exit' 'Gray'
            Write-At 0 8 ('=' * $w) 'DarkGreen'
            $shown=$buffer
            if($shown.Length -gt ($w-19)){$shown=$shown.Substring($shown.Length-($w-19))}
            $cursor=if($tick%12 -lt 6){'_'}else{' '}
            Write-At 0 9 ('NEXUS@SYSTEM > '+$shown+$cursor) $script:tone
            for($y=10;$y -lt [Math]::Min($h-1,15);$y++){Write-At 0 $y $rainRows[$y-7] 'DarkGreen'}
            while([Console]::KeyAvailable){
                $k=[Console]::ReadKey($true)
                switch($k.Key){
                    'Enter' {return $buffer}
                    'Backspace' {if($buffer.Length){$buffer=$buffer.Substring(0,$buffer.Length-1)}}
                    'Escape' {$buffer=''}
                    'UpArrow' {if($index -gt 0){$index--; $buffer=$script:history[$index]}}
                    'DownArrow' {if($index -lt $script:history.Count-1){$index++;$buffer=$script:history[$index]}else{$index=$script:history.Count;$buffer=''}}
                    default {if(-not [char]::IsControl($k.KeyChar) -and $buffer.Length -lt 240){$buffer+=$k.KeyChar}}
                }
            }
            $tick++;Start-Sleep -Milliseconds $script:delay
        }
    }finally{[Console]::CursorVisible=$oldCursor}
}
function Show-Catalog($filter=''){
    $matches=@($script:catalog | Where-Object { !$filter -or $_.Name -like "*$filter*" -or $_.EN -like "*$filter*" -or $_.ES -like "*$filter*" -or $_.Category -like "*$filter*" })
    if(!$matches.Count){Paint 'No matches / Sin resultados' Yellow;return}
    $size=12
    $page=0
    $pages=[Math]::Ceiling($matches.Count/$size)
    while($true){
        Clear-Host
        Paint ('NEXUS // HELP EN + ES // PAGE '+($page+1)+'/'+$pages+' // '+$matches.Count+' RESULTS')
        Paint 'Ranked by general utility / Ordenados por utilidad general' Gray
        $end=[Math]::Min($matches.Count,($page+1)*$size)
        for($i=$page*$size;$i -lt $end;$i++){
            $e=$matches[$i]
            Paint ('{0,3}. {1,-13} [{2}]' -f ($script:catalog.IndexOf($e)+1),$e.Name,$e.Category)
            Write-Host ('     EN: '+$e.EN) -ForegroundColor White
            Write-Host ('     ES: '+$e.ES) -ForegroundColor Gray
        }
        $choice=Read-Host '[N] Next / Siguiente  [P] Previous / Anterior  [number] Page  [Q] Exit / Salir'
        if($choice -eq 'q' -or !$choice){break}
        if($choice -eq 'n'){$page=[Math]::Min($pages-1,$page+1)}
        elseif($choice -eq 'p'){$page=[Math]::Max(0,$page-1)}
        elseif($choice -match '^\d{1,3}$'){$page=[Math]::Max(0,[Math]::Min($pages-1,[int]$choice-1))}
    }
}
function Invoke-Field($entry){
    $items=@(Get-CimInstance -ClassName $entry.Class -ErrorAction Stop)
    if(!$items.Count){Paint 'No matching device or counter / Sin dispositivo o contador disponible' Yellow;return}
    $p=$entry.Property
    if(!($items[0].CimInstanceProperties.Name -contains $p)){Paint 'Property not supported on this Windows version / Propiedad no compatible' Yellow;return}
    $rows=foreach($item in ($items | Select-Object -First 60)){
        $value=$item.$p
        $label=$item.Name
        if(!$label){$label=$item.DeviceID}
        if(!$label){$label=$entry.Class}
        if($null -eq $value){$value='N/A / No disponible'}
        elseif($value -is [array]){$value=$value -join ', '}
        [pscustomobject]@{Item=$label;Value=$value}
    }
    $rows | Format-Table -AutoSize -Wrap
    if($items.Count -gt 60){Paint 'Showing first 60 items / Primeros 60 elementos' Gray}
}
function Invoke-Calc($argText){
    if($argText -notmatch '^\s*(-?\d+(?:\.\d+)?)\s*([+*/-])\s*(-?\d+(?:\.\d+)?)\s*$'){Paint 'Usage / Uso: calc 12 * 8' Yellow;return}
    $a=[double]::Parse($Matches[1],[Globalization.CultureInfo]::InvariantCulture)
    $op=$Matches[2];$b=[double]::Parse($Matches[3],[Globalization.CultureInfo]::InvariantCulture)
    switch($op){'+'{$a+$b};'-'{$a-$b};'*'{$a*$b};'/'{if($b -eq 0){Paint 'Cannot divide by zero / Division por cero' Yellow}else{$a/$b}}}
}
$oldFg=$Host.UI.RawUI.ForegroundColor
$oldBg=$Host.UI.RawUI.BackgroundColor
$oldTitle=$Host.UI.RawUI.WindowTitle
try {
    $Host.UI.RawUI.BackgroundColor='Black'
    $Host.UI.RawUI.ForegroundColor=$script:tone
    $Host.UI.RawUI.WindowTitle='NEXUS MATRIX OS 3.0 | 500 COMMANDS'
    if($script:catalog.Count -ne 500 -or $script:lookup.Count -ne 500){throw 'Catalog integrity error'}
    while($true){
        $line=Read-Nexus
        if($null -eq $line){break}
        $line=$line.Trim()
        if(!$line){continue}
        $script:history.Add($line)
        $parts=$line -split '\s+',2
        $name=$parts[0].ToLowerInvariant()
        $argText=if($parts.Count -gt 1){$parts[1]}else{''}
        if($name -eq 'exit'){break}
        if($name -eq 'cls'){continue}
        if($name -eq 'matrix'){Animate-Rain $true;continue}
        if($name -eq 'help' -or $name -eq 'find'){Show-Catalog $argText;continue}
        Clear-Host
        if(!$script:lookup.ContainsKey($name)){Paint ('Unknown command / Comando desconocido: '+$name) Yellow;[void](Read-Host 'Enter to return / Pulsa Enter');continue}
        $e=$script:lookup[$name]
        Paint ('[ NEXUS // '+$name.ToUpperInvariant()+' ]')
        Write-Host ('EN: '+$e.EN)
        Write-Host ('ES: '+$e.ES)
        Write-Host ''
        try {
            if($e.Class){Invoke-Field $e | Out-Host}
            elseif($name -eq 'about'){Paint 'NEXUS MATRIX OS 3.0 - Windows diagnostic shell';Write-Host 'Not a standalone OS / No es un sistema operativo independiente.';Write-Host 'Read-only tools; hardware and Windows support vary. / Diagnostico de solo lectura; depende del equipo y de Windows.'}
            elseif($name -eq 'stats'){$script:catalog | Group-Object Category | Sort-Object Count -Descending | Format-Table Name,Count | Out-Host;Paint ('TOTAL: '+$script:catalog.Count)}
            elseif($name -eq 'speed'){switch($argText.ToLowerInvariant()){'slow'{$script:delay=130};'normal'{$script:delay=60};'fast'{$script:delay=25};default{Paint 'speed slow | normal | fast' Yellow}};Paint ('Frame delay / Intervalo: '+$script:delay+' ms')}
            elseif($name -eq 'theme'){switch($argText.ToLowerInvariant()){'green'{$script:tone='Green'};'cyan'{$script:tone='Cyan'};'amber'{$script:tone='Yellow'};default{Paint 'theme green | cyan | amber' Yellow}};Paint ('Theme / Tema: '+$script:tone)}
            elseif($name -eq 'calc'){Invoke-Calc $argText | Out-Host}
            else{& $e.Action | Out-Host}
        }catch{Paint ('Unavailable / No disponible: '+$_.Exception.Message) Yellow}
        Write-Host '';[void](Read-Host 'Enter to return / Pulsa Enter para volver')
    }
}finally{
    $Host.UI.RawUI.ForegroundColor=$oldFg
    $Host.UI.RawUI.BackgroundColor=$oldBg
    $Host.UI.RawUI.WindowTitle=$oldTitle
}
 -or [int]$choice -lt 1 -or [int]$choice -gt $plans.Count){Paint 'Invalid choice / Opcion no valida' Yellow;return}
    $target=$plans[[int]$choice-1].Id
    if($target -eq $active){Paint 'Already active / Ya activo';return}
    if(!(Confirm-Nexus 'Change local PC power plan? This may increase power use and heat / Cambiar plan de energia local? Puede aumentar consumo y calor.')){return}
    powercfg.exe /setactive $target
    if($LASTEXITCODE -eq 0 -and (Get-NexusActivePower) -eq $target){
        if(!$script:previousPower){$script:previousPower=$active}
        $script:powerChanged=$target
        Paint 'Changed and verified / Cambiado y verificado. Use powerundo before closing NEXUS.'
    }else{Paint 'Power change failed or not verified / Cambio fallido o no verificado' Yellow}
}
function Undo-NexusPower {
    if(!$script:previousPower){Paint 'No saved previous plan / Sin plan anterior guardado';return}
    if((Get-NexusActivePower) -ne $script:powerChanged){Paint 'Plan changed externally; restore manually / Plan cambiado externamente; restaura manualmente' Yellow;return}
    if(!(Confirm-Nexus 'Restore previous local power plan? / Restaurar plan anterior local?')){return}
    powercfg.exe /setactive $script:previousPower
    if($LASTEXITCODE -eq 0 -and (Get-NexusActivePower) -eq $script:previousPower){
        $script:previousPower=$null;$script:powerChanged=$null
        Paint 'Restored and verified / Restaurado y verificado'
    }else{Paint 'Restore not verified / Restauracion no verificada' Yellow}
}
function Invoke-NexusWindowsRepair($mode){
    $admin=([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if(!$admin){Paint 'Requires authorized administrator session / Requiere sesion de administrador autorizada' Yellow;return}
    if($mode -eq 'check'){
        if(Confirm-Nexus 'Run DISM CheckHealth? / Ejecutar DISM CheckHealth?'){dism.exe /Online /Cleanup-Image /CheckHealth;Paint ('Exit code: '+$LASTEXITCODE)}
    }elseif($mode -eq 'sfc'){
        if(Confirm-Nexus 'Repair Windows protected files using SFC? May take time / Reparar archivos protegidos de Windows con SFC? Puede tardar.'){sfc.exe /scannow;Paint ('Exit code: '+$LASTEXITCODE)}
    }elseif($mode -eq 'dism'){
        if(Confirm-Nexus 'Repair Windows component store using DISM? May use Windows Update / Reparar almacen de Windows con DISM? Puede usar Windows Update.'){dism.exe /Online /Cleanup-Image /RestoreHealth;Paint ('Exit code: '+$LASTEXITCODE)}
    }
}
function Show-NexusGpu {
    try {
        $items=@(Get-CimInstance -ClassName Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -ErrorAction Stop)
        if(!$items.Count){Paint 'GPU engine counters unavailable / Contadores GPU no disponibles' Yellow;return}
        $items|Where-Object {$_.UtilizationPercentage -gt 0}|Sort-Object UtilizationPercentage -Descending|Select-Object -First 12 Name,UtilizationPercentage|Format-Table -Wrap|Out-Host
        Paint 'Per-engine counters; do not sum into total GPU percentage / Contadores por motor; no sumar como porcentaje total GPU.' Gray
    }catch{Paint 'GPU engine provider unavailable / Proveedor de motores GPU no disponible' Yellow}
}
function Show-NexusDiskTrend {
    for($i=1;$i -le 5;$i++){
        Paint ('Sample / Muestra '+$i+'/5')
        Get-CimInstance Win32_PerfFormattedData_PerfDisk_PhysicalDisk | Where-Object Name -eq '_Total' | Select-Object Name,@{n='ReadMBs';e={[math]::Round($_.DiskReadBytesPersec/1e6,2)}},@{n='WriteMBs';e={[math]::Round($_.DiskWriteBytesPersec/1e6,2)}},CurrentDiskQueueLength | Format-Table|Out-Host
        if($i -lt 5){Start-Sleep -Seconds 1}
    }
}

function Get-RainLine($width) {
    $builder=New-Object System.Text.StringBuilder
    for($i=0;$i -lt $width;$i++){if($script:rng.Next(5) -eq 0){[void]$builder.Append(' ')}else{[void]$builder.Append($script:rainChars[$script:rng.Next($script:rainChars.Length)])}}
    $builder.ToString()
}
function Console-Ready {
    try { return (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected -and [Console]::WindowWidth -ge 35 -and [Console]::WindowHeight -ge 13) } catch {return $false}
}
function Write-At($x,$y,$value,$color) {
    try {
        $top=[Console]::WindowTop
        $left=[Console]::WindowLeft
        $max=[Math]::Max(0,[Console]::WindowWidth-$x-1)
        if($y -ge [Console]::WindowHeight -or $max -eq 0){return}
        [Console]::SetCursorPosition($left+$x,$top+$y)
        [Console]::ForegroundColor=$color
        $str=[string]$value
        if($str.Length -gt $max){$str=$str.Substring(0,$max)}
        [Console]::Write($str.PadRight($max))
    }catch{}
}
function Animate-Rain($full=$false) {
    if(!(Console-Ready)){Paint 'Matrix animation unavailable in this console.';return}
    Clear-Host
    $w=[Math]::Min(160,[Console]::WindowWidth-1)
    $h=[Math]::Min(50,[Console]::WindowHeight-1)
    $heads=@(0..($w-1)|ForEach-Object {Get-Random -Minimum 0 -Maximum $h})
    $lens=@(0..($w-1)|ForEach-Object {Get-Random -Minimum 3 -Maximum 12})
    $oldCursor=[Console]::CursorVisible
    try {
        [Console]::CursorVisible=$false
        while($true){
            if([Console]::KeyAvailable){[void][Console]::ReadKey($true);break}
            for($x=0;$x -lt $w;$x+=2){
                $y=$heads[$x]
                foreach($d in @(0,1,$lens[$x])){
                    $row=($y-$d+$h)%$h
                    if($row -eq 0){continue}
                    try {
                        [Console]::SetCursorPosition([Console]::WindowLeft+$x,[Console]::WindowTop+$row)
                        if($d -eq 0){[Console]::ForegroundColor='White';[Console]::Write($script:rainChars[$script:rng.Next($script:rainChars.Length)])}
                        elseif($d -eq 1){[Console]::ForegroundColor=$script:tone;[Console]::Write($script:rainChars[$script:rng.Next($script:rainChars.Length)])}
                        else{[Console]::Write(' ')}
                    }catch{}
                }
                $heads[$x]=($y+1)%$h
            }
            Write-At 0 0 ' NEXUS MATRIX // RAIN MODE // ANY KEY TO EXIT ' $script:tone
            Start-Sleep -Milliseconds $script:delay
        }
    }finally{[Console]::CursorVisible=$oldCursor;Clear-Host}
}
function Read-Nexus {
    Clear-Host
    if(!(Console-Ready)){Paint 'NEXUS MATRIX OS 3.0 | 500 COMMANDS';return (Read-Host 'NEXUS@SYSTEM')}
    $buffer=''
    $index=$script:history.Count
    $tick=0
    $rainRows=@('','','','','','','','')
    $oldCursor=[Console]::CursorVisible
    try {
        [Console]::CursorVisible=$false
        while($true){
            $w=[Math]::Min(150,[Console]::WindowWidth-2)
            if($w -lt 30){return (Read-Host 'NEXUS')}
            $h=[Console]::WindowHeight
            if($h -lt 13){return (Read-Host 'NEXUS')}
            $rainRows=@((Get-RainLine $w)) + @($rainRows[0..6])
            for($y=0;$y -lt 3;$y++){Write-At 0 $y $rainRows[$y] $(if(($y+$tick)%3 -eq 0){'DarkGreen'}else{$script:tone})}
            Write-At 0 3 ('=' * $w) 'DarkGreen'
            Write-At 0 4 '     N E X U S   / /   M A T R I X   O S   2.0' $script:tone
            Write-At 0 5 ('     ONLINE  |  '+$script:catalog.Count+' COMMANDS  |  '+(Get-Date -Format 'HH:mm:ss')) 'White'
            Write-At 0 6 '     [OK] DIAGNOSTICS   [OK] COMMAND ENGINE   [OK] RAIN' $script:tone
            Write-At 0 7 '     help | find wifi | check | cpu | matrix | stats | exit' 'Gray'
            Write-At 0 8 ('=' * $w) 'DarkGreen'
            $shown=$buffer
            if($shown.Length -gt ($w-19)){$shown=$shown.Substring($shown.Length-($w-19))}
            $cursor=if($tick%12 -lt 6){'_'}else{' '}
            Write-At 0 9 ('NEXUS@SYSTEM > '+$shown+$cursor) $script:tone
            for($y=10;$y -lt [Math]::Min($h-1,15);$y++){Write-At 0 $y $rainRows[$y-7] 'DarkGreen'}
            while([Console]::KeyAvailable){
                $k=[Console]::ReadKey($true)
                switch($k.Key){
                    'Enter' {return $buffer}
                    'Backspace' {if($buffer.Length){$buffer=$buffer.Substring(0,$buffer.Length-1)}}
                    'Escape' {$buffer=''}
                    'UpArrow' {if($index -gt 0){$index--; $buffer=$script:history[$index]}}
                    'DownArrow' {if($index -lt $script:history.Count-1){$index++;$buffer=$script:history[$index]}else{$index=$script:history.Count;$buffer=''}}
                    default {if(-not [char]::IsControl($k.KeyChar) -and $buffer.Length -lt 240){$buffer+=$k.KeyChar}}
                }
            }
            $tick++;Start-Sleep -Milliseconds $script:delay
        }
    }finally{[Console]::CursorVisible=$oldCursor}
}
function Show-Catalog($filter=''){
    $matches=@($script:catalog | Where-Object { !$filter -or $_.Name -like "*$filter*" -or $_.EN -like "*$filter*" -or $_.ES -like "*$filter*" -or $_.Category -like "*$filter*" })
    if(!$matches.Count){Paint 'No matches / Sin resultados' Yellow;return}
    $size=12
    $page=0
    $pages=[Math]::Ceiling($matches.Count/$size)
    while($true){
        Clear-Host
        Paint ('NEXUS // HELP EN + ES // PAGE '+($page+1)+'/'+$pages+' // '+$matches.Count+' RESULTS')
        Paint 'Ranked by general utility / Ordenados por utilidad general' Gray
        $end=[Math]::Min($matches.Count,($page+1)*$size)
        for($i=$page*$size;$i -lt $end;$i++){
            $e=$matches[$i]
            Paint ('{0,3}. {1,-13} [{2}]' -f ($script:catalog.IndexOf($e)+1),$e.Name,$e.Category)
            Write-Host ('     EN: '+$e.EN) -ForegroundColor White
            Write-Host ('     ES: '+$e.ES) -ForegroundColor Gray
        }
        $choice=Read-Host '[N] Next / Siguiente  [P] Previous / Anterior  [number] Page  [Q] Exit / Salir'
        if($choice -eq 'q' -or !$choice){break}
        if($choice -eq 'n'){$page=[Math]::Min($pages-1,$page+1)}
        elseif($choice -eq 'p'){$page=[Math]::Max(0,$page-1)}
        elseif($choice -match '^\d{1,3}$'){$page=[Math]::Max(0,[Math]::Min($pages-1,[int]$choice-1))}
    }
}
function Invoke-Field($entry){
    $items=@(Get-CimInstance -ClassName $entry.Class -ErrorAction Stop)
    if(!$items.Count){Paint 'No matching device or counter / Sin dispositivo o contador disponible' Yellow;return}
    $p=$entry.Property
    if(!($items[0].CimInstanceProperties.Name -contains $p)){Paint 'Property not supported on this Windows version / Propiedad no compatible' Yellow;return}
    $rows=foreach($item in ($items | Select-Object -First 60)){
        $value=$item.$p
        $label=$item.Name
        if(!$label){$label=$item.DeviceID}
        if(!$label){$label=$entry.Class}
        if($null -eq $value){$value='N/A / No disponible'}
        elseif($value -is [array]){$value=$value -join ', '}
        [pscustomobject]@{Item=$label;Value=$value}
    }
    $rows | Format-Table -AutoSize -Wrap
    if($items.Count -gt 60){Paint 'Showing first 60 items / Primeros 60 elementos' Gray}
}
function Invoke-Calc($argText){
    if($argText -notmatch '^\s*(-?\d+(?:\.\d+)?)\s*([+*/-])\s*(-?\d+(?:\.\d+)?)\s*$'){Paint 'Usage / Uso: calc 12 * 8' Yellow;return}
    $a=[double]::Parse($Matches[1],[Globalization.CultureInfo]::InvariantCulture)
    $op=$Matches[2];$b=[double]::Parse($Matches[3],[Globalization.CultureInfo]::InvariantCulture)
    switch($op){'+'{$a+$b};'-'{$a-$b};'*'{$a*$b};'/'{if($b -eq 0){Paint 'Cannot divide by zero / Division por cero' Yellow}else{$a/$b}}}
}
$oldFg=$Host.UI.RawUI.ForegroundColor
$oldBg=$Host.UI.RawUI.BackgroundColor
$oldTitle=$Host.UI.RawUI.WindowTitle
try {
    $Host.UI.RawUI.BackgroundColor='Black'
    $Host.UI.RawUI.ForegroundColor=$script:tone
    $Host.UI.RawUI.WindowTitle='NEXUS MATRIX OS 3.0 | 500 COMMANDS'
    if($script:catalog.Count -ne 500 -or $script:lookup.Count -ne 500){throw 'Catalog integrity error'}
    while($true){
        $line=Read-Nexus
        if($null -eq $line){break}
        $line=$line.Trim()
        if(!$line){continue}
        $script:history.Add($line)
        $parts=$line -split '\s+',2
        $name=$parts[0].ToLowerInvariant()
        $argText=if($parts.Count -gt 1){$parts[1]}else{''}
        if($name -eq 'exit'){break}
        if($name -eq 'cls'){continue}
        if($name -eq 'matrix'){Animate-Rain $true;continue}
        if($name -eq 'help' -or $name -eq 'find'){Show-Catalog $argText;continue}
        Clear-Host
        if(!$script:lookup.ContainsKey($name)){Paint ('Unknown command / Comando desconocido: '+$name) Yellow;[void](Read-Host 'Enter to return / Pulsa Enter');continue}
        $e=$script:lookup[$name]
        Paint ('[ NEXUS // '+$name.ToUpperInvariant()+' ]')
        Write-Host ('EN: '+$e.EN)
        Write-Host ('ES: '+$e.ES)
        Write-Host ''
        try {
            if($e.Class){Invoke-Field $e | Out-Host}
            elseif($name -eq 'about'){Paint 'NEXUS MATRIX OS 3.0 - Windows diagnostic shell';Write-Host 'Not a standalone OS / No es un sistema operativo independiente.';Write-Host 'Read-only tools; hardware and Windows support vary. / Diagnostico de solo lectura; depende del equipo y de Windows.'}
            elseif($name -eq 'stats'){$script:catalog | Group-Object Category | Sort-Object Count -Descending | Format-Table Name,Count | Out-Host;Paint ('TOTAL: '+$script:catalog.Count)}
            elseif($name -eq 'speed'){switch($argText.ToLowerInvariant()){'slow'{$script:delay=130};'normal'{$script:delay=60};'fast'{$script:delay=25};default{Paint 'speed slow | normal | fast' Yellow}};Paint ('Frame delay / Intervalo: '+$script:delay+' ms')}
            elseif($name -eq 'theme'){switch($argText.ToLowerInvariant()){'green'{$script:tone='Green'};'cyan'{$script:tone='Cyan'};'amber'{$script:tone='Yellow'};default{Paint 'theme green | cyan | amber' Yellow}};Paint ('Theme / Tema: '+$script:tone)}
            elseif($name -eq 'calc'){Invoke-Calc $argText | Out-Host}
            else{& $e.Action | Out-Host}
        }catch{Paint ('Unavailable / No disponible: '+$_.Exception.Message) Yellow}
        Write-Host '';[void](Read-Host 'Enter to return / Pulsa Enter para volver')
    }
}finally{
    $Host.UI.RawUI.ForegroundColor=$oldFg
    $Host.UI.RawUI.BackgroundColor=$oldBg
    $Host.UI.RawUI.WindowTitle=$oldTitle
}
