@echo off
setlocal
set "NEXUS_SELF=%~f0"
set "NEXUS_MODE=%~1"
powershell.exe -NoLogo -NoProfile -Command "$s=Get-Content -LiteralPath $env:NEXUS_SELF -Raw -Encoding UTF8; $m=[regex]::Match($s,'(?m)^# NEXUS_PAYLOAD\r?$'); if(!$m.Success){Write-Error 'NEXUS payload missing';exit 1}; $src=$s.Substring($m.Index); $tokens=$null; $errors=$null; $ast=[System.Management.Automation.Language.Parser]::ParseInput($src,[ref]$tokens,[ref]$errors); if($errors.Count){$errors | ForEach-Object {Write-Host ('[PARSE ERROR] Line '+$_.Extent.StartLineNumber+': '+$_.Message) -ForegroundColor Red};exit 1}; if($env:NEXUS_MODE -eq '--check'){Write-Host '[OK] PowerShell syntax validated' -ForegroundColor Green;exit 0}; try {& ($ast.GetScriptBlock())} catch {Write-Host ('[NEXUS ERROR] '+$_.Exception.Message) -ForegroundColor Red;exit 1}"
set "NEXUS_RC=%ERRORLEVEL%"
endlocal & exit /b %NEXUS_RC%
# NEXUS_PAYLOAD
$ErrorActionPreference='Stop'
$script:catalog=New-Object 'System.Collections.Generic.List[object]'
$script:lookup=@{}
$script:tone='Green'
$script:version='4.6.8'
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
Add-Command 'auto' 'Run integrated diagnosis and offer targeted repair' 'Diagnostico integrado y oferta de reparacion dirigida' 'Smart' { Invoke-NexusAutoPlus }
Add-Command 'wdoctor' 'Infer likely network fault from layered tests' 'Inferir causa probable del fallo de red mediante pruebas por capas' 'WiFi' { Show-NexusNetwork }
Add-Command 'wfix' 'Diagnose and offer DNS cache or DHCP repair' 'Diagnosticar y ofrecer reparacion DNS o DHCP' 'WiFi' { Invoke-NexusNetworkRepair }
Add-Command 'wdeep' 'Show detailed connectivity and stability results' 'Mostrar conectividad y estabilidad detalladas' 'WiFi' { Show-NexusNetwork 12 }
Add-Command 'wstable' 'Measure latency, loss and jitter over repeated samples' 'Medir latencia, perdidas y variacion con muestras repetidas' 'WiFi' { Show-NexusStability 20 }
Add-Command 'wloss' 'Compare packet loss at gateway and public test IP' 'Comparar perdidas en puerta de enlace e IP publica' 'WiFi' { Show-NexusStability 12 }
Add-Command 'wlag' 'Compare local and internet round-trip times' 'Comparar latencias locales y de Internet' 'WiFi' { Show-NexusStability 8 }
Add-Command 'wdns' 'Compare DNS and offer cache repair when indicated' 'Comparar DNS y ofrecer reparacion de cache si procede' 'WiFi' { Show-NexusDns; Invoke-NexusFix }
Add-Command 'wchannel' 'Count visible networks by channel and rank 2.4 GHz candidates' 'Contar redes visibles por canal y clasificar candidatos de 2,4 GHz' 'WiFi' { Show-NexusChannels }
Add-Command 'wsmart' 'Recommend stability changes from measured symptoms' 'Recomendar cambios de estabilidad a partir de sintomas medidos' 'WiFi' { Show-NexusNetwork 8 }
Add-Command 'wconflict' 'Flag possible local IP configuration conflicts' 'Detectar posibles conflictos de configuracion IP local' 'WiFi' { Show-NexusConflicts }
Add-Command 'wdriver' 'Correlate wireless adapter errors and driver state' 'Relacionar errores de adaptador inalambrico y estado de controlador' 'WiFi' { Show-NexusDrivers }
Add-Command 'wboost' 'Review wireless driver and offer reversible power tuning' 'Revisar controlador Wi-Fi y ofrecer ajuste reversible de energia' 'WiFi' { Invoke-NexusWifiTune }
Add-Command 'wheat' 'Collect labelled signal samples and show a room coverage table' 'Recoger muestras de senal etiquetadas y mostrar tabla de cobertura' 'WiFi' { Add-NexusCoverage }
Add-Command 'wmap' 'Show recorded room coverage samples' 'Mostrar muestras de cobertura por estancia' 'WiFi' { Show-NexusCoverage }
Add-Command 'wclear' 'Clear in-memory coverage samples after confirmation' 'Borrar muestras de cobertura en memoria previa confirmacion' 'WiFi' { if(Confirm-Nexus 'Clear coverage samples / Borrar muestras'){ $script:coverage.Clear() } }
Add-Command 'wreport' 'Export measured network diagnosis to a local report' 'Exportar diagnostico de red medido a informe local' 'WiFi' { Save-NexusReport 'network' }
Add-Command 'wreset' 'Renew selected local DHCP interface with consent' 'Renovar DHCP de interfaz local elegida con permiso' 'Repair' { Invoke-NexusDhcpRenew }
Add-Command 'dnsflush' 'Clear local DNS cache after explicit consent' 'Vaciar cache DNS local tras consentimiento explicito' 'Repair' { Invoke-NexusFlush }
Add-Command 'router' 'Show gateway and open authorized router admin page with consent' 'Mostrar puerta de enlace y abrir administracion autorizada con permiso' 'Router' { Open-NexusRouter }
Add-Command 'rinfo' 'Show gateway and optional authenticated OpenWrt information' 'Mostrar puerta de enlace e informacion OpenWrt autenticada opcional' 'Router' { Show-NexusRouter; if(Confirm-Nexus 'Query an owned OpenWrt router? / Consultar router OpenWrt propio?'){Show-NexusOpenWrt 'info'} }
Add-Command 'rhealth' 'Separate probable local, upstream and DNS faults' 'Distinguir posibles fallos locales, externos y DNS' 'Router' { Show-NexusNetwork 8 }
Add-Command 'ropt' 'Provide measured router tuning recommendations' 'Proporcionar recomendaciones de ajuste del router basadas en mediciones' 'Router' { Show-NexusChannels; Show-NexusNetwork 5 }
Add-Command 'rboost' 'Recommend router placement and channel changes' 'Recomendar ubicacion y canales del router' 'Router' { Show-NexusChannels; Paint 'Use Ethernet for comparison; place router high and unobstructed / Compara por cable; coloca el router alto y despejado.' }
Add-Command 'rchannel' 'Measure overlap and offer reversible OpenWrt 2.4 GHz channel change' 'Medir solapamiento y ofrecer cambio reversible de canal OpenWrt 2,4 GHz' 'Router' { Invoke-NexusRouterChannel }
Add-Command 'rdns' 'Compare DNS and open authorized router settings' 'Comparar DNS y abrir configuracion autorizada del router' 'Router' { Show-NexusRouterTask 'dns' }
Add-Command 'rqos' 'Assess latency and open authorized QoS settings' 'Evaluar latencia y abrir ajustes QoS autorizados' 'Router' { Show-NexusRouterTask 'qos' }
Add-Command 'rdevices' 'Show cached local neighbors and offer router client list access' 'Mostrar vecinos locales y ofrecer acceso a lista del router' 'Router' { Get-NetNeighbor -AddressFamily IPv4 | Where-Object {$_.State -in @('Reachable','Stale','Delay','Probe')} | Select-Object InterfaceAlias,IPAddress,State | Format-Table | Out-Host; Show-NexusRouterTask 'devices' }
Add-Command 'rbackup' 'Save non-secret OpenWrt radio settings or open full vendor backup' 'Guardar ajustes no secretos OpenWrt o abrir copia completa oficial' 'Router' { if(Confirm-Nexus 'Save selective settings from owned OpenWrt? / Guardar ajustes selectivos de OpenWrt propio?'){Save-NexusRouterSettings}else{Show-NexusRouterTask 'backup'} }
Add-Command 'rfirmware' 'Check matching OpenWrt release metadata or open vendor firmware controls' 'Comprobar versiones OpenWrt compatibles o abrir controles oficiales' 'Router' { if(Confirm-Nexus 'Check owned OpenWrt router? / Comprobar router OpenWrt propio?'){Show-NexusRouterFirmware}else{Show-NexusRouterTask 'firmware'} }
Add-Command 'rrestart' 'Offer authenticated OpenWrt reboot or manual vendor controls' 'Ofrecer reinicio autenticado OpenWrt o controles manuales' 'Router' { if(Confirm-Nexus 'Use OpenWrt SSH on your own router? / Usar SSH OpenWrt en tu router propio?'){Show-NexusOpenWrt 'reboot'}else{Show-NexusRouterTask 'restart'} }
Add-Command 'health' 'Combine resource and recent event diagnostics' 'Combinar diagnostico de recursos y eventos recientes' 'Smart' { Show-NexusHealth; Show-NexusCrashes }
Add-Command 'deephealth' 'Combine resource, storage and event diagnostics' 'Combinar diagnostico de recursos, almacenamiento y eventos' 'Smart' { Show-NexusHealth; Show-NexusCrashes }
Add-Command 'predict' 'Compare measurements against a saved in-session baseline' 'Comparar medidas con una referencia guardada en la sesion' 'Smart' { Compare-NexusBaseline }
Add-Command 'anomaly' 'Flag deviations from baseline, not a security verdict' 'Detectar desviaciones de referencia, no un veredicto de seguridad' 'Smart' { Compare-NexusBaseline }
Add-Command 'baseline' 'Save real PC measurements in memory' 'Guardar mediciones reales del PC en memoria' 'Performance' { $script:baseline=Get-NexusSample; $script:baseline | Format-List }
Add-Command 'compare' 'Compare current CPU RAM and disk against baseline' 'Comparar CPU RAM y disco actuales con referencia' 'Performance' { Compare-NexusBaseline }
Add-Command 'live' 'Display real CPU RAM and free storage repeatedly' 'Mostrar CPU RAM y almacenamiento libre reales repetidamente' 'Performance' { Show-NexusLive }
Add-Command 'autopilot' 'Monitor measured resource thresholds for ten samples' 'Supervisar umbrales de recursos medidos durante diez muestras' 'Performance' { Show-NexusLive 10 }
Add-Command 'bottle' 'Identify resource pressure without claiming exact game bottlenecks' 'Identificar presion de recursos sin afirmar cuellos exactos de juegos' 'Performance' { Show-NexusBottleneck }
Add-Command 'fpsboost' 'Find CPU and memory pressure and give gaming recommendations' 'Identificar presion CPU y memoria y recomendar mejoras para juegos' 'Performance' { Show-NexusBottleneck; Show-NexusTop }
Add-Command 'fps' 'Analyze resource pressure and optional real frame-time CSV' 'Analizar recursos y CSV opcional de tiempos reales de fotogramas' 'Performance' { Show-NexusFrameGuide; if(Confirm-Nexus 'Import measured frame times? / Importar tiempos medidos?'){Show-NexusFrameCsv} }
Add-Command 'boost' 'Measure performance and offer a reversible power adjustment' 'Medir rendimiento y ofrecer ajuste reversible de energia' 'Performance' { Show-NexusHealth; Show-NexusTop; Invoke-NexusGaming }
Add-Command 'gaming' 'Measure resource pressure and select an existing power plan' 'Medir presion de recursos y elegir plan de energia existente' 'Performance' { Invoke-NexusGaming }
Add-Command 'bench' 'Run a short measured CPU calculation benchmark' 'Ejecutar prueba breve y medida de calculo CPU' 'Performance' { Invoke-NexusBench }
Add-Command 'crash' 'Group recent system errors by source and event ID' 'Agrupar errores recientes por origen e identificador' 'Smart' { Show-NexusCrashes }
Add-Command 'repair' 'Check integrity and offer authorized Windows file repair' 'Comprobar integridad y ofrecer reparacion autorizada de archivos Windows' 'Repair' { Invoke-NexusRepairPlus }
Add-Command 'autofix' 'Diagnose and offer confirmed targeted repairs' 'Diagnosticar y ofrecer reparaciones dirigidas confirmadas' 'Repair' { Invoke-NexusAutoPlus }
Add-Command 'ultimate' 'Run integrated extended diagnostics' 'Ejecutar diagnostico integrado ampliado' 'Smart' { Invoke-NexusAuto; Show-NexusChannels; Show-NexusCrashes; Show-NexusTop }
Add-Command 'clean' 'Preview and move old temporary files into persistent recovery' 'Previsualizar y mover temporales antiguos a recuperacion persistente' 'Performance' { Invoke-NexusClean }
Add-Command 'rollback' 'Offer rollback of temporary moves Wi-Fi power plan and supported router channel' 'Ofrecer restauracion de temporales energia Wi-Fi plan y canal compatible' 'Repair' { Undo-NexusClean; Undo-NexusWifiTune; Undo-NexusSavedPower; if(Read-NexusState 'router-channel.json'){Undo-NexusRouterChannel} }
Add-Command 'security' 'Review protection connections and optional pending updates' 'Revisar proteccion conexiones y actualizaciones opcionales' 'Security' { Show-NexusSecurity; Show-NexusConnectionReview; Show-NexusPending }
Add-Command 'netmap' 'Draw local PC to gateway to public test endpoint status' 'Dibujar estado PC a puerta de enlace a destino publico de prueba' 'WiFi' { Show-NexusTopology }
Add-Command 'remote' 'Offer authenticated domain diagnostics or interactive support' 'Ofrecer diagnostico autenticado de dominio o asistencia interactiva' 'Security' { if(Confirm-Nexus 'Read health of an authorized domain PC? / Leer salud de PC de dominio autorizado?'){Show-NexusRemoteHealth}else{Show-NexusSupport} }
Add-Command 'report' 'Export combined local diagnostic results after confirmation' 'Exportar resultados locales combinados tras confirmacion' 'Smart' { Save-NexusReport 'combined' }
Add-Command 'history' 'Show commands entered in the current session' 'Mostrar comandos introducidos en la sesion actual' 'Core' { $script:history | Select-Object -Last 25 }
Add-Command 'latency' 'Measure internet and gateway latency distributions' 'Medir distribuciones de latencia de Internet y puerta de enlace' 'WiFi' { Show-NexusStability 15 }
Add-Command 'wspeed' 'Measure short internet download throughput with consent' 'Medir descarga breve de Internet con consentimiento' 'WiFi' { Invoke-NexusDownloadTest }
Add-Command 'rtt' 'Measure gateway latency statistics' 'Medir estadisticas de latencia de puerta de enlace' 'WiFi' { $g=Get-NexusGateway;if($g){Measure-NexusPing $g 15 | Format-List}else{Paint 'No gateway / Sin puerta de enlace' Yellow} }
Add-Command 'loss' 'Measure public test endpoint packet loss' 'Medir perdidas hacia destino publico de prueba' 'WiFi' { Measure-NexusPing '1.1.1.1' 15 | Format-List }
Add-Command 'soundfx' 'Toggle optional command confirmation sound' 'Alternar sonido opcional de confirmacion de comandos' 'Core' { $script:sound=-not $script:sound; Paint ('Sound / Sonido: '+$script:sound);if($script:sound){try{[Console]::Beep(880,60);[Console]::Beep(1175,60)}catch{}} }
Add-Command 'audit' 'Check command catalog uniqueness and module registrations' 'Comprobar unicidad del catalogo y registro de modulos' 'Core' { Paint ('Entries / Entradas: '+$script:catalog.Count); Paint ('Unique / Unicas: '+$script:lookup.Count); Paint ('Advanced / Avanzadas: '+$script:advancedCount) }
Add-Command 'poweropt' 'Select an existing power plan with confirmation and save previous plan' 'Seleccionar plan de energia existente con confirmacion y guardar el anterior' 'Performance' { Invoke-NexusPower }
Add-Command 'powerundo' 'Restore saved previous local power plan' 'Restaurar plan de energia local anterior guardado' 'Repair' { Undo-NexusSavedPower }
Add-Command 'sfcfix' 'Repair Windows protected files with explicit administrator consent' 'Reparar archivos protegidos de Windows con consentimiento de administrador' 'Repair' { Invoke-NexusWindowsRepair 'sfc' }
Add-Command 'imagecheck' 'Check Windows component store health without repairing it' 'Comprobar salud del almacen de componentes de Windows sin repararlo' 'Repair' { Invoke-NexusWindowsRepair 'check' }
Add-Command 'imagefix' 'Repair Windows component store with explicit administrator consent' 'Reparar almacen de componentes de Windows con consentimiento de administrador' 'Repair' { Invoke-NexusWindowsRepair 'dism' }
Add-Command 'gpulive' 'Sample actual Windows GPU engine utilization when available' 'Muestrear uso real de motores GPU si Windows lo ofrece' 'Performance' { Show-NexusGpu }
Add-Command 'nettrend' 'Monitor gateway and public latency across five windows' 'Supervisar latencia de puerta de enlace e Internet en cinco intervalos' 'WiFi' { for($i=1;$i -le 5;$i++){Paint ('Window / Intervalo '+$i); Show-NexusStability 3} }
Add-Command 'disktrend' 'Measure live disk read and write throughput' 'Medir lectura y escritura de disco en directo' 'Performance' { Show-NexusDiskTrend }
Add-Command 'hash' 'Calculate SHA256 of a user-selected local file' 'Calcular SHA256 de un archivo local seleccionado' 'Security' { $f=Read-Host 'Local file path / Ruta local'; if(Test-Path -LiteralPath $f -PathType Leaf){Get-FileHash -LiteralPath $f -Algorithm SHA256|Format-List}else{Paint 'File not found / Archivo no encontrado' Yellow} }
Add-Command 'cleanundo' 'Restore saved temporary files across Nexus sessions' 'Restaurar temporales guardados entre sesiones Nexus' 'Repair' { Undo-NexusClean }
Add-Command 'pending' 'Check applicable Windows updates without installing' 'Consultar actualizaciones aplicables sin instalar' 'Security' { Show-NexusPending }
Add-Command 'connreview' 'Review local established connections and process owners' 'Revisar conexiones locales establecidas y sus procesos' 'Security' { Show-NexusConnectionReview }
Add-Command 'update' 'Verify and stage newer release for explicit review' 'Verificar y guardar version nueva para revision explicita' 'Core' { Invoke-NexusStageUpdate }
Add-Command 'traffic' 'Measure current network adapter traffic' 'Medir trafico actual de adaptadores' 'WiFi' { Show-NexusThroughput }
Add-Command 'panel' 'Open native graphical Matrix dashboard with measured telemetry' 'Abrir panel grafico Matrix nativo con telemetria medida' 'Core' { Show-NexusPanel }
Add-Command 'waudit' 'Review wireless driver and power capabilities' 'Revisar capacidades de controlador y energia Wi-Fi' 'WiFi' { Show-NexusWifiAudit }
Add-Command 'wundo' 'Restore saved wireless adapter power setting' 'Restaurar ajuste de energia Wi-Fi guardado' 'Repair' { Undo-NexusWifiTune }
Add-Command 'backups' 'Show saved rollback records' 'Mostrar registros de restauracion guardados' 'Repair' { Show-NexusBackupStatus }
Add-Command 'compreport' 'Save measured before and after comparison locally' 'Guardar comparacion medida antes y despues en local' 'Performance' { Save-NexusComparison }
Add-Command 'moduleset' 'Show actual module capabilities and known limitations' 'Mostrar capacidades reales y limitaciones conocidas' 'Core' { Show-NexusCapabilities }
Add-Command 'lang' 'Choose language of help and command descriptions' 'Elegir idioma de ayuda y descripciones' 'Core' { Paint 'Usage / Uso: lang es | en | both' }
Add-Command 'rboard' 'Read OpenWrt model firmware and resource status via existing SSH' 'Leer modelo firmware y recursos OpenWrt por SSH existente' 'Router' { Show-NexusOpenWrt 'info' }
Add-Command 'rradios' 'Read OpenWrt channel band and width without reading credentials' 'Leer canal banda y ancho OpenWrt sin leer credenciales' 'Router' { Show-NexusOpenWrt 'radios' }
Add-Command 'rhealthpc' 'Read authorized remote Windows resource metrics using Kerberos' 'Leer recursos Windows remotos autorizados mediante Kerberos' 'Security' { Show-NexusRemoteHealth }
Add-Command 'frames' 'Compute FPS and frame-time statistics from measured local CSV' 'Calcular FPS y tiempos desde CSV local medido' 'Performance' { Show-NexusFrameCsv }
Add-Command 'selftest' 'Run catalog and pure calculation checks without changing system' 'Ejecutar pruebas de catalogo y calculos sin cambiar sistema' 'Core' { Invoke-NexusSelfTest }
Add-Command 'release' 'Check available published version without saving files' 'Consultar version publicada sin guardar archivos' 'Core' { Show-NexusUpdateInfo }
Add-Command 'rsupport' 'Open interactive remote support with visible consent' 'Abrir asistencia remota interactiva con permiso visible' 'Security' { Show-NexusSupport }
Add-Command 'cleanlist' 'List recoverable temporary files and their size' 'Listar temporales recuperables y su tamano' 'Repair' { Show-NexusRecovery }
Add-Command 'cleanpurge' 'Permanently delete only reviewed Nexus recovery files' 'Eliminar definitivamente solo archivos revisados de recuperacion Nexus' 'Repair' { Invoke-NexusPurge }
Add-Command 'rundo' 'Restore a saved supported OpenWrt channel change' 'Restaurar cambio de canal OpenWrt compatible guardado' 'Router' { Undo-NexusRouterChannel }
Add-Command 'universe' 'Show Universe modules and actual service status' 'Mostrar modulos Universe y estado real del servicio' 'Universe' { Show-NexusUniverse }
Add-Command 'ai' 'Chat inside Nexus with free local model' 'Chatear dentro de Nexus con modelo local gratuito' 'Universe' { Show-NexusAI }
Add-Command 'aiweb' 'Open ChatGPT web with consent' 'Abrir ChatGPT web con permiso' 'Universe' { Open-NexusAiWeb }
Add-Command 'aibook' 'Generate a chapter using local AI' 'Generar un capitulo con IA local' 'Universe' { Add-NexusAiBook $argText }
Add-Command 'social' 'Open shared editorial reading feed' 'Abrir catalogo editorial de lectura compartido' 'Universe' { Show-NexusUniverseFeed 'all' }
Add-Command 'feed' 'Read shared catalog in chronological or selected genre order' 'Leer catalogo compartido cronologico o por generos elegidos' 'Universe' { Show-NexusUniverseFeed 'all' }
Add-Command 'shorts' 'Open vertical 9:16 short-text reader' 'Abrir lector vertical 9:16 de textos cortos' 'Universe' { Show-NexusShorts }
Add-Command 'next' 'Move to next available recommended item' 'Pasar al siguiente contenido recomendado disponible' 'Universe' { Move-NexusUniverse 1 }
Add-Command 'prev' 'Move to previous item' 'Volver al contenido anterior' 'Universe' { Move-NexusUniverse -1 }
Add-Command 'search' 'Search shared catalog by ID date title author or genre' 'Buscar catalogo por ID fecha titulo autor o genero' 'Universe' { Find-NexusUniverse $argText }
Add-Command 'books' 'List shared books and private drafts' 'Listar libros compartidos y borradores privados' 'Universe' { Show-NexusCatalogTable @(Get-NexusGlobalCatalog|Where-Object Kind -eq 'book');Show-NexusCatalogTable @(Get-NexusLocalBooks) }
Add-Command 'write' 'Write a private long book' 'Escribir un libro largo privado' 'Universe' { New-NexusBook 'book' }
Add-Command 'chapter' 'Append a chapter to a private book' 'Anadir capitulo a un libro privado' 'Universe' { Add-NexusBookChapter $argText }
Add-Command 'post' 'Write a private short text draft' 'Escribir borrador de texto corto privado' 'Universe' { New-NexusBook 'short' }
Add-Command 'read' 'Read local or shared text with page navigation' 'Leer texto local o compartido con paginas' 'Universe' { Show-NexusReader $argText }
Add-Command 'bookopen' 'Export text and offer Windows Notepad reader' 'Exportar texto y ofrecer lector Bloc de notas' 'Universe' { Export-NexusBook $argText 'txt' }
Add-Command 'bookpdf' 'Open print-ready local HTML for Windows Print to PDF' 'Abrir HTML local para imprimir a PDF en Windows' 'Universe' { Export-NexusBook $argText 'html' }
Add-Command 'publish' 'Submit local content to worldwide moderated Supabase feed' 'Enviar contenido a revision mundial de Supabase' 'Universe' { Send-NexusCloudPublication $argText }
Add-Command 'like' 'Toggle local like for current publication' 'Alternar me gusta local de publicacion actual' 'Universe' { Set-NexusUniverseReaction 'Likes' }
Add-Command 'save' 'Toggle local favorite for current publication' 'Alternar favorito local de publicacion actual' 'Universe' { Set-NexusUniverseReaction 'Saved' }
Add-Command 'saved' 'List locally saved shared publications' 'Listar publicaciones compartidas guardadas localmente' 'Universe' { $p=Get-NexusUniversePrefs;Show-NexusCatalogTable @(Get-NexusGlobalCatalog|Where-Object {$_.Id -in $p.Saved}) }
Add-Command 'profile' 'Show local preferences and counts without online account' 'Mostrar preferencias y recuentos locales sin cuenta global' 'Universe' { Show-NexusUniverseProfile }
Add-Command 'privacy' 'Choose genres chronological order or reset local preferences' 'Elegir generos orden cronologico o borrar preferencias' 'Universe' { Show-NexusUniversePrivacy }
Add-Command 'latest' 'List shared catalog by latest publication date' 'Listar catalogo compartido por fecha reciente' 'Universe' { Show-NexusCatalogTable @(Get-NexusGlobalCatalog|Sort-Object Date -Descending) }
Add-Command 'reportpost' 'Save a report locally without sending to a server' 'Guardar denuncia local sin enviarla a servidor' 'Universe' { Save-NexusPostReport }
Add-Command 'refreshfeed' 'Refresh shared catalog from GitHub' 'Actualizar catalogo compartido desde GitHub' 'Universe' { Show-NexusUniverseFeed 'all' -Refresh }
Add-Command 'video' 'Open an explicitly selected local video in Windows' 'Abrir video local seleccionado en Windows' 'Universe' { Show-NexusLocalVideo }
Add-Command 'exitfeed' 'Clear current feed navigation state' 'Limpiar estado de navegacion del catalogo' 'Universe' { $script:universeQueue=@();$script:universeIndex=0;Paint 'Feed closed / Catalogo cerrado' }
Add-Command 'upload' 'Create private text PDF TXT or MP4 up to 5 GB from native media studio' 'Crear texto PDF TXT o MP4 hasta 5 GB en biblioteca privada' 'Universe' { Show-NexusUploadCenter }
Add-Command 'bookedit' 'Open native graphical editor for a private book' 'Abrir editor grafico nativo para libro privado' 'Universe' { Edit-NexusLocalBook $argText }
Add-Command 'global' 'Read the live public worldwide feed' 'Leer publicaciones mundiales reales de Internet' 'Universe' { Show-NexusWorldFeed }
Add-Command 'globalsetup' 'Configure and validate trusted hosted HTTPS origin' 'Configurar y validar origen HTTPS alojado de confianza' 'Universe' { Set-NexusCommunityUrl }
Add-Command 'globalstatus' 'Check actual hosted community service status' 'Comprobar estado real de comunidad alojada' 'Universe' { Show-NexusCommunityStatus }
Add-Command 'globalvideos' 'Open shared moderated video feed' 'Abrir catalogo compartido de videos moderados' 'Universe' { Show-NexusWorldFeed 'video' }
Add-Command 'globalbooks' 'Open shared moderated book catalog' 'Abrir biblioteca compartida moderada' 'Universe' { Show-NexusWorldFeed 'book' }
Add-Command 'globalshorts' 'Open shared moderated short-text feed' 'Abrir textos cortos compartidos moderados' 'Universe' { Show-NexusWorldFeed 'short' }
Add-Command 'globalpost' 'Create worldwide submission inside Nexus' 'Crear publicacion mundial dentro de Nexus' 'Universe' { Show-NexusUploadCenter }
Add-Command 'globallogin' 'Check native account sign-in and show submissions' 'Comprobar inicio de sesion y publicaciones' 'Universe' { Show-NexusCloudMine }
Add-Command 'globalsignup' 'Register invited worldwide account without email' 'Registrar cuenta mundial por invitacion sin correo' 'Universe' { Register-NexusCloud }
Add-Command 'globalai' 'Open integrated local AI instead of a browser' 'Abrir IA local integrada sin navegador' 'Universe' { Show-NexusAI }
Add-Command 'globalprivacy' 'Open account privacy and recommendations' 'Abrir privacidad y recomendaciones de cuenta' 'Universe' { Open-NexusCommunity '/privacy' }
Add-Command 'globalfavorites' 'Open account-scoped favorites' 'Abrir favoritos asociados a la cuenta' 'Universe' { Open-NexusCommunity '/saved' }
Add-Command 'globalmoderate' 'Review submissions using moderator account' 'Revisar publicaciones con cuenta moderadora' 'Universe' { Show-NexusCloudModeration }
Add-Command 'globalmine' 'Show worldwide submission status for authenticated account' 'Consultar estado de envios mundiales' 'Universe' { Show-NexusCloudMine }
Add-Command 'aisetup' 'Choose and download a local model with consent' 'Elegir y descargar modelo local con permiso' 'Universe' { Invoke-NexusAiSetup }
Add-Command 'aistatus' 'Check local AI and installed model' 'Comprobar IA local y modelo instalado' 'Universe' { Show-NexusAiStatus }
Add-Command 'aiclear' 'Clear AI conversation from memory' 'Borrar conversacion IA de memoria' 'Universe' { $script:aiHistory.Clear();Paint 'Conversation cleared / Conversacion borrada' }
Add-Command 'mission' 'Native mission dashboard with six real metrics and shortcuts' 'Panel de misiones con seis metricas reales y accesos' 'Core' { $script:queuedCommand=Show-NexusMissionControl }
Add-Command 'palette' 'Search all commands in native graphical palette' 'Buscar todos los comandos en paleta grafica nativa' 'Core' { Show-NexusPalette }
Add-Command 'capture' 'Capture measured telemetry to local CSV' 'Capturar telemetria medida en CSV local' 'Performance' { Save-NexusTelemetry }
Add-Command 'gpuinfo' 'Read supported NVIDIA temperature memory clocks and power' 'Leer temperatura memoria frecuencia y potencia NVIDIA compatibles' 'Performance' { Show-NexusGpuDetails }
Add-Command 'drivemap' 'Display actual used and free storage gauges' 'Mostrar barras reales de almacenamiento' 'Performance' { Show-NexusStorageMap }
Add-Command 'startupreview' 'Review startup entries without modifying them' 'Revisar entradas de inicio sin modificarlas' 'Performance' { Show-NexusStartupReview }
Add-Command 'reliability' 'Summarize recent critical and error system events' 'Resumir eventos criticos y errores recientes' 'Smart' { Show-NexusReliability }
Add-Command 'aiask' 'Ask one question inside Nexus using local AI' 'Preguntar dentro de Nexus mediante IA local' 'Universe' { Show-NexusAiAsk $argText }
Add-Command 'aiexplain' 'Ask local AI to explain measured resource sample' 'Pedir a IA local explicar muestra medida de recursos' 'Universe' { Show-NexusAiExplain }
Add-Command 'aistory' 'Generate first chapter and save private book draft' 'Generar primer capitulo y guardar borrador privado' 'Universe' { Show-NexusAiStory }
Add-Command 'focus' 'Run a local focus countdown with cancel option' 'Ejecutar temporizador local con opcion de cancelar' 'Core' { Show-NexusFocus }
Add-Command 'bookforge' 'Generate a reviewed multi-chapter private book with local AI' 'Generar libro privado de varios capitulos revisados con IA local' 'Universe' { Show-NexusBookForge }
Add-Command 'aiexport' 'Save current local AI chat as a private text file' 'Guardar chat IA local actual como texto privado' 'Universe' { Show-NexusAiTranscript }
Add-Command 'sessionstats' 'Summarize recognized command use in this session' 'Resumir uso de comandos reconocidos en esta sesion' 'Core' { Show-NexusSessionStats }
Add-Command 'desktop' 'Open integrated Infinity desktop with six native applications' 'Abrir escritorio Infinity integrado con seis aplicaciones nativas' 'Core' { Show-NexusDesktop 'home' }
Add-Command 'aistudio' 'Open native streaming local AI chat with cancellation' 'Abrir chat IA local grafico con respuesta progresiva y cancelacion' 'Universe' { Show-NexusDesktop 'chat' }
Add-Command 'studio' 'Open integrated private book studio' 'Abrir estudio integrado de libros privados' 'Universe' { Show-NexusDesktop 'books' }
Add-Command 'discover' 'Open integrated editorial reading feed' 'Abrir catalogo editorial integrado' 'Universe' { Show-NexusDesktop 'feed' }
Add-Command 'workspace' 'Open local private notes workspace' 'Abrir espacio de notas privadas locales' 'Core' { Show-NexusDesktop 'notes' }
Add-Command 'medialibrary' 'List private local PDF and MP4 assets' 'Listar archivos PDF y MP4 privados locales' 'Universe' { Show-NexusMediaLibrary }
Add-Command 'mediaopen' 'Open selected private media in Windows reader or player' 'Abrir archivo privado en lector o reproductor Windows' 'Universe' { Open-NexusMedia $argText }
Add-Command 'mediacheck' 'Verify stored private file SHA256 integrity' 'Verificar integridad SHA256 de archivo privado' 'Universe' { Test-NexusMediaIntegrity $argText }
Add-Command 'ivanguys' 'Open the official IVANGUYS games studio (F10)' 'Abrir la web oficial de videojuegos IVANGUYS (F10)' 'Core' { Open-NexusExternal 'ivanguys' }
Add-Command 'youtube' 'Open the IVANGUYS YouTube channel (Ctrl+Y)' 'Abrir el canal de YouTube de IVANGUYS (Ctrl+Y)' 'Core' { Open-NexusExternal 'youtube' }
Add-Command 'capabilities' 'Open the full project presentation (Ctrl+P)' 'Abrir la presentacion completa de NEXUS (Ctrl+P)' 'Core' { Show-NexusCapabilities }
Add-Command 'overclock' 'Inspect hardware tuning support and open official UEFI settings with consent' 'Centro de overclock: compatibilidad, mediciones y acceso UEFI autorizado' 'Performance' { Show-NexusOverclock }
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
$script:advancedCount=93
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
    $channels=foreach($line in $lines){if("$line" -match '^\s*(Channel|Canal|Kanal|Canale)\s*:\s*(\d+)\s*$'){[int]$Matches[2]}}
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
        if($i -lt $n-1){Test-NexusHomeKey;Start-Sleep -Milliseconds 900}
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
    $data=[ordered]@{Version=$script:version;Created=(Get-Date);Network=(Get-NexusNetwork 5)}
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
    if($choice -notmatch '^\d{1,2}$' -or [int]$choice -lt 1 -or [int]$choice -gt $plans.Count){Paint 'Invalid choice / Opcion no valida' Yellow;return}
    $target=$plans[[int]$choice-1].Id
    if($target -eq $active){Paint 'Already active / Ya activo';return}
    if(!(Confirm-Nexus 'Change local PC power plan? This may increase power use and heat / Cambiar plan de energia local? Puede aumentar consumo y calor.')){return}
    Save-NexusPowerRecord $active $target
    powercfg.exe /setactive $target
    if($LASTEXITCODE -eq 0 -and (Get-NexusActivePower) -eq $target){
        if(!$script:previousPower){$script:previousPower=$active}
        $script:powerChanged=$target
        Paint 'Changed and verified / Cambiado y verificado. Use powerundo even after closing NEXUS.'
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


$script:dashJob=$null
$script:dashData=$null
$script:dashNext=[datetime]::MinValue
$script:tempMoves=New-Object 'System.Collections.Generic.List[object]'
$script:powerSnapshot=$null
function Test-NexusAdmin {
    return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
function Start-NexusBoot {
    if(!(Console-Ready)){return}
    Clear-Host
    $steps=@('CATALOG / CATALOGO','MATRIX RENDERER / MOTOR MATRIX','LOCAL DIAGNOSTICS / DIAGNOSTICO LOCAL','CONSENT GUARD / CONTROL DE PERMISOS','READY / LISTO')
    for($i=0;$i -lt $steps.Count;$i++){
        Write-At 0 1 (Get-RainLine ([Math]::Min(100,[Console]::WindowWidth-2))) 'DarkGreen'
        Write-At 0 3 '     N E X U S  //  M A T R I X' $script:tone
        Write-At 0 5 ('     ['+('#'*(4*($i+1)))+('.'*(20-4*($i+1)))+']') $script:tone
        Write-At 0 7 ('     '+$steps[$i]) 'White'
        Start-Sleep -Milliseconds 100
    }
    Clear-Host
}
function Update-NexusDashboard {
    try{
        if($script:dashJob -and $script:dashJob.State -in @('Completed','Failed','Stopped')){
            $result=@(Receive-Job -Job $script:dashJob -ErrorAction SilentlyContinue)
            if($result.Count){$script:dashData=$result[-1]}
            Remove-Job -Job $script:dashJob -Force -ErrorAction SilentlyContinue
            $script:dashJob=$null
            $script:dashNext=(Get-Date).AddSeconds(4)
        }
        if(!$script:dashJob -and (Get-Date) -ge $script:dashNext){
            $script:dashJob=Start-Job -ScriptBlock {
                $ErrorActionPreference='SilentlyContinue'
                $cpu=(Get-CimInstance Win32_Processor|Measure-Object LoadPercentage -Average).Average
                $o=Get-CimInstance Win32_OperatingSystem
                $ram=$null;if($o.TotalVisibleMemorySize){$ram=[math]::Round(100*(1-$o.FreePhysicalMemory/$o.TotalVisibleMemorySize),1)}
                $gpu=$null
                $eng=@(Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine|Where-Object {$null -ne $_.UtilizationPercentage})
                if($eng.Count){$gpu=($eng|Measure-Object UtilizationPercentage -Maximum).Maximum}
                $gateway=Get-NetRoute -AddressFamily IPv4 -DestinationPrefix '0.0.0.0/0'|Where-Object {$_.NextHop -ne '0.0.0.0'}|Sort-Object RouteMetric|Select-Object -First 1
                $rtt=$null
                if($gateway){$p=New-Object Net.NetworkInformation.Ping;try{$x=$p.Send($gateway.NextHop,600);if($x.Status -eq 'Success'){$rtt=$x.RoundtripTime}}catch{}finally{$p.Dispose()}}
                [pscustomobject]@{CPU=$cpu;RAM=$ram;GPU=$gpu;Gateway=[bool]$gateway;RTT=$rtt;At=(Get-Date)}
            }
        }
    }catch{$script:dashNext=(Get-Date).AddSeconds(10)}
}
function Stop-NexusDashboard {
    if($script:dashJob){Stop-Job -Job $script:dashJob -ErrorAction SilentlyContinue;Remove-Job -Job $script:dashJob -Force -ErrorAction SilentlyContinue;$script:dashJob=$null}
}
function Format-NexusGauge($name,$value,$width=12){
    if($null -eq $value){return ('{0,-10} --% [{1}]' -f $name,('.'*$width))}
    $fill=[math]::Max(0,[math]::Min($width,[int]($value*$width/100)))
    return ('{0,-10} {1,5}% [{2}{3}]' -f $name,[math]::Round($value,1),('#'*$fill),('.'*($width-$fill)))
}
function Show-NexusDashboardLines {
    $d=$script:dashData
    if($d -and ((Get-Date)-[datetime]$d.At).TotalSeconds -gt 30){$d=$null}
    Write-At 0 6 (Format-NexusGauge 'CPU' $d.CPU) $script:tone
    Write-At 0 7 (Format-NexusGauge 'RAM' $d.RAM) $script:tone
    Write-At 0 8 (Format-NexusGauge 'GPU engine' $d.GPU) $script:tone
    $net=if(!$d){'SAMPLING / MIDIENDO'}elseif($d.Gateway){'GATEWAY FOUND / PUERTA DETECTADA'}else{'NO GATEWAY / SIN PUERTA'}
    $rtt=if($null -ne $d.RTT){[string]$d.RTT+' ms'}else{'N/A'}
    Write-At 0 9 ('NET: '+$net+' | GW RTT: '+$rtt) 'White'
}
function Invoke-NexusDownloadTest {
    if(!(Confirm-Nexus 'Download up to 5 MB from Cloudflare for a single-stream test? / Descargar hasta 5 MB de Cloudflare para medir?')){return}
    $temp=[IO.Path]::GetTempFileName()
    try{
        $sw=[Diagnostics.Stopwatch]::StartNew()
        $out=& curl.exe --fail --silent --show-error --max-time 25 --max-filesize 5000000 -o $temp 'https://speed.cloudflare.com/__down?bytes=5000000'
        $code=$LASTEXITCODE;$sw.Stop()
        $bytes=(Get-Item -LiteralPath $temp).Length
        if($code -ne 0 -or $bytes -ne 5000000){Paint 'Incomplete transfer / Descarga incompleta' Yellow;return}
        [pscustomobject]@{Bytes=$bytes;Seconds=[math]::Round($sw.Elapsed.TotalSeconds,2);DownloadMbps=[math]::Round($bytes*8/1e6/[math]::Max(.001,$sw.Elapsed.TotalSeconds),2)}
        Paint 'Single short download, not maximum ISP speed or upload / Descarga breve individual, no velocidad maxima ni subida.' Gray
    }finally{Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue}
}
function Invoke-NexusDhcpRenew {
    if(!(Test-NexusAdmin)){Paint 'Administrator required / Requiere administrador' Yellow;return}
    $items=@(Get-NetIPInterface -AddressFamily IPv4 | Where-Object {$_.Dhcp -eq 'Enabled' -and $_.ConnectionState -eq 'Connected' -and $_.InterfaceAlias -notlike '*Loopback*'})
    if(!$items.Count){Paint 'No active DHCP interfaces / Sin interfaces DHCP activas' Yellow;return}
    for($i=0;$i -lt $items.Count;$i++){Write-Host ('{0}. {1}' -f ($i+1),$items[$i].InterfaceAlias)}
    $choice=Read-Host 'Local interface number / Numero de interfaz local'
    if($choice -notmatch '^\d{1,3}$' -or [int]$choice -lt 1 -or [int]$choice -gt $items.Count){Paint 'Invalid choice / Opcion no valida' Yellow;return}
    $adapter=$items[[int]$choice-1]
    if(!(Confirm-Nexus ('Renew DHCP on '+$adapter.InterfaceAlias+'? Connection may briefly change / Renovar DHCP? Puede cambiar la conexion.'))){return}
    $before=Get-NetIPAddress -InterfaceIndex $adapter.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
    Write-Progress -Activity 'DHCP renewal / Renovacion DHCP' -Status 'Running / Ejecutando' -PercentComplete 35
    try{
        & ipconfig.exe /renew $adapter.InterfaceAlias
        $code=$LASTEXITCODE
        $after=Get-NetIPAddress -InterfaceIndex $adapter.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
        [pscustomobject]@{Before=($before.IPAddress -join ',');After=($after.IPAddress -join ',');ExitCode=$code}|Format-List
        if($code -ne 0){Paint 'Renewal failed / Renovacion fallida' Yellow}
    }finally{Write-Progress -Activity 'DHCP renewal / Renovacion DHCP' -Completed}
}
function Invoke-NexusNetworkRepair {
    $before=Get-NexusNetwork 4
    Paint $before.Finding Yellow
    if(!$before.SystemDNS.Success -and ($before.PublicDNS.Success -or $before.Tcp443)){Invoke-NexusFlush}
    elseif(!$before.Gateway -or $before.LinkLocalCount -gt 0){Invoke-NexusDhcpRenew}
    else{Paint 'No evidence for a targeted repair / Sin indicios de reparacion dirigida. Check physical link and provider / Revisa enlace y operador.'}
    $after=Get-NexusNetwork 4
    @($before,$after)|Select-Object Timestamp,Gateway,Tcp443,@{n='DNS';e={$_.SystemDNS.Success}},Finding|Format-Table -Wrap
}

function Invoke-NexusClean {
    $root=[IO.Path]::GetFullPath($env:TEMP).TrimEnd('\')
    $cutoff=(Get-Date).AddDays(-14)
    $files=@(Get-ChildItem -LiteralPath $root -File -ErrorAction SilentlyContinue | Where-Object {$_.LastWriteTime -lt $cutoff -and $_.Extension -in @('.tmp','.temp') -and -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint)} | Select-Object -First 200)
    if(!$files.Count){Paint 'No eligible old temporary files / Sin temporales antiguos elegibles';return}
    $size=($files|Measure-Object Length -Sum).Sum
    $files|Select-Object -First 20 Name,Length,LastWriteTime|Format-Table|Out-Host
    Paint ('Candidates / Candidatos: '+$files.Count+' | MB: '+[math]::Round($size/1MB,2))
    if(!(Confirm-Nexus 'Move these old temporary files to a local recovery folder? No permanent deletion / Mover temporales antiguos a recuperacion? Sin borrado permanente.')){return}
    $recovery=Get-NexusRecoveryRoot
    if(Test-Path -LiteralPath $recovery){if((Get-Item -LiteralPath $recovery).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Recovery folder is a junction or link'}}
    $folder=Join-Path $recovery ([guid]::NewGuid().ToString())
    [void](New-Item -ItemType Directory -Path $folder -Force)
    $manifest=Join-Path $folder 'manifest.json'
    $batch=New-Object 'System.Collections.Generic.List[object]'
    $moved=0
    foreach($f in $files){
        try{
            $live=Get-Item -LiteralPath $f.FullName -ErrorAction Stop
            if($live.LastWriteTime -ge $cutoff -or $live.Length -ne $f.Length -or ($live.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
            $dest=Join-Path $folder $f.Name
            $batch.Add([pscustomobject]@{From=$f.FullName;To=$dest;Bytes=$f.Length})
            ConvertTo-Json -InputObject @($batch.ToArray()) -Depth 3|Set-Content -LiteralPath $manifest -Encoding UTF8
            Move-Item -LiteralPath $f.FullName -Destination $dest -ErrorAction Stop
            $moved++
        }catch{Paint ('Skipped / Omitido: '+$f.Name) Gray}
    }
    Paint ('Moved / Movidos: '+$moved+' | Recovery / Recuperacion: '+$folder)
    Paint 'Use cleanundo across sessions, or cleanpurge for permanent deletion / Usa cleanundo entre sesiones o cleanpurge para borrado definitivo.' Gray
}

function Undo-NexusClean {
    $entries=@(Get-NexusRecoveryEntries)
    if(!$entries.Count){Paint 'No recoverable files / Sin archivos recuperables';return}
    if(!(Confirm-Nexus ('Restore '+$entries.Count+' temporary files without overwriting existing files? / Restaurar temporales sin sobrescribir?'))){return}
    $restored=0
    foreach($e in $entries){
        if(!(Test-Path -LiteralPath $e.From)){
            try{Move-Item -LiteralPath $e.To -Destination $e.From -ErrorAction Stop;$restored++}catch{}
        }
    }
    Paint ('Restored / Restaurados: '+$restored+' | Remaining / Pendientes: '+@(Get-NexusRecoveryEntries).Count)
}
function Show-NexusPending {
    if(!(Confirm-Nexus 'Query Windows Update for applicable updates? No installation / Consultar Windows Update? Sin instalar.')){return}
    try{
        $session=New-Object -ComObject Microsoft.Update.Session
        $searcher=$session.CreateUpdateSearcher()
        $result=$searcher.Search('IsInstalled=0 and IsHidden=0')
        $result.Updates|Select-Object -First 30 Title,IsDownloaded|Format-Table -Wrap
        Paint ('Applicable updates / Actualizaciones aplicables: '+$result.Updates.Count)
    }catch{Paint ('Windows Update unavailable / No disponible: '+$_.Exception.Message) Yellow}
}
function Show-NexusConnectionReview {
    $rows=foreach($c in (Get-NetTCPConnection -State Established -ErrorAction SilentlyContinue|Select-Object -First 80)){
        $p=Get-Process -Id $c.OwningProcess -ErrorAction SilentlyContinue
        [pscustomobject]@{Process=$p.ProcessName;PID=$c.OwningProcess;Remote=$c.RemoteAddress;Port=$c.RemotePort}
    }
    $rows|Format-Table -AutoSize
    Paint 'Review only: remote addresses and unusual ports do not prove malware / Solo revision: direcciones y puertos no demuestran malware.' Gray
}
function Open-NexusRouter {
    Show-NexusRouter
    $g=Get-NexusGateway
    if(!$g){return}
    $ip=$null
    if(![Net.IPAddress]::TryParse($g,[ref]$ip)){return}
    $b=$ip.GetAddressBytes()
    if($b.Length -ne 4 -or !(($b[0] -eq 10) -or ($b[0] -eq 192 -and $b[1] -eq 168) -or ($b[0] -eq 172 -and $b[1] -ge 16 -and $b[1] -le 31))){Paint 'Not a private IPv4 gateway / No es puerta IPv4 privada';return}
    if(Confirm-Nexus 'Open normal HTTPS router admin page for your authorized router? / Abrir pagina HTTPS de tu router autorizado?'){Start-Process ('https://'+$g)}
}
function Open-NexusAssist {
    if(!(Confirm-Nexus 'Open Windows Quick Assist for interactive, consent-based support? / Abrir Asistencia rapida con consentimiento interactivo?')){return}
    try{Start-Process 'ms-quick-assist:' -ErrorAction Stop}catch{Paint 'Quick Assist not installed or protocol unavailable / Asistencia rapida no instalada o protocolo no disponible' Yellow}
}
function Invoke-NexusAutoPlus {
    $stages=@('NETWORK / RED','RESOURCE HEALTH / RECURSOS','SYSTEM ERRORS / ERRORES','SECURITY / SEGURIDAD')
    for($i=0;$i -lt $stages.Count;$i++){
        Write-Progress -Activity 'NEXUS AUTO' -Status $stages[$i] -PercentComplete ($i*25)
        Paint ('['+($i+1)+'/4] '+$stages[$i])
        try{switch($i){0{Show-NexusNetwork 4};1{Show-NexusHealth};2{Show-NexusCrashes};3{Show-NexusSecurity}}}catch{Paint $_.Exception.Message Yellow}
    }
    Write-Progress -Activity 'NEXUS AUTO' -Completed
    if(Confirm-Nexus 'Evaluate targeted local network repairs? / Evaluar reparaciones locales dirigidas?'){Invoke-NexusNetworkRepair}
    Paint 'Other optional repairs: repair, gaming, clean / Otras reparaciones opcionales: repair, gaming, clean' Gray
}
function Invoke-NexusRepairPlus {
    Invoke-NexusIntegrity
    if(Confirm-Nexus 'Offer Windows protected-file repair? / Ofrecer reparacion de archivos protegidos?'){Invoke-NexusWindowsRepair 'sfc'}
}
function Invoke-NexusGaming {
    Show-NexusBottleneck
    $script:baseline=Get-NexusSample
    if(Confirm-Nexus 'Review and select an existing local power plan? / Revisar y seleccionar plan de energia local?'){Invoke-NexusPower}
    Compare-NexusBaseline|Out-Host
}
function Show-NexusUpdateInfo {
    try{
        $uri='https://raw.githubusercontent.com/ivanalonsomendez15-cpu/NEXUS-OS/main/NEXUS_MATRIX.cmd'
        $res=Invoke-WebRequest -UseBasicParsing -Uri $uri -TimeoutSec 15
        $m=[regex]::Match([string]$res.Content,"(?m)^\x24script:version='([0-9.]+)'")
        if(!$m.Success){Paint 'Remote version not found / Version remota no encontrada' Yellow;return}
        Paint ('Current / Actual: '+$script:version+' | Published / Publicada: '+$m.Groups[1].Value)
        Paint 'Use the original CMD download and review procedure to update / Usa los comandos originales de descarga y revision para actualizar.' Gray
    }catch{Paint ('Update check unavailable / Comprobacion no disponible: '+$_.Exception.Message) Yellow}
}


function Show-NexusPanel {
    Add-Type -AssemblyName System.Windows.Forms,System.Drawing
    $form=New-Object Windows.Forms.Form
    $form.Text='NEXUS MATRIX OS '+$script:version+' | LIVE DASHBOARD'
    $form.ClientSize=New-Object Drawing.Size(1040,680)
    $form.MinimumSize=New-Object Drawing.Size(760,560)
    $form.StartPosition='CenterScreen'
    $form.BackColor=[Drawing.Color]::FromArgb(0,4,0)
    $form.ForeColor=[Drawing.Color]::Lime
    $form.Font=New-Object Drawing.Font('Consolas',11)
    $canvas=New-Object Windows.Forms.Panel
    $canvas.Dock='Fill'
    $form.Controls.Add($canvas)
    $panelVersion=$script:version
    $panelCount=$script:catalog.Count
    $ctx=[pscustomobject]@{Data=$null;Job=$null;Next=[datetime]::MinValue;Tick=0;Rows=@();History=(New-Object 'System.Collections.Generic.List[double]')}
    $rand=New-Object Random
    $green=[Drawing.Color]::FromArgb(15,240,92)
    $dark=[Drawing.Color]::FromArgb(2,50,17)
    $white=[Drawing.Color]::FromArgb(190,255,207)
    $big=New-Object Drawing.Font('Consolas',44,[Drawing.FontStyle]::Bold)
    $medium=New-Object Drawing.Font('Consolas',14,[Drawing.FontStyle]::Bold)
    $small=New-Object Drawing.Font('Consolas',10)
    $pen=New-Object Drawing.Pen($dark,1)
    $fg=New-Object Drawing.SolidBrush($green)
    $dim=New-Object Drawing.SolidBrush($dark)
    $text=New-Object Drawing.SolidBrush($white)
    $bg=New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(235,0,9,3))
    $timer=New-Object Windows.Forms.Timer
    $timer.Interval=100
    $paint={
        param($sender,$event)
        $g=$event.Graphics;$w=$canvas.ClientSize.Width;$h=$canvas.ClientSize.Height
        $g.Clear([Drawing.Color]::FromArgb(0,4,0))
        $g.TextRenderingHint=[Drawing.Text.TextRenderingHint]::ClearTypeGridFit
        for($x=0;$x -lt $w;$x+=18){
            $offset=($ctx.Tick*12+$x*13)%([Math]::Max(1,$h))
            for($j=0;$j -lt 12;$j++){
                $y=($offset-$j*16+$h*2)%$h
                $g.DrawString([string]($rand.Next(2)),$small,$dim,[single]$x,[single]$y)
            }
        }
        $title='N E X U S'
        $g.DrawString('CORE / NUCLEO     LIVE TELEMETRY / TELEMETRIA REAL',$small,$fg,18,14)
        $g.DrawString((Get-Date -Format 'HH:mm:ss'),$small,$text,($w-104),14)
        $ts=$g.MeasureString($title,$big)
        $g.DrawString($title,$big,$fg,[single](($w-$ts.Width)/2),48)
        $sub='MATRIX OS // '+$panelVersion+' // '+$panelCount+' COMMANDS'
        $sz=$g.MeasureString($sub,$medium)
        $g.DrawString($sub,$medium,$text,[single](($w-$sz.Width)/2),124)
        $cw=[int](($w-54)/2);$ch=93
        $d=$ctx.Data
        $values=@($d.CPU,$d.RAM,$d.GPU,$d.RTT)
        $labels=@('CPU LOAD / CARGA CPU','RAM USED / RAM USADA','GPU BUSIEST ENGINE / MOTOR GPU','GATEWAY RTT / LATENCIA LOCAL')
        for($i=0;$i -lt 4;$i++){
            $cx=18+($i%2)*($cw+18);$cy=164+[math]::Floor($i/2)*($ch+12)
            $g.FillRectangle($bg,[int]$cx,[int]$cy,$cw,$ch)
            $g.DrawRectangle($pen,[int]$cx,[int]$cy,$cw,$ch)
            $g.DrawString($labels[$i],$small,$fg,[single]($cx+10),[single]($cy+9))
            $v=$values[$i];$line='N/A / MIDIENDO'
            if($null -ne $v){
                $unit=if($i -eq 3){' ms'}else{'%'}
                $line=([math]::Round([double]$v,1)).ToString()+$unit
            }
            $g.DrawString($line,$medium,$text,[single]($cx+10),[single]($cy+31))
            $g.FillRectangle($dim,[int]($cx+10),[int]($cy+65),($cw-20),8)
            if($null -ne $v -and $i -lt 3){$bar=[int](($cw-20)*[math]::Min(100,[math]::Max(0,[double]$v))/100);if($bar -gt 0){$g.FillRectangle($fg,[int]($cx+10),[int]($cy+65),$bar,8)}}
        }
        $cy=382;$chartH=[Math]::Max(50,$h-460)
        $g.FillRectangle($bg,18,$cy,($w-36),$chartH)
        $g.DrawRectangle($pen,18,$cy,($w-36),$chartH)
        $g.DrawString('CPU HISTORY / HISTORIAL CPU',$small,$fg,30,($cy+8))
        if($ctx.History.Count -gt 1){
            for($i=1;$i -lt $ctx.History.Count;$i++){
                $x1=30+($w-60)*($i-1)/29;$x2=30+($w-60)*$i/29
                $y1=$cy+$chartH-10-($chartH-35)*$ctx.History[$i-1]/100
                $y2=$cy+$chartH-10-($chartH-35)*$ctx.History[$i]/100
                $g.DrawLine($pen,[single]$x1,[single]$y1,[single]$x2,[single]$y2)
            }
        }
        $net=if(!$d){'SAMPLING / MIDIENDO'}elseif($d.Gateway){'GATEWAY DETECTED / PUERTA DETECTADA'}else{'NO GATEWAY / SIN PUERTA'}
        $g.DrawString($net+'  |  ESC: RETURN / VOLVER',$small,$fg,18,($h-42))
        $g.DrawString('GPU = busiest reported engine; latency = local gateway. / GPU = motor mas ocupado; latencia local.',$small,$text,18,($h-22))
    }.GetNewClosure()
    $canvas.Add_Paint($paint)
    $timer.Add_Tick({
        $ctx.Tick++
        try{
            if($ctx.Job -and $ctx.Job.State -in @('Completed','Failed','Stopped')){
                $result=@(Receive-Job $ctx.Job -ErrorAction SilentlyContinue)
                if($result.Count){
                    $ctx.Data=$result[-1]
                    if($null -ne $ctx.Data.CPU){if($ctx.History.Count -ge 30){$ctx.History.RemoveAt(0)};$ctx.History.Add([double]$ctx.Data.CPU)}
                }
                Remove-Job $ctx.Job -Force -ErrorAction SilentlyContinue
                $ctx.Job=$null
                $ctx.Next=(Get-Date).AddSeconds(3)
            }
            if(!$ctx.Job -and (Get-Date) -ge $ctx.Next){
                $ctx.Job=Start-Job -ScriptBlock {
                    $ErrorActionPreference='SilentlyContinue'
                    $cpu=(Get-CimInstance Win32_Processor|Measure-Object LoadPercentage -Average).Average
                    $o=Get-CimInstance Win32_OperatingSystem;$ram=$null
                    if($o.TotalVisibleMemorySize){$ram=[math]::Round(100*(1-$o.FreePhysicalMemory/$o.TotalVisibleMemorySize),1)}
                    $eng=@(Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine|Where-Object {$null -ne $_.UtilizationPercentage})
                    $gpu=$null;if($eng.Count){$gpu=($eng|Measure-Object UtilizationPercentage -Maximum).Maximum}
                    $route=Get-NetRoute -AddressFamily IPv4 -DestinationPrefix '0.0.0.0/0'|Where-Object {$_.NextHop -ne '0.0.0.0'}|Sort-Object RouteMetric|Select-Object -First 1
                    $rtt=$null
                    if($route){$ping=New-Object Net.NetworkInformation.Ping;try{$reply=$ping.Send($route.NextHop,600);if($reply.Status -eq 'Success'){$rtt=$reply.RoundtripTime}}catch{}finally{$ping.Dispose()}}
                    [pscustomobject]@{CPU=$cpu;RAM=$ram;GPU=$gpu;RTT=$rtt;Gateway=[bool]$route}
                }
            }
        }catch{$ctx.Next=(Get-Date).AddSeconds(10)}
        $canvas.Invalidate()
    }.GetNewClosure())
    $form.KeyPreview=$true
    $form.Add_KeyDown({param($sender,$e)if($e.KeyCode -in @([Windows.Forms.Keys]::Escape,[Windows.Forms.Keys]::F12)){$sender.Close()}})
    try{$timer.Start();[void]$form.ShowDialog()}finally{
        $timer.Stop()
        if($ctx.Job){Stop-Job $ctx.Job -ErrorAction SilentlyContinue;Remove-Job $ctx.Job -Force -ErrorAction SilentlyContinue}
        foreach($obj in @($timer,$pen,$fg,$dim,$text,$bg,$big,$medium,$small,$form)){$obj.Dispose()}
    }
}


$script:settingsPath=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'NexusMatrix'
$script:language='both'
function Get-NexusStateFile($name){Join-Path $script:settingsPath $name}
function Save-NexusState($name,$value){
    [void](New-Item -ItemType Directory -Path $script:settingsPath -Force)
    $value|ConvertTo-Json -Depth 7|Set-Content -LiteralPath (Get-NexusStateFile $name) -Encoding UTF8
}
function Read-NexusState($name){
    $file=Get-NexusStateFile $name
    if(Test-Path -LiteralPath $file -PathType Leaf){Get-Content -LiteralPath $file -Raw|ConvertFrom-Json}
}
function Get-NexusWifiAdapters {
    Get-NetAdapter -Physical -ErrorAction Stop|Where-Object {$_.NdisPhysicalMedium -in @('Native 802.11','Wireless LAN',1,9) -or $_.InterfaceDescription -match '(?i)wireless|wi-fi|802\.11|wlan'}
}
function Show-NexusWifiAudit {
    $items=@(Get-NexusWifiAdapters)
    if(!$items.Count){Paint 'No wireless adapter identified / Sin adaptador inalambrico identificado' Yellow;return}
    foreach($a in $items){
        Paint ($a.Name+' | '+$a.InterfaceDescription)
        try{Get-NetAdapterPowerManagement -Name $a.Name -ErrorAction Stop|Select-Object Name,AllowComputerToTurnOffDevice,SelectiveSuspend,DeviceSleepOnDisconnect|Format-List|Out-Host}catch{Paint 'Power controls unavailable / Controles de energia no disponibles' Gray}
        try{Get-NetAdapterAdvancedProperty -Name $a.Name -ErrorAction Stop|Where-Object {$_.DisplayName -match '(?i)roaming|band|channel|power|banda|canal|energia|itinerancia'}|Select-Object DisplayName,DisplayValue|Format-Table -Wrap|Out-Host}catch{Paint 'Driver advanced properties unavailable / Propiedades avanzadas no disponibles' Gray}
    }
    Paint 'Driver properties vary. No settings changed / Las propiedades varian. No se han cambiado ajustes.' Gray
}
function Invoke-NexusWifiTune {
    Show-NexusWifiAudit
    if(!(Test-NexusAdmin)){Paint 'Changing local power management needs authorized admin / Cambiar energia local requiere administrador autorizado' Yellow;return}
    $items=@(Get-NexusWifiAdapters)
    if(!$items.Count){return}
    for($i=0;$i -lt $items.Count;$i++){Write-Host ('{0}. {1}' -f ($i+1),$items[$i].Name)}
    $v=Read-Host 'Choose local Wi-Fi adapter / Elige adaptador Wi-Fi local'
    if($v -notmatch '^\d{1,3}$' -or [int]$v -lt 1 -or [int]$v -gt $items.Count){return}
    $a=$items[[int]$v-1]
    $p=Get-NetAdapterPowerManagement -Name $a.Name
    if([string]$p.SelectiveSuspend -ne 'Enabled'){Paint 'Selective suspend already disabled or unsupported / Opcion ya desactivada o no compatible';return}
    if(!(Confirm-Nexus 'Disable only adapter selective suspend? May reconnect and increase battery use / Desactivar solo suspension selectiva del adaptador? Puede reconectar y consumir mas.')){return}
    if(Read-NexusState 'wifi-power.json'){Paint 'Existing rollback record: use wundo first / Existe registro: usa wundo primero' Yellow;return}
    Save-NexusState 'wifi-power.json' ([pscustomobject]@{Name=$a.Name;InterfaceGuid=[string]$a.InterfaceGuid;Previous='Enabled';Changed='Disabled';Property='SelectiveSuspend'})
    try{
        Set-NetAdapterPowerManagement -Name $a.Name -SelectiveSuspend Disabled -ErrorAction Stop
        $after=Get-NetAdapterPowerManagement -Name $a.Name
        Paint ('Current value / Valor actual: '+$after.SelectiveSuspend)
        Paint 'Use wundo to restore; no promise of speed gain / Usa wundo para restaurar; no se garantiza mas velocidad.' Gray
    }catch{Paint ('Change not verified; rollback record kept / Cambio no verificado; registro conservado: '+$_.Exception.Message) Yellow}
}
function Undo-NexusWifiTune {
    $record=Read-NexusState 'wifi-power.json'
    if(!$record){Paint 'No saved Wi-Fi adjustment / Sin ajuste Wi-Fi guardado';return}
    if(!(Test-NexusAdmin)){Paint 'Authorized administrator required / Requiere administrador autorizado' Yellow;return}
    $a=Get-NexusWifiAdapters|Where-Object {[string]$_.InterfaceGuid -eq $record.InterfaceGuid -and $_.Name -eq $record.Name}|Select-Object -First 1
    if(!$a -or $record.Property -ne 'SelectiveSuspend' -or $record.Previous -ne 'Enabled' -or $record.Changed -ne 'Disabled'){Paint 'Adapter or record mismatch / Adaptador o registro no coincide' Yellow;return}
    $p=Get-NetAdapterPowerManagement -Name $a.Name
    if([string]$p.SelectiveSuspend -eq 'Enabled'){Paint 'Original value already active / Valor original ya activo';return}
    if([string]$p.SelectiveSuspend -ne 'Disabled'){Paint 'Unexpected external setting / Ajuste externo inesperado' Yellow;return}
    if(!(Confirm-Nexus 'Restore original Wi-Fi power setting? / Restaurar ajuste de energia Wi-Fi original?')){return}
    Set-NetAdapterPowerManagement -Name $a.Name -SelectiveSuspend Enabled
    $after=Get-NetAdapterPowerManagement -Name $a.Name
    if([string]$after.SelectiveSuspend -eq 'Enabled'){Remove-Item -LiteralPath (Get-NexusStateFile 'wifi-power.json');Paint 'Restored and verified / Restaurado y verificado'}else{Paint 'Restore not verified / Restauracion no verificada' Yellow}
}
function Save-NexusComparison {
    if(!$script:baseline){Paint 'Run baseline first / Ejecuta baseline primero' Yellow;return}
    if(!(Confirm-Nexus 'Save comparison locally? Includes local network data / Guardar comparacion local? Incluye datos de red local.')){return}
    $data=[ordered]@{Version=$script:version;Before=$script:baseline;After=(Get-NexusSample);Network=(Get-NexusNetwork 3)}
    $name='comparison-'+[guid]::NewGuid().ToString()+'.json'
    Save-NexusState $name $data
    Paint ('Saved / Guardado: '+(Get-NexusStateFile $name))
}
function Show-NexusRouterTask($task){
    switch($task){
        'channel'{Show-NexusChannels;Paint 'Vendor interface: wireless settings, channel, width / Interfaz del fabricante: Wi-Fi, canal, ancho.'}
        'dns'{Show-NexusDns;Paint 'Vendor interface: WAN/LAN DNS; save previous settings / Interfaz del fabricante: DNS WAN/LAN; guarda ajustes anteriores.'}
        'qos'{Show-NexusStability 5;Paint 'Vendor interface: QoS/SQM; measure loaded latency before and after / Interfaz: QoS/SQM; mide latencia con carga antes y despues.'}
        'devices'{Paint 'The authenticated router client list is more complete than the local cache / La lista autenticada del router es mas completa que la cache local.'}
        'restart'{Paint 'Use normal reboot, not factory reset; notify connected users / Usa reinicio normal, no restauracion de fabrica; avisa a los usuarios.'}
        'backup'{Paint 'Use vendor export; keep the backup private because it may contain credentials / Usa exportacion del fabricante; guarda copia privada, puede contener credenciales.'}
        'firmware'{Paint 'Verify exact model and hardware revision in the official vendor updater / Verifica modelo y revision exactos en actualizador oficial.'}
    }
    Open-NexusRouter
}
function Show-NexusSupport {
    Paint 'Interactive remote support / Asistencia remota interactiva'
    Paint 'Windows Quick Assist requires visible approval on the other computer. Nexus does not install a listener / Asistencia rapida requiere aprobacion visible en el otro equipo. Nexus no instala servicios de acceso.'
    Open-NexusAssist
}
function Show-NexusBackupStatus {
    foreach($n in @('wifi-power.json','power-plan.json','router-channel.json')){
        $x=Read-NexusState $n
        if($x){Paint ($n+' : SAVED / GUARDADO');$x|Format-List|Out-Host}else{Paint ($n+' : NONE / SIN COPIA') Gray}
    }
    Paint ('Local records folder / Carpeta de registros: '+$script:settingsPath)
}
function Save-NexusPowerRecord($before,$after){
    $old=Read-NexusState 'power-plan.json'
    if($old -and $old.Changed -eq $before){$before=$old.Previous}
    Save-NexusState 'power-plan.json' ([pscustomobject]@{Previous=$before;Changed=$after})
}
function Undo-NexusSavedPower {
    $record=Read-NexusState 'power-plan.json'
    if(!$record){Undo-NexusPower;return}
    $guidPattern='^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$'
    if($record.Previous -notmatch $guidPattern -or $record.Changed -notmatch $guidPattern){Paint 'Invalid saved plan / Plan guardado no valido' Yellow;return}
    if((Get-NexusActivePower) -ne $record.Changed){Paint 'Current plan changed externally / Plan actual cambiado externamente' Yellow;return}
    if(!(Confirm-Nexus 'Restore saved power plan? / Restaurar plan de energia guardado?')){return}
    powercfg.exe /setactive $record.Previous
    if($LASTEXITCODE -eq 0 -and (Get-NexusActivePower) -eq $record.Previous){
        Remove-Item -LiteralPath (Get-NexusStateFile 'power-plan.json');$script:previousPower=$null;$script:powerChanged=$null
        Paint 'Restored and verified / Restaurado y verificado'
    }else{Paint 'Not verified / No verificado' Yellow}
}
function Show-NexusFrameGuide {
    Show-NexusBottleneck
    Show-NexusGpu
    Paint 'Frame rate requires game presentation telemetry. Use the game FPS counter or Windows Game Bar; no estimate is presented as actual FPS / Los FPS requieren telemetria del juego. Usa contador del juego o Game Bar; no se inventan FPS.' Gray
}
function Show-NexusCapabilities {
    Paint 'NEXUS MODULE STATUS / ESTADO DE MODULOS'
    @(
        [pscustomobject]@{Module='Local diagnostics';State='Implemented / Programado'}
        [pscustomobject]@{Module='Wi-Fi repair';State='DNS, DHCP, adapter power with rollback'}
        [pscustomobject]@{Module='Router';State='OpenWrt authenticated board/radio/reboot/channel rollback; other settings vendor UI'}
        [pscustomobject]@{Module='Remote';State='Kerberos read-only health + interactive Quick Assist'}
        [pscustomobject]@{Module='Update';State='Verified download staged separately; manual review and launch'}
        [pscustomobject]@{Module='FPS';State='Measured CSV frame statistics; no live capture'}
        [pscustomobject]@{Module='Runtime verification';State='Requires Windows test / Requiere prueba Windows'}
    )|Format-Table -Wrap
}


function Get-NexusRelease {
    $uri='https://api.github.com/repos/ivanalonsomendez15-cpu/NEXUS-OS/contents/NEXUS_MATRIX.cmd?ref=main'
    $meta=Invoke-RestMethod -Uri $uri -Headers @{'User-Agent'='NexusMatrix';Accept='application/vnd.github+json'} -TimeoutSec 20
    if($meta.encoding -ne 'base64' -or $meta.type -ne 'file' -or $meta.size -gt 1000000){throw 'Unsupported release response'}
    $bytes=[Convert]::FromBase64String($meta.content)
    if($bytes.Length -ne $meta.size){throw 'Release length mismatch'}
    $head=[Text.Encoding]::ASCII.GetBytes('blob '+$bytes.Length+[char]0)
    $sha=[Security.Cryptography.SHA1]::Create()
    try{$gitHash=([BitConverter]::ToString($sha.ComputeHash([byte[]]($head+$bytes)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
    if($gitHash -ne $meta.sha){throw 'Git blob hash mismatch'}
    $code=[Text.Encoding]::UTF8.GetString($bytes)
    $mark=[regex]::Match($code,'(?m)^# NEXUS_PAYLOAD\r?$')
    $ver=[regex]::Match($code,"(?m)^\x24script:version='([0-9.]+)'")
    if(!$mark.Success -or !$ver.Success){throw 'Release structure invalid'}
    $tokens=$null;$errors=$null
    [void][Management.Automation.Language.Parser]::ParseInput($code.Substring($mark.Index),[ref]$tokens,[ref]$errors)
    if($errors.Count){throw ('Release parser errors: '+$errors.Count)}
    [pscustomobject]@{Version=$ver.Groups[1].Value;Bytes=$bytes;Blob=$gitHash}
}
function Invoke-NexusStageUpdate {
    $release=Get-NexusRelease
    Paint ('Current / Actual: '+$script:version+' | Published / Publicada: '+$release.Version)
    if([version]$release.Version -le [version]$script:version){Paint 'Already current / Ya actualizado';return}
    if(!(Confirm-Nexus 'Save the validated release as a separate file for review? It will not run automatically / Guardar version validada aparte para revision? No se ejecutara automaticamente.')){return}
    [void](New-Item -ItemType Directory -Path $script:settingsPath -Force)
    $dest=Join-Path $script:settingsPath ('NEXUS-'+$release.Version+'.cmd')
    if(Test-Path -LiteralPath $dest){Paint ('File already exists / Archivo existente: '+$dest) Yellow;return}
    [IO.File]::WriteAllBytes($dest,[byte[]]$release.Bytes)
    Paint ('Saved / Guardado: '+$dest)
    Get-FileHash -LiteralPath $dest -Algorithm SHA256|Format-List
    Paint 'Git blob verified against HTTPS API, not an independent code signature. Review before running / Blob Git comprobado con API HTTPS, no firma independiente. Revisa antes de ejecutar.' Gray
}
function Show-NexusRemoteHealth {
    $target=(Read-Host 'Authorized domain PC DNS name / Nombre DNS del PC de dominio autorizado').Trim()
    if($target -notmatch '^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$' -or $target -match '^\d+\.\d+\.\d+\.\d+$' -or $target -match '\.\.'){Paint 'Use an exact DNS hostname / Usa nombre DNS exacto' Yellow;return}
    if(!(Confirm-Nexus ('Read resource data from authorized '+$target+' using existing Kerberos access? / Leer recursos del equipo autorizado mediante Kerberos existente?'))){return}
    $session=$null
    try{
        $session=New-CimSession -ComputerName $target -Authentication Kerberos -OperationTimeoutSec 12 -ErrorAction Stop
        Get-CimInstance -CimSession $session -ClassName Win32_OperatingSystem -ErrorAction Stop|Select-Object Caption,Version,LastBootUpTime,@{n='RAMUsedPct';e={if($_.TotalVisibleMemorySize){[math]::Round(100*(1-$_.FreePhysicalMemory/$_.TotalVisibleMemorySize),1)}}}|Format-List|Out-Host
        Get-CimInstance -CimSession $session -ClassName Win32_Processor|Select-Object Name,LoadPercentage,NumberOfCores|Format-Table|Out-Host
        Get-CimInstance -CimSession $session -ClassName Win32_LogicalDisk -Filter 'DriveType=3'|Select-Object DeviceID,@{n='FreePct';e={if($_.Size){[math]::Round(100*$_.FreeSpace/$_.Size,1)}}}|Format-Table|Out-Host
        Paint 'Read only; no service or firewall changes / Solo lectura; sin cambios de servicios o cortafuegos.' Gray
    }catch{Paint ('Existing Kerberos/WinRM access required / Requiere acceso Kerberos/WinRM existente: '+$_.Exception.Message) Yellow}
    finally{if($session){Remove-CimSession -CimSession $session -ErrorAction SilentlyContinue}}
}
function Get-NexusPrivateGateway {
    $g=Get-NexusGateway
    $ip=$null
    if(!$g -or ![Net.IPAddress]::TryParse($g,[ref]$ip)){return}
    $b=$ip.GetAddressBytes()
    if($b.Length -eq 4 -and ($b[0] -eq 10 -or ($b[0] -eq 192 -and $b[1] -eq 168) -or ($b[0] -eq 172 -and $b[1] -ge 16 -and $b[1] -le 31))){return $g}
}
function Show-NexusOpenWrt($task){
    $g=Get-NexusPrivateGateway
    if(!$g){Paint 'Private IPv4 gateway required / Requiere puerta IPv4 privada' Yellow;return}
    if(!(Get-Command ssh.exe -ErrorAction SilentlyContinue)){Paint 'Windows OpenSSH client is not available / Cliente OpenSSH de Windows no disponible' Yellow;return}
    Paint 'Only for your own OpenWrt router with SSH already configured. Confirm the normal host fingerprint / Solo router OpenWrt propio con SSH ya configurado. Comprueba huella del servidor.' Gray
    if(!(Confirm-Nexus ('Use existing authenticated SSH access to your OpenWrt gateway '+$g+'? / Usar acceso SSH autenticado existente a tu router?'))){return}
    $target='root@'+$g
    if($task -eq 'info'){
        & ssh.exe -o ConnectTimeout=8 -o StrictHostKeyChecking=yes $target 'test -f /etc/openwrt_release && ubus call system board && ubus call system info'
        if($LASTEXITCODE -ne 0){Paint 'SSH or OpenWrt check failed / Fallo SSH o comprobacion OpenWrt' Yellow}
    }elseif($task -eq 'radios'){
        # Query only channel/band settings; never export wireless keys or entire wireless config.
        & ssh.exe -o ConnectTimeout=8 -o StrictHostKeyChecking=yes $target 'test -f /etc/openwrt_release && uci show wireless | grep -E "\.(channel|band|htmode)="'
        if($LASTEXITCODE -ne 0){Paint 'Radio information unavailable / Informacion de radios no disponible' Yellow}
    }elseif($task -eq 'reboot'){
        Paint 'Use an Ethernet connection and notify everyone first. Reboot interrupts Internet / Usa Ethernet y avisa antes. Reiniciar interrumpe Internet.' Yellow
        if(!(Confirm-Nexus 'Reboot your own OpenWrt router now? / Reiniciar ahora tu propio router OpenWrt?')){return}
        & ssh.exe -o ConnectTimeout=8 -o StrictHostKeyChecking=yes $target 'test -f /etc/openwrt_release && reboot'
        Paint 'Reboot requested; a disconnect is expected. Verify router returns manually / Reinicio solicitado; desconexion esperada. Comprueba retorno manualmente.' Gray
    }
}
function Get-NexusFrameStats($times){
    $a=@($times|Where-Object {$_ -gt 0 -and $_ -le 10000}|Sort-Object)
    if($a.Count -lt 2){throw 'At least two valid frame times required / Se requieren dos tiempos validos'}
    $sum=($a|Measure-Object -Sum).Sum
    $tail=[math]::Max(1,[int][math]::Ceiling($a.Count*.01))
    $slow=($a|Select-Object -Last $tail|Measure-Object -Average).Average
    [pscustomobject]@{Frames=$a.Count;AverageFPS=[math]::Round(1000*$a.Count/$sum,2);SlowestOnePctFPS=[math]::Round(1000/$slow,2);P95FrameMs=[math]::Round($a[[math]::Max(0,[int][math]::Ceiling(.95*$a.Count)-1)],2);MeanFrameMs=[math]::Round($sum/$a.Count,2)}
}
function Show-NexusFrameCsv {
    Paint 'Import existing frame time data, e.g. CSV with MsBetweenPresents or FrameTimeMs. No capture or invented FPS / Importa tiempos existentes; sin captura ni FPS inventados.'
    $file=Read-Host 'Local CSV path / Ruta CSV local'
    if(!(Test-Path -LiteralPath $file -PathType Leaf)){return}
    $item=Get-Item -LiteralPath $file
    if($item.Extension -ne '.csv' -or $item.Length -gt 30000000){Paint 'Use a CSV up to 30 MB / Usa CSV hasta 30 MB' Yellow;return}
    $data=@(Import-Csv -LiteralPath $file|Select-Object -First 500000)
    if(!$data.Count){Paint 'CSV empty / CSV vacio' Yellow;return}
    $col=@('MsBetweenPresents','FrameTimeMs','frametime_ms')|Where-Object {$data[0].PSObject.Properties.Name -contains $_}|Select-Object -First 1
    if(!$col){Paint 'No recognized millisecond column / Sin columna en milisegundos reconocida' Yellow;return}
    $vals=foreach($row in $data){
        $n=0.0
        if([double]::TryParse([string]$row.$col,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$n)){$n}
    }
    Get-NexusFrameStats $vals|Format-List
    Paint 'Use a single game process and capture stream; mixed streams invalidate interpretation / Usa un solo juego y flujo; mezclar flujos invalida interpretacion.' Gray
}

function Test-NexusPublicationFlow {
    # Exercise the actual command, with local fakes only. No account, disk or network writes.
    $probe=[pscustomobject]@{Sent=$null;Checked=$false;LoggedOut=$false;Receipt=$false}
    function Get-NexusBookItem($id){[pscustomobject]@{Id=$id;Title='CI test';Body='Synthetic text';Kind='short';Genre='Ciencia'}}
    function Confirm-Nexus($message){return $true}
    function Read-Host($prompt){return '1'}
    function Get-NexusCloudSession($signup=$false){[pscustomobject]@{access_token='mock-token';user=[pscustomobject]@{id='11111111-1111-4111-8111-111111111111';email='testwriter@nexus.invalid'}}}
    function Invoke-NexusCloud($route,$method='Get',$body=$null,$token=''){
        if($token -ne 'mock-token'){throw 'Missing test token'}
        if($method -eq 'Post' -and $route -eq '/rest/v1/nexus_posts'){$probe.Sent=$body;return}
        if($method -eq 'Get' -and $route.StartsWith('/rest/v1/nexus_posts?id=eq.')){
            if(!$probe.Sent -or !$route.Contains($probe.Sent.id)){throw 'Missing receipt lookup'}
            $probe.Checked=$true
            return [pscustomobject]@{id=$probe.Sent.id;status='pending';title=$probe.Sent.title}
        }
        if($route -eq '/auth/v1/logout'){$probe.LoggedOut=$true;return}
        throw 'Unexpected request in simulated publication'
    }
    function Paint($message,$color){if($message -like 'RECIBIDO EN INTERNET*'){$probe.Receipt=$true}}
    $originalProcessId=$PID
    Send-NexusCloudPublication 'B11111111111141118111111111111111'
    return ($PID -eq $originalProcessId -and $null -ne $probe.Sent -and $probe.Sent.alias -eq 'testwriter' -and $probe.Sent.kind -eq 'short' -and $probe.Checked -and $probe.LoggedOut -and $probe.Receipt)
}

function Invoke-NexusSelfTest {
    $expected=666
    $checks=[ordered]@{
        Catalog=($script:catalog.Count -eq $expected)
        Unique=($script:lookup.Count -eq $expected)
        Bilingual=(@($script:catalog|Where-Object {!$_.EN -or !$_.ES}).Count -eq 0)
        FrameMath=((Get-NexusFrameStats @(10,10,10,10)).AverageFPS -eq 100)
        Gauge=((Format-NexusGauge 'CPU' 50 10) -match '#####\.\.\.\.\.')
        Core=(($script:lookup.ContainsKey('auto')) -and ($script:lookup.ContainsKey('panel')) -and ($script:lookup.ContainsKey('universe')))
        Reader=(@(Get-NexusReaderPages ('a'*2401) 1200).Count -eq 3)
        Mission=($script:lookup.ContainsKey('mission') -and $script:lookup.ContainsKey('bookforge'))
        ExternalLinks=($script:lookup.ContainsKey('ivanguys') -and $script:lookup.ContainsKey('youtube') -and (Get-NexusExternalUrl 'ivanguys') -eq 'https://ivanalonsomendez15-cpu.github.io/ivanguys-web/studio/' -and (Get-NexusExternalUrl 'youtube') -eq 'https://www.youtube.com/@ivanguys_gamer')
        Presentation=($script:lookup.ContainsKey('capabilities') -and (Get-NexusCapabilitiesText).Contains([string]$expected) -and (Get-NexusCapabilitiesCatalog).Contains('capabilities') -and (Get-NexusPresentationShortcut 'Y' $true $false $false) -eq 'youtube' -and (Get-NexusPresentationShortcut 'P' $true $false $false) -eq 'capabilities' -and !(Get-NexusPresentationShortcut 'F11' $false $false $false) -and !(Get-NexusPresentationShortcut 'Y' $false $false $false))
        Overclock=($script:lookup.ContainsKey('overclock') -and (Get-NexusOverclockAssessment 'Intel Core i5-12400F' 'B760M DS3H DDR4').CPU.StartsWith('NO:') -and (Get-NexusOverclockAssessment 'Intel Core i5-12400F' 'B760M DS3H DDR4').Memory.StartsWith('XMP DDR4') -and (Get-NexusOverclockAssessment 'Intel Core i7-14700K' 'Z790').CPU.StartsWith('POSIBLE:') -and (Get-NexusOverclockAssessment 'AMD Ryzen' 'B650').CPU.StartsWith('NO VERIFICADO:'))
        PublicationFlow=(Test-NexusPublicationFlow)
        MediaCopy=(Test-NexusMediaCopy)
        MediaLimits=((Get-NexusAssetLimit '.mp4') -eq [long]5000000000 -and (Get-NexusAssetLimit '.pdf') -eq [long]100000000 -and (Get-NexusAssetLimit '.exe') -eq 0)
        HomeSignal=(Test-NexusHomeRequest ([System.OperationCanceledException]::new('NEXUS_RETURN_HOME')))
        AiInput=((Get-NexusAiInputAction 'Hola') -eq 'message' -and (Get-NexusAiInputAction '') -eq 'empty' -and (Get-NexusAiInputAction '/setup') -eq 'setup' -and (Get-NexusAiInputAction '/exit') -eq 'exit')
        LikesRank=((@(Get-NexusRankedFeed @([pscustomobject]@{Id='A';Genre='Ciencia';Date='2026-01-01'},[pscustomobject]@{Id='B';Genre='Humor';Date='2026-02-01'}) ([pscustomobject]@{Personalize=$true;Genres=@();Likes=@('A')})))[0].Id -eq 'A')
        FeedOrder=((@(Get-NexusRankedFeed @([pscustomobject]@{Id='A';Genre='Ciencia';Date='2026-01-01'},[pscustomobject]@{Id='B';Genre='Humor';Date='2026-02-01'}) ([pscustomobject]@{Personalize=$true;Genres=@('Ciencia')})))[0].Id -eq 'A')
    }
    foreach($key in $checks.Keys){Write-Host ('['+$(if($checks[$key]){'PASS'}else{'FAIL'})+'] '+$key)}
    if($checks.Values -contains $false){throw 'Self-test failed'}
    Write-Host '[OK] Non-destructive self-tests passed / Pruebas no destructivas superadas'
}


function Get-NexusRecoveryRoot {
    Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'NexusRecovery'
}
function Get-NexusRecoveryEntries {
    $root=Get-NexusRecoveryRoot
    if(!(Test-Path -LiteralPath $root -PathType Container)){return}
    if((Get-Item -LiteralPath $root).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Recovery folder is a junction or link'}
    $temp=[IO.Path]::GetFullPath($env:TEMP).TrimEnd('\')
    foreach($folder in (Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue)){
        if($folder.Name -notmatch '^[0-9a-fA-F-]{36}$' -or ($folder.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
        $manifest=Join-Path $folder.FullName 'manifest.json'
        if(!(Test-Path -LiteralPath $manifest -PathType Leaf)){continue}
        try{
            if((Get-Item -LiteralPath $manifest).Attributes -band [IO.FileAttributes]::ReparsePoint){continue}
            $records=@(Get-Content -LiteralPath $manifest -Raw|ConvertFrom-Json)
            foreach($e in $records){
                if(!$e.From -or !$e.To){continue}
                $from=[IO.Path]::GetFullPath([string]$e.From)
                $to=[IO.Path]::GetFullPath([string]$e.To)
                if(![string]::Equals([IO.Path]::GetDirectoryName($from),$temp,[StringComparison]::OrdinalIgnoreCase)){continue}
                if(![string]::Equals([IO.Path]::GetDirectoryName($to),$folder.FullName,[StringComparison]::OrdinalIgnoreCase)){continue}
                if(![string]::Equals([IO.Path]::GetFileName($from),[IO.Path]::GetFileName($to),[StringComparison]::OrdinalIgnoreCase)){continue}
                if([IO.Path]::GetExtension($to) -notin @('.tmp','.temp')){continue}
                if(!(Test-Path -LiteralPath $to -PathType Leaf)){continue}
                $f=Get-Item -LiteralPath $to
                if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){continue}
                if($null -ne $e.Bytes -and [long]$e.Bytes -ne $f.Length){continue}
                [pscustomobject]@{From=$from;To=$to;Bytes=$f.Length;Batch=$folder.Name}
            }
        }catch{Paint ('Skipped invalid recovery manifest / Registro invalido omitido: '+$folder.Name) Yellow}
    }
}
function Show-NexusRecovery {
    $entries=@(Get-NexusRecoveryEntries)
    if(!$entries.Count){Paint 'No recoverable files / Sin archivos recuperables';return}
    $entries|Select-Object Batch,@{n='File';e={[IO.Path]::GetFileName($_.To)}},Bytes|Format-Table -Wrap|Out-Host
    Paint ('Files / Archivos: '+$entries.Count+' | MB: '+[math]::Round(($entries|Measure-Object Bytes -Sum).Sum/1MB,2))
}
function Invoke-NexusPurge {
    $entries=@(Get-NexusRecoveryEntries)
    if(!$entries.Count){Paint 'No eligible recovery files / Sin archivos recuperables elegibles';return}
    $entries|Select-Object -First 30 Batch,@{n='File';e={[IO.Path]::GetFileName($_.To)}},Bytes|Format-Table -Wrap|Out-Host
    Paint ('Selected Nexus recovery only / Solo recuperacion Nexus: '+$entries.Count+' | MB: '+[math]::Round(($entries|Measure-Object Bytes -Sum).Sum/1MB,2)) Yellow
    Paint 'Permanent deletion: cannot undo / Borrado permanente: no se puede deshacer.' Yellow
    if((Read-Host 'Type PURGE or BORRAR to confirm / Escribe PURGE o BORRAR') -notin @('PURGE','BORRAR')){return}
    $count=0;$bytes=0L
    foreach($e in $entries){
        try{
            $f=Get-Item -LiteralPath $e.To -ErrorAction Stop
            if($f.Length -ne $e.Bytes -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
            Remove-Item -LiteralPath $e.To -ErrorAction Stop
            $count++;$bytes+=$e.Bytes
        }catch{Paint ('Skipped / Omitido: '+[IO.Path]::GetFileName($e.To)) Gray}
    }
    Paint ('Deleted / Eliminados: '+$count+' | Bytes: '+$bytes)
    Paint 'Logical bytes removed; actual free space depends on filesystem / Bytes logicos eliminados; espacio real depende del sistema de archivos.' Gray
}


function Get-NexusOwnedOpenWrt {
    $g=Get-NexusPrivateGateway
    if(!$g -or !(Get-Command ssh.exe -ErrorAction SilentlyContinue)){Paint 'Private gateway and installed OpenSSH required / Requiere puerta privada y OpenSSH instalado' Yellow;return}
    if(!(Confirm-Nexus ('Connect to your own OpenWrt gateway '+$g+' with existing SSH access and known host key? / Conectar a tu router OpenWrt propio con SSH y huella conocida?'))){return}
    $target='root@'+$g
    $identity=@(& ssh.exe -o ConnectTimeout=8 -o StrictHostKeyChecking=yes -o NumberOfPasswordPrompts=1 $target 'test -f /etc/openwrt_release && ubus call system board')
    if($LASTEXITCODE -ne 0){Paint 'Authentication or OpenWrt identification failed / Fallo de autenticacion o identificacion' Yellow;return}
    try{$board=($identity -join "`n")|ConvertFrom-Json}catch{Paint 'Router identity not recognized / Identidad no reconocida' Yellow;return}
    if($board.release.distribution -ne 'OpenWrt'){Paint 'Only identified OpenWrt supported / Solo OpenWrt identificado' Yellow;return}
    Paint ('Router / Router: '+$board.model+' | '+$board.release.version)
    [pscustomobject]@{Gateway=$g;Target=$target;Model=$board.model;BoardName=$board.board_name;Version=$board.release.version;ReleaseTarget=$board.release.target}
}
function Test-NexusWiredGateway($g){
    $routes=@(Get-NetRoute -AddressFamily IPv4 -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue|Where-Object NextHop -eq $g)
    if($routes.Count -ne 1){return $false}
    $a=Get-NetAdapter -InterfaceIndex $routes[0].InterfaceIndex -ErrorAction SilentlyContinue
    return [bool]($a -and $a.HardwareInterface -and $a.Status -eq 'Up' -and ($a.NdisPhysicalMedium -in @('802.3',14) -or $a.InterfaceType -eq 6) -and $a.InterfaceDescription -notmatch '(?i)wireless|wi-fi|802\.11|wlan')
}
function Get-NexusOpenWrtRadio($target,$radio){
    if($radio -notmatch '^radio[0-7]$'){throw 'Invalid radio'}
    $output=@(& ssh.exe -o ConnectTimeout=8 -o StrictHostKeyChecking=yes -o NumberOfPasswordPrompts=1 $target ('test -f /etc/openwrt_release && uci -q get wireless.'+$radio+'.band && uci -q get wireless.'+$radio+'.channel'))
    if($LASTEXITCODE -ne 0 -or $output.Count -ne 2){throw 'Radio information unavailable'}
    [pscustomobject]@{Radio=$radio;Band=([string]$output[0]).Trim();Channel=([string]$output[1]).Trim()}
}
function Set-NexusOpenWrtChannel($target,$radio,$before,$after){
    if($radio -notmatch '^radio[0-7]$' -or $before -notmatch '^(auto|[0-9]{1,3})$' -or $after -notmatch '^(auto|[0-9]{1,3})$'){throw 'Invalid channel parameters'}
    # Refuse unrelated staged edits; only change a known radio's channel.
    $key='wireless.'+$radio+'.channel'
    $cmd='test -f /etc/openwrt_release && test $(uci changes wireless | wc -l) -eq 0 && test x$(uci -q get '+$key+') = x'+$before+' && uci set '+$key+'='+$after+' && uci commit wireless && wifi reload'
    & ssh.exe -o ConnectTimeout=8 -o StrictHostKeyChecking=yes -o NumberOfPasswordPrompts=1 $target $cmd | Out-Host
    return ($LASTEXITCODE -eq 0)
}
function Invoke-NexusRouterChannel {
    Show-NexusChannels
    if(!(Confirm-Nexus 'Apply a channel change on your own supported OpenWrt router? / Aplicar cambio de canal en tu router OpenWrt compatible?')){Open-NexusRouter;return}
    $r=Get-NexusOwnedOpenWrt
    if(!$r){return}
    if(!(Test-NexusWiredGateway $r.Gateway)){Paint 'Connect via Ethernet before changing Wi-Fi / Conecta por Ethernet antes de cambiar Wi-Fi' Yellow;return}
    if(Read-NexusState 'router-channel.json'){Paint 'Existing rollback record; use rundo first / Existe copia; usa rundo primero' Yellow;return}
    $radio=(Read-Host '2.4 GHz radio identifier (radio0 to radio7) / Identificador radio 2,4 GHz').Trim()
    if($radio -notmatch '^radio[0-7]$'){return}
    $old=Get-NexusOpenWrtRadio $r.Target $radio
    if($old.Band -ne '2g' -or $old.Channel -notmatch '^(auto|[0-9]{1,3})$'){Paint 'Only explicitly identified 2.4 GHz radios supported / Solo radios 2,4 GHz identificadas' Yellow;return}
    Paint ('Current channel / Canal actual: '+$old.Channel)
    $new=(Read-Host 'New channel (1, 6, 11) / Nuevo canal').Trim()
    if($new -notin @('1','6','11') -or $new -eq $old.Channel){return}
    if(!(Confirm-Nexus ('Change channel '+$old.Channel+' to '+$new+'? Wi-Fi users will briefly disconnect / Cambiar canal? Usuarios Wi-Fi se desconectaran brevemente.'))){return}
    Save-NexusState 'router-channel.json' ([pscustomobject]@{Gateway=$r.Gateway;Model=$r.Model;Radio=$radio;Previous=$old.Channel;Changed=$new})
    $ok=Set-NexusOpenWrtChannel $r.Target $radio $old.Channel $new
    $actual=Get-NexusOpenWrtRadio $r.Target $radio
    if($ok -and $actual.Channel -eq $new){Paint 'Configuration verified; measure wireless performance again / Configuracion verificada; vuelve a medir Wi-Fi'}else{Paint 'Change not verified; rollback retained / Cambio no verificado; copia conservada' Yellow}
}
function Undo-NexusRouterChannel {
    $record=Read-NexusState 'router-channel.json'
    if(!$record){Paint 'No saved router channel change / Sin cambio de canal guardado';return}
    $r=Get-NexusOwnedOpenWrt
    if(!$r -or $r.Gateway -ne $record.Gateway -or $r.Model -ne $record.Model){Paint 'Router identity mismatch / Identidad no coincide' Yellow;return}
    if(!(Test-NexusWiredGateway $r.Gateway)){Paint 'Ethernet required / Requiere Ethernet' Yellow;return}
    if($record.Radio -notmatch '^radio[0-7]$' -or $record.Previous -notmatch '^(auto|[0-9]{1,3})$' -or $record.Changed -notin @('1','6','11')){throw 'Invalid rollback record'}
    $actual=Get-NexusOpenWrtRadio $r.Target $record.Radio
    if($actual.Band -ne '2g'){return}
    if($actual.Channel -eq $record.Previous){Paint 'Original channel already active / Canal original activo';if(Confirm-Nexus 'Clear obsolete rollback record? / Borrar registro obsoleto?'){Remove-Item -LiteralPath (Get-NexusStateFile 'router-channel.json')};return}
    if($actual.Channel -ne $record.Changed){Paint 'External configuration change detected / Cambio externo detectado' Yellow;return}
    if(!(Confirm-Nexus 'Restore previous channel on your router? / Restaurar canal anterior de tu router?')){return}
    $ok=Set-NexusOpenWrtChannel $r.Target $record.Radio $record.Changed $record.Previous
    $actual=Get-NexusOpenWrtRadio $r.Target $record.Radio
    if($ok -and $actual.Channel -eq $record.Previous){Remove-Item -LiteralPath (Get-NexusStateFile 'router-channel.json');Paint 'Restored and verified / Restaurado y verificado'}else{Paint 'Restore not verified / Restauracion no verificada' Yellow}
}


function Show-NexusRouterFirmware {
    $r=Get-NexusOwnedOpenWrt
    if(!$r){return}
    if($r.ReleaseTarget -notmatch '^[a-zA-Z0-9_-]+/[a-zA-Z0-9_-]+$' -or !$r.BoardName){Paint 'Incomplete device identification / Identificacion incompleta' Yellow;return}
    Paint ('Installed / Instalado: '+$r.Version+' | Board / Placa: '+$r.BoardName)
    if(!(Confirm-Nexus 'Check public OpenWrt release metadata only? No firmware installation / Consultar metadatos publicos? Sin instalar firmware.')){return}
    try{
        $base='https://downloads.openwrt.org/releases/'
        $listing=Invoke-WebRequest -UseBasicParsing -Uri $base -TimeoutSec 15
        $versions=@([regex]::Matches([string]$listing.Content,'href=["''](\d+\.\d+\.\d+)/["'']')|ForEach-Object {$_.Groups[1].Value}|Sort-Object -Unique|Sort-Object {[version]$_} -Descending|Select-Object -First 8)
        if(!$versions.Count){Paint 'No stable release metadata found / Sin metadatos de versiones estables' Yellow;return}
        foreach($v in $versions){
            try{
                $profiles=Invoke-RestMethod -Uri ($base+$v+'/targets/'+$r.ReleaseTarget+'/profiles.json') -TimeoutSec 10
                $p=@($profiles.profiles.PSObject.Properties|Where-Object {@($_.Value.supported_devices) -contains $r.BoardName})
                if(!$p.Count){continue}
                Paint ('Matched published build / Version publicada coincidente: '+$v)
                if($r.Version -match '^\d+\.\d+\.\d+$' -and [version]$v -gt [version]$r.Version){Paint 'A newer matched stable build exists / Existe compilacion estable coincidente mas reciente' Yellow}else{Paint 'No newer matched build established / No se confirma compilacion coincidente mas reciente'}
                Paint 'Matching metadata is not an upgrade guarantee; verify hardware revision in official firmware selector / La coincidencia no garantiza actualizacion; verifica revision en selector oficial.'
                return
            }catch{}
        }
        Paint 'No matching build among queried releases / Sin compilacion coincidente en las versiones consultadas' Yellow
    }catch{Paint ('Release metadata unavailable / Metadatos no disponibles: '+$_.Exception.Message) Yellow}
}
function Save-NexusRouterSettings {
    $r=Get-NexusOwnedOpenWrt
    if(!$r){return}
    if(!(Confirm-Nexus 'Save only non-secret radio settings locally (band and channel)? / Guardar solo ajustes no secretos de radio (banda y canal)?')){return}
    $list=New-Object 'System.Collections.Generic.List[object]'
    $output=@(& ssh.exe -o ConnectTimeout=8 -o StrictHostKeyChecking=yes -o NumberOfPasswordPrompts=1 $r.Target 'test -f /etc/openwrt_release && for r in radio0 radio1 radio2 radio3 radio4 radio5 radio6 radio7; do if uci -q get wireless.$r.band >/dev/null; then echo $r; uci -q get wireless.$r.band; uci -q get wireless.$r.channel; fi; done')
    if($LASTEXITCODE -ne 0){Paint 'Router query failed / Consulta fallida' Yellow;return}
    for($i=0;$i+2 -lt $output.Count;$i+=3){
        if($output[$i] -match '^radio[0-7]$' -and $output[$i+1] -match '^(2g|5g|6g|60g)$' -and $output[$i+2] -match '^(auto|[0-9]{1,3})$'){
            $list.Add([pscustomobject]@{Radio=$output[$i];Band=$output[$i+1];Channel=$output[$i+2]})
        }
    }
    if(!$list.Count){Paint 'No recognized radio settings / Sin ajustes reconocidos' Yellow;return}
    $name='router-settings-'+[guid]::NewGuid().ToString()+'.json'
    Save-NexusState $name ([pscustomobject]@{Model=$r.Model;Version=$r.Version;Captured=(Get-Date);Radios=$list.ToArray()})
    Paint ('Saved / Guardado: '+(Get-NexusStateFile $name))
    Paint 'Selective backup only; use the vendor UI for a full private configuration backup / Copia selectiva; usa la interfaz oficial para copia completa privada.'
}


$script:universeCatalog=@()
$script:universeQueue=@()
$script:universeIndex=0
$script:universeMode='all'
$script:universeGenres=@('Tecnologia','Ciencia ficcion','Misterio','Ciencia','Aventura','Humor','Otros')
function Get-NexusUniverseDir {
    $dir=Join-Path $script:settingsPath 'Universe'
    [void](New-Item -ItemType Directory -Path $dir -Force)
    $dir
}
function Get-NexusUniversePrefs {
    $p=Read-NexusState 'universe-preferences.json'
    if(!$p){return [pscustomobject]@{Personalize=$false;Genres=@();Likes=@();Saved=@()}}
    return [pscustomobject]@{Personalize=($p.Personalize -eq $true);Genres=@($p.Genres|Where-Object {$_ -in $script:universeGenres});Likes=@($p.Likes|Where-Object {$_ -match '^N\d{4,8}$'});Saved=@($p.Saved|Where-Object {$_ -match '^N\d{4,8}$'})}
}
function Save-NexusUniversePrefs($p){Save-NexusState 'universe-preferences.json' $p}
function Convert-NexusPlain($value){
    return ([string]$value -replace '[\x00-\x08\x0B\x0C\x0E-\x1F\x7F-\x9F\u202A-\u202E\u2066-\u2069]','')
}
function Get-NexusGlobalCatalog([switch]$Refresh){
    if($script:universeCatalog.Count -and !$Refresh){return $script:universeCatalog}
    try{
        $res=Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/ivanalonsomendez15-cpu/NEXUS-OS/main/universe/catalog.json' -TimeoutSec 15 -ErrorAction Stop
        $raw=if($res.Content -is [byte[]]){[Text.Encoding]::UTF8.GetString($res.Content)}else{[string]$res.Content}
        $data=$raw|ConvertFrom-Json
        if($data.schema -ne 1 -or @($data.items).Count -gt 300){throw 'Unsupported catalog'}
        $items=@(foreach($p in $data.items){
            if($p.id -match '^N\d{4,8}$' -and $p.kind -in @('short','book','post') -and $p.genre -in $script:universeGenres -and $p.date -match '^\d{4}-\d{2}-\d{2}$' -and $p.title -and ([string]$p.title).Length -le 100 -and $p.body -and ([string]$p.body).Length -le 40000){
                [pscustomobject]@{Id=[string]$p.id;Kind=[string]$p.kind;Genre=[string]$p.genre;Date=[string]$p.date;Title=(Convert-NexusPlain $p.title);Body=(Convert-NexusPlain $p.body);Author=(Convert-NexusPlain $p.author)}
            }
        })
        if(!$items.Count -or @($items.Id|Select-Object -Unique).Count -ne $items.Count){throw 'Catalog empty or duplicate IDs'}
        $script:universeCatalog=$items
        Save-NexusState 'universe-catalog-cache.json' ([pscustomobject]@{Items=$items})
    }catch{
        $cache=Read-NexusState 'universe-catalog-cache.json'
        if($cache){$script:universeCatalog=@($cache.Items);Paint 'Offline cached catalog / Catalogo guardado sin conexion' Yellow}
        else{Paint 'Catalog unavailable / Catalogo no disponible' Yellow;return}
    }
    return $script:universeCatalog
}
function Get-NexusRankedFeed($items,$prefs){
    $items=@($items)
    if($prefs.Personalize){
        $weights=@{}
        foreach($p in $items){
            if(!$weights.ContainsKey([string]$p.Genre)){$weights[[string]$p.Genre]=0}
            if($p.Id -in @($prefs.Likes)){$weights[[string]$p.Genre]+=1}
        }
        return @($items|Sort-Object @{Expression={4*[int]($_.Genre -in $prefs.Genres)+[math]::Min(3,$weights[[string]$_.Genre])};Descending=$true},@{Expression={$_.Date};Descending=$true},Id)
    }
    return @($items|Sort-Object @{Expression={$_.Date};Descending=$true},Id)
}
function Show-NexusUniverse {
    Paint ('N E X U S  //  U N I V E R S E  '+$script:version)
    Paint 'ai | aiask | aistory | aibook | write | bookedit | read | books | feed | shorts | search | privacy'
    Paint 'desktop | aistudio | studio | discover | workspace | mission | palette | capture'
    Paint 'Shared editorial catalog + local drafts. Hosted community requires configured deployment / Catalogo editorial y borradores locales. Comunidad requiere alojamiento configurado.'
    Paint 'global | globalsetup | globalstatus | globalvideos | globalbooks | globalpost | globalai'
    Show-NexusCommunityStatus
}
function Show-NexusCatalogTable($items){
    if(!@($items).Count){Paint 'No results / Sin resultados';return}
    $items|Select-Object Id,Date,Kind,Genre,Title|Format-Table -Wrap|Out-Host
}
function Show-NexusUniverseFeed($mode='all',[switch]$Refresh){
    if($Refresh){[void](Get-NexusGlobalCatalog -Refresh)}
    $all=@(Get-NexusMediaFeed)
    if(!$all.Count){return}
    $script:universeMode=$mode
    if($mode -eq 'short'){$all=@($all|Where-Object {$_.Kind -in @('short','video')})}
    $script:universeQueue=@(Get-NexusRankedFeed $all (Get-NexusUniversePrefs))
    $script:universeIndex=0
    Show-NexusUniverseCurrent
}
function Show-NexusUniverseCurrent {
    if(!$script:universeQueue.Count){Paint 'Run feed or shorts first / Ejecuta feed o shorts primero';return}
    $p=$script:universeQueue[$script:universeIndex]
    $pref=Get-NexusUniversePrefs
    Paint ('NEXUS FEED / '+($script:universeIndex+1)+' OF '+$script:universeQueue.Count+' | '+$p.Id+' | '+$p.Date)
    Paint ($p.Genre+' // '+$p.Author) Gray
    Paint $p.Title
    $body=[string]$p.Body
    if($p.Kind -eq 'book' -and $body.Length -gt 450){$body=$body.Substring(0,450)+'...'}
    Write-Host (Convert-NexusPlain $body)
    Paint ('Liked / Me gusta: '+($p.Id -in $pref.Likes)+' | Saved / Guardado: '+($p.Id -in $pref.Saved)) Gray
    if($p.Status -eq 'local-only'){Paint 'PRIVADO / LOCAL ONLY - no publicado globalmente' Yellow}
    if($p.Status -eq 'online'){Paint 'PUBLICO EN INTERNET / WORLDWIDE' Green}
    if($p.Kind -in @('pdf','video')){Paint ('Abrir archivo / Open: mediaopen '+$p.Id)}
    Paint 'next | prev | like | save | read | upload | reportpost | exitfeed' Gray
}
function Move-NexusUniverse($delta){
    if(!$script:universeQueue.Count){Paint 'Run feed first / Ejecuta feed primero';return}
    $n=$script:universeIndex+$delta
    if($n -lt 0 -or $n -ge $script:universeQueue.Count){Paint 'End of available posts / Fin de publicaciones disponibles' Yellow;return}
    $script:universeIndex=$n
    Show-NexusUniverseCurrent
}
function Show-NexusShorts {
    Show-NexusUniverseFeed 'short'
    if(!$script:universeQueue.Count){Paint 'No hay shorts. Ejecuta upload para crear uno.';return}
    Add-Type -AssemblyName System.Windows.Forms,System.Drawing
    $form=New-Object Windows.Forms.Form
    $form.Text='NEXUS SHORTS // READING & VIDEO'
    $form.ClientSize=New-Object Drawing.Size(360,640)
    $form.MinimumSize=$form.Size
    $form.StartPosition='CenterScreen'
    $form.BackColor=[Drawing.Color]::FromArgb(4,17,9)
    $form.ForeColor=[Drawing.Color]::Lime
    $form.Font=New-Object Drawing.Font('Segoe UI',11)
    $title=New-Object Windows.Forms.Label
    $title.SetBounds(18,18,324,78);$title.Font=New-Object Drawing.Font('Segoe UI',19,[Drawing.FontStyle]::Bold)
    $info=New-Object Windows.Forms.Label
    $info.SetBounds(18,105,324,45)
    $body=New-Object Windows.Forms.TextBox
    $body.SetBounds(18,156,324,370);$body.Multiline=$true;$body.ReadOnly=$true;$body.ScrollBars='Vertical';$body.BackColor=$form.BackColor;$body.ForeColor=[Drawing.Color]::White;$body.BorderStyle='None'
    $prev=New-Object Windows.Forms.Button
    $prev.Text='Anterior';$prev.SetBounds(18,545,152,42)
    $next=New-Object Windows.Forms.Button
    $next.Text='Siguiente';$next.SetBounds(190,545,152,42)
    $close=New-Object Windows.Forms.Button
    $close.Text='Inicio (F12)';$close.SetBounds(18,593,100,30)
    $create=New-Object Windows.Forms.Button;$create.Text='Crear / subir';$create.SetBounds(125,593,105,30)
    $open=New-Object Windows.Forms.Button;$open.Text='Abrir archivo';$open.SetBounds(237,593,105,30)
    $form.Controls.AddRange(@($title,$info,$body,$prev,$next,$close,$create,$open))
    $ctx=[pscustomobject]@{Items=@($script:universeQueue);Index=0;Selected=''}
    $render={
        $p=$ctx.Items[$ctx.Index]
        $title.Text=$p.Title
        $info.Text=($ctx.Index+1).ToString()+'/'+$ctx.Items.Count+' | '+$p.Id+' | '+$p.Genre
        $body.Text=$p.Body+$(if($p.Status -eq 'local-only'){[Environment]::NewLine+[Environment]::NewLine+'PRIVADO - solo este equipo'}else{''})
        $open.Enabled=($p.Kind -in @('video','pdf'))
        $prev.Enabled=($ctx.Index -gt 0);$next.Enabled=($ctx.Index -lt $ctx.Items.Count-1)
    }.GetNewClosure()
    $prev.Add_Click({if($ctx.Index -gt 0){$ctx.Index--; & $render}}.GetNewClosure())
    $next.Add_Click({if($ctx.Index -lt $ctx.Items.Count-1){$ctx.Index++; & $render}}.GetNewClosure())
    $close.Add_Click({$form.Close()}.GetNewClosure())
    $create.Add_Click({$ctx.Selected='upload';$form.Close()}.GetNewClosure())
    $open.Add_Click({$p=$ctx.Items[$ctx.Index];if($p.Id -match '^M[a-f0-9]{32}$'){$ctx.Selected='mediaopen '+$p.Id;$form.Close()}}.GetNewClosure())
    $form.KeyPreview=$true
    $form.Add_KeyDown({param($sender,$event)if($event.KeyCode -in @([Windows.Forms.Keys]::Escape,[Windows.Forms.Keys]::F12)){$form.Close()}}.GetNewClosure())
    & $render
    try{[void]$form.ShowDialog();$script:universeIndex=$ctx.Index;if($ctx.Selected){$script:queuedCommand=$ctx.Selected}}finally{$form.Dispose()}
}
function Find-NexusUniverse($query){
    $items=@(Get-NexusMediaFeed)
    if(!$query){$query=Read-Host 'ID, date, title, author or genre / ID, fecha, titulo, autor o genero'}
    $q=([string]$query).Trim()
    if(!$q){return}
    if($q -match '^\d{1,8}$'){
        $id='N'+([long]$q).ToString('D4')
        Show-NexusCatalogTable @($items|Where-Object Id -eq $id);return
    }
    if($q -match '^(\d{4}-\d{2}-\d{2})\s+(\d{1,8})$'){
        $date=$Matches[1];$id='N'+([long]$Matches[2]).ToString('D4')
        Show-NexusCatalogTable @($items|Where-Object {$_.Id -eq $id -and $_.Date -eq $date});return
    }
    Show-NexusCatalogTable @($items|Where-Object {($_.Id+' '+$_.Date+' '+$_.Title+' '+$_.Author+' '+$_.Genre).IndexOf($q,[StringComparison]::OrdinalIgnoreCase) -ge 0})
}
function Get-NexusLocalBooks {
    $dir=Get-NexusUniverseDir
    foreach($f in (Get-ChildItem -LiteralPath $dir -File -Filter 'B*.json' -ErrorAction SilentlyContinue)){
        if($f.Name -notmatch '^B[a-f0-9]{32}\.json$' -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
        try{
            $b=Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8|ConvertFrom-Json
            if($b.Id -eq $f.BaseName -and $b.Title -and $b.Body){$b}
        }catch{}
    }
}
function Save-NexusBook($book){
    if($book.Id -notmatch '^B[a-f0-9]{32}$' -or !$book.Title -or !$book.Body -or $book.Body.Length -gt 200000){throw 'Invalid book'}
    $file=Join-Path (Get-NexusUniverseDir) ($book.Id+'.json')
    if((Test-Path -LiteralPath $file) -and ((Get-Item -LiteralPath $file).Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid book path'}
    $book|ConvertTo-Json -Depth 4|Set-Content -LiteralPath $file -Encoding UTF8
}
function Get-NexusBookItem($id){
    if(!$id -and $script:universeQueue.Count){return $script:universeQueue[$script:universeIndex]}
    if(!$id){$id=Read-Host 'Book or post ID / ID de libro o publicacion'}
    if($id -match '^\d{1,8}$'){$id='N'+([long]$id).ToString('D4')}
    if($id -match '^G[a-f0-9]{32}$'){return (Get-NexusCloudFeed|Where-Object Id -eq $id|Select-Object -First 1)}
    if($id -match '^B[a-f0-9]{32}$'){return (Get-NexusLocalBooks|Where-Object Id -eq $id|Select-Object -First 1)}
    if($id -match '^N\d{4,8}$'){return (Get-NexusGlobalCatalog|Where-Object Id -eq $id|Select-Object -First 1)}
    Paint 'Invalid ID / ID no valido' Yellow
}
function Read-NexusBookText {
    Paint 'Enter text line by line. Finish with a line containing only . / Escribe texto. Termina con una linea que solo contenga .'
    $lines=New-Object 'System.Collections.Generic.List[string]'
    $count=0
    while($count -lt 200000){
        $line=Read-Host
        if($line -eq '.' -or $null -eq $line){break}
        if($count+$line.Length+2 -gt 200000){break}
        $lines.Add($line);$count+=$line.Length+2
    }
    return ($lines -join [Environment]::NewLine)
}
function New-NexusBook($kind='book'){
    $title=(Read-Host 'Title / Titulo').Trim()
    if(!$title -or $title.Length -gt 100){Paint 'Title required, max 100 characters / Titulo obligatorio, maximo 100 caracteres' Yellow;return}
    Paint ($script:universeGenres -join ' | ')
    $genre=Read-Host 'Genre / Genero'
    if($genre -notin $script:universeGenres){$genre='Otros'}
    $body=Read-NexusBookText
    if(!$body.Trim() -or ($kind -eq 'short' -and $body.Length -gt 1500)){Paint 'Empty or short too long / Vacio o short demasiado largo' Yellow;return}
    $book=[pscustomobject]@{Id=('B'+[guid]::NewGuid().ToString('N'));Title=$title;Genre=$genre;Kind=$kind;Body=$body;Date=(Get-Date -Format yyyy-MM-dd);Author='Private local draft';Status='local'}
    Save-NexusBook $book
    Paint ('Saved private draft / Borrador privado guardado: '+$book.Id)
}
function Add-NexusBookChapter($id){
    if(!$id){$id=Read-Host 'Local book ID / ID libro local'}
    if($id -notmatch '^B[a-f0-9]{32}$'){return}
    $b=Get-NexusBookItem $id
    if(!$b -or $b.Kind -ne 'book'){Paint 'Local book not found / Libro local no encontrado' Yellow;return}
    $chapter=Read-NexusBookText
    if(!$chapter.Trim()){return}
    $b.Body=$b.Body+[Environment]::NewLine+[Environment]::NewLine+$chapter
    if($b.Body.Length -gt 200000){Paint 'Book limit reached / Limite del libro alcanzado' Yellow;return}
    Save-NexusBook $b
    Paint 'Chapter appended / Capitulo añadido'
}
function Get-NexusReaderPages($body,$size=1200){
    $rest=[string]$body
    while($rest.Length -gt $size){
        $cut=$rest.LastIndexOf(' ',$size)
        if($cut -lt ($size/2)){$cut=$size}
        $rest.Substring(0,$cut)
        $rest=$rest.Substring($cut).TrimStart()
    }
    if($rest.Length){$rest}
}
function Show-NexusReader($id){
    if(!$id -and $script:universeQueue.Count){$id=$script:universeQueue[$script:universeIndex].Id}
    if($id -match '^M[a-f0-9]{32}$'){Open-NexusMedia $id;return}
    $b=Get-NexusBookItem $id
    if(!$b){Paint 'Item not found / No encontrado' Yellow;return}
    $pages=@(Get-NexusReaderPages $b.Body)
    if(!$pages.Count){return}
    $marks=Read-NexusState 'universe-bookmarks.json'
    $page=0
    if($marks){$prop=$marks.PSObject.Properties[$b.Id];if($prop){$page=[math]::Max(0,[math]::Min($pages.Count-1,[int]$prop.Value))}}
    while($true){
        Clear-Host
        Paint ($b.Title+' | '+$b.Id+' | PAGE / PAGINA '+($page+1)+'/'+$pages.Count)
        Write-Host (Convert-NexusPlain $pages[$page])
        $choice=Read-Host 'N next/siguiente | P previous/anterior | B bookmark/marcador | Q quit/salir'
        switch($choice.ToLowerInvariant()){
            'n'{if($page -lt $pages.Count-1){$page++}}
            'p'{if($page -gt 0){$page--}}
            'b'{
                $map=@{}
                if($marks){foreach($p in $marks.PSObject.Properties){$map[$p.Name]=$p.Value}}
                $map[$b.Id]=$page
                Save-NexusState 'universe-bookmarks.json' $map
                $marks=Read-NexusState 'universe-bookmarks.json'
            }
            'q'{return}
            default {if(!$choice){return}}
        }
    }
}
function Export-NexusBook($id,$format='txt'){
    $b=Get-NexusBookItem $id
    if(!$b){return}
    $base=Join-Path (Get-NexusUniverseDir) ('export-'+$b.Id)
    if($format -eq 'html'){
        $title=[Net.WebUtility]::HtmlEncode([string]$b.Title)
        $body=[Net.WebUtility]::HtmlEncode([string]$b.Body)
        $html='<!doctype html><meta charset="utf-8"><title>'+$title+'</title><style>body{max-width:70ch;margin:3rem auto;font:18px/1.7 Georgia,serif;padding:1rem}article{white-space:pre-wrap}@page{margin:2cm}</style><h1>'+$title+'</h1><article>'+$body+'</article>'
        $file=$base+'.html'
        if((Test-Path -LiteralPath $file) -and ((Get-Item -LiteralPath $file).Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid export path'}
        Set-Content -LiteralPath $file -Value $html -Encoding UTF8
        Paint 'Open print dialog and choose Microsoft Print to PDF / Abre imprimir y elige Microsoft Print to PDF'
        if(Confirm-Nexus 'Open local print-ready file? / Abrir archivo local listo para imprimir?'){Start-Process $file}
    }else{
        $file=$base+'.txt'
        if((Test-Path -LiteralPath $file) -and ((Get-Item -LiteralPath $file).Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid export path'}
        Set-Content -LiteralPath $file -Value ($b.Title+[Environment]::NewLine+[Environment]::NewLine+$b.Body) -Encoding UTF8
        if(Confirm-Nexus 'Open in Windows Notepad? / Abrir en Bloc de notas?'){Start-Process notepad.exe -ArgumentList ('"'+$file+'"')}
    }
    Paint ('Saved / Guardado: '+$file)
}
function Set-NexusUniverseReaction($kind){
    if(!$script:universeQueue.Count){Paint 'Run feed first / Ejecuta feed primero';return}
    $p=Get-NexusUniversePrefs
    $id=$script:universeQueue[$script:universeIndex].Id
    $list=@($p.$kind)
    if($id -in $list){$p.$kind=@($list|Where-Object {$_ -ne $id})}else{$p.$kind=@($list+$id)}
    Save-NexusUniversePrefs $p
    Show-NexusUniverseCurrent
}
function Show-NexusUniversePrivacy {
    $p=Get-NexusUniversePrefs
    Paint ('Personalization / Personalizacion: '+$p.Personalize)
    Paint ('Genres / Generos: '+($p.Genres -join ', '))
    Paint '1 Choose genres and enable | 2 Chronological | 3 Reset preferences | 0 Back'
    Paint 'No time tracking. Local preferences only / Sin seguimiento de tiempo. Preferencias locales.'
    $c=Read-Host 'Option / Opcion'
    if($c -eq '1'){
        for($i=0;$i -lt $script:universeGenres.Count;$i++){Write-Host (($i+1).ToString()+'. '+$script:universeGenres[$i])}
        $inputGenres=Read-Host 'Numbers separated by commas / Numeros separados por comas'
        $selected=@(foreach($v in ($inputGenres -split ',')){if($v.Trim() -match '^[1-7]$'){$script:universeGenres[[int]$v.Trim()-1]}})
        $p.Genres=@($selected|Select-Object -Unique);$p.Personalize=$true
    }elseif($c -eq '2'){$p.Personalize=$false}
    elseif($c -eq '3'){if(!(Confirm-Nexus 'Reset likes favorites and preferences? / Borrar favoritos y preferencias?')){return};$p.Personalize=$false;$p.Genres=@();$p.Likes=@();$p.Saved=@()}
    else{return}
    Save-NexusUniversePrefs $p
    Paint 'Saved locally / Guardado localmente'
}
function Save-NexusSubmission($id){
    if(!$id){$id=Read-Host 'Local draft ID / ID de borrador local'}
    if($id -notmatch '^B[a-f0-9]{32}$'){return}
    $b=Get-NexusBookItem $id
    if(!$b){return}
    if(!(Confirm-Nexus 'Prepare private submission file? Original content, no personal data. NOT uploaded / Preparar archivo privado original sin datos personales? NO se sube.')){return}
    $file=Join-Path (Get-NexusUniverseDir) ('submission-'+$b.Id+'.json')
    if(Test-Path -LiteralPath $file){Paint 'Submission already exists / Ya existe solicitud local';return}
    [pscustomobject]@{Title=$b.Title;Body=$b.Body;Genre=$b.Genre;Kind=$b.Kind;Status='local-only';Prepared=(Get-Date -Format o)}|ConvertTo-Json -Depth 3|Set-Content -LiteralPath $file -Encoding UTF8
    Paint ('Private submission file / Solicitud privada: '+$file)
    Paint 'No publishing server available; not public / Sin servidor de publicacion; no es publico' Yellow
}
function Save-NexusPostReport {
    if(!$script:universeQueue.Count){Paint 'Run feed first / Ejecuta feed primero';return}
    $p=$script:universeQueue[$script:universeIndex]
    $reason=Read-Host 'Reason (no personal information) / Motivo (sin datos personales)'
    if(!$reason.Trim() -or $reason.Length -gt 500){return}
    if(!(Confirm-Nexus 'Save local report only? Not sent to moderators / Guardar denuncia solo local? No se envia a moderadores')){return}
    $name='report-'+[guid]::NewGuid().ToString('N')+'.json'
    Save-NexusState $name ([pscustomobject]@{Id=$p.Id;Reason=$reason;Status='local-only'})
    Paint ('Local report / Denuncia local: '+(Get-NexusStateFile $name))
}

$script:aiAllowedModels=@('qwen2.5:7b','qwen2.5:3b','qwen2.5:1.5b')
$script:aiHistory=New-Object 'System.Collections.Generic.List[object]'
function Get-NexusAiInstalled {
    try {
        $r=Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/tags' -TimeoutSec 4 -MaximumRedirection 0 -ErrorAction Stop
        @($r.models|Where-Object {$_.name -in $script:aiAllowedModels}|ForEach-Object {$_.name})
    }catch{}
}
function Get-NexusAiModel {
    $installed=@(Get-NexusAiInstalled)
    $state=$null
    try{$state=Read-NexusState 'ai-local.json'}catch{}
    if($state -and $state.Model -in $installed){return [string]$state.Model}
    foreach($model in $script:aiAllowedModels){if($model -in $installed){return $model}}
}
function Find-NexusOllama {
    $cmd=Get-Command ollama.exe -CommandType Application -ErrorAction SilentlyContinue|Select-Object -First 1
    if($cmd){return $cmd.Source}
    $standard=Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'
    if(Test-Path -LiteralPath $standard -PathType Leaf){return $standard}
}
function Test-NexusOllamaService {
    try{$r=Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/tags' -TimeoutSec 3 -MaximumRedirection 0 -ErrorAction Stop;return ($null -ne $r.PSObject.Properties['models'])}catch{return $false}
}
function Start-NexusOllama($exe){
    if(Test-NexusOllamaService){return $true}
    if(!(Confirm-Nexus 'Iniciar Ollama en segundo plano, solo en este PC?')){return $false}
    $app=Join-Path (Split-Path -Parent $exe) 'ollama app.exe'
    if(Test-Path -LiteralPath $app -PathType Leaf){Start-Process -FilePath $app}
    else{
        $previous=$env:OLLAMA_HOST
        try{$env:OLLAMA_HOST='127.0.0.1:11434';Start-Process -FilePath $exe -ArgumentList 'serve' -WindowStyle Hidden}
        finally{$env:OLLAMA_HOST=$previous}
    }
    for($i=0;$i -lt 12;$i++){
        if(Test-NexusOllamaService){return $true}
        Start-Sleep -Seconds 1
    }
    return $false
}

function Show-NexusAiStatus {
    $models=@(Get-NexusAiInstalled)
    if(!$models.Count){
        $exe=Find-NexusOllama
        Paint 'IA LOCAL NO PREPARADA / LOCAL AI NOT READY' Yellow
        if(!$exe){Paint 'Motor Ollama no instalado. Escribe /setup dentro del chat para instalarlo con tu permiso.' Yellow}
        else{
            try{
                $null=Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/tags' -TimeoutSec 4 -MaximumRedirection 0 -ErrorAction Stop
                Paint 'Ollama responde, pero falta un modelo compatible. Ejecuta aisetup.' Yellow
            }catch{Paint 'Ollama instalado, pero no responde. Abre Ollama desde Inicio de Windows y vuelve a probar.' Yellow}
        }
        Paint 'Escribe /setup para instalar o configurar el motor y el modelo.' Gray
        return
    }
    Paint ('LOCAL AI READY / IA LOCAL LISTA: '+(Get-NexusAiModel))
    Paint ('Installed supported models / Modelos compatibles: '+($models -join ', '))
    Paint 'No cloud API or per-message fee / Sin API remota ni coste por mensaje.'
}
function Invoke-NexusAiSetup([switch]$Recommended){
    $exe=Find-NexusOllama
    if(!$exe){
        Paint 'Configuracion inicial gratuita: Ollama (motor local) y un modelo de IA.' Yellow
        Paint 'Se necesita Internet y aproximadamente 4 GB o mas para el motor, mas el espacio del modelo.' Gray
        $winget=Get-Command winget.exe -CommandType Application -ErrorAction SilentlyContinue|Select-Object -First 1
        if(!$winget){Paint 'WinGet no disponible. Instalador oficial: https://ollama.com/download/windows' Yellow;return}
        if(!(Confirm-Nexus 'Instalar Ollama.Ollama desde WinGet en tu cuenta de Windows? Se aplican sus acuerdos de licencia.')){return}
        & $winget.Source install --id Ollama.Ollama --exact --source winget --accept-package-agreements --accept-source-agreements | Out-Host
        $rc=$LASTEXITCODE
        $exe=Find-NexusOllama
        if(!$exe){
            $env:Path=[Environment]::GetEnvironmentVariable('Path','Machine')+';'+[Environment]::GetEnvironmentVariable('Path','User')
            $exe=Find-NexusOllama
        }
        if(!$exe){Paint ('No se detecto el motor tras WinGet (codigo '+$rc+'). Reabre NEXUS o usa https://ollama.com/download/windows') Yellow;return}
    }
    if(!(Start-NexusOllama $exe)){Paint 'Motor no disponible en 127.0.0.1:11434. Abre Ollama desde Inicio de Windows y repite /setup.' Yellow;return}
    Paint '1. Qwen2.5 7B (4.7 GB; recommended / recomendado)'
    Paint '2. Qwen2.5 3B (1.9 GB; lighter / ligero)'
    Paint '3. Qwen2.5 1.5B (0.99 GB; basic / basico)'
    $choice=if($Recommended){'1'}else{Read-Host 'Modelo (Enter = recomendado 1; Q = cancelar)'}
    if(!$choice){$choice='1'}
    if($choice -notin @('1','2','3')){return}
    $model=$script:aiAllowedModels[[int]$choice-1]
    if($model -notin @(Get-NexusAiInstalled)){
        if(!(Confirm-Nexus ('Download local model '+$model+' using Ollama? Uses disk and internet, no API fee / Descargar modelo local? Usa disco e internet, sin tarifa API.'))){return}
        & $exe pull $model | Out-Host
        if($LASTEXITCODE -ne 0){Paint 'Download failed. Start Ollama first / Descarga fallida. Inicia Ollama primero.' Yellow;return}
    }
    if($model -notin @(Get-NexusAiInstalled)){Paint 'Model not detected / Modelo no detectado' Yellow;return}
    Save-NexusState 'ai-local.json' ([pscustomobject]@{Model=$model})
    Show-NexusAiStatus
}
function Invoke-NexusAiText($messages,$maxTokens=1000){
    $model=Get-NexusAiModel
    if(!$model){throw 'Local model unavailable / Modelo local no disponible. Run aisetup'}
    $system=@{role='system';content='You are NEXUS AI, a helpful educational and creative assistant for all ages. Reply in the user language. Do not request private information, enable unauthorized computer access, or provide harmful instructions. You cannot control this computer. Write original age-appropriate fiction when asked.'}
    $all=@($system)+@($messages|Select-Object -Last 10)
    $payload=@{model=$model;messages=$all;stream=$false;options=@{num_ctx=4096;num_predict=[math]::Min(2200,[math]::Max(64,$maxTokens))};keep_alive='2m'}
    $result=Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/chat' -Method Post -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes(($payload|ConvertTo-Json -Depth 8 -Compress))) -TimeoutSec 240 -MaximumRedirection 0 -ErrorAction Stop
    if(!$result.message.content){throw 'Local model returned no text / Modelo local sin respuesta'}
    return (Convert-NexusPlain $result.message.content)
}
function Open-NexusAiWeb {
    if(Confirm-Nexus 'Open ChatGPT in your browser? / Abrir ChatGPT en navegador?'){Start-Process 'https://chatgpt.com/'}
}
function Get-NexusAiInputAction($q){
    if($null -eq $q){return 'exit'}
    $v=([string]$q).Trim()
    switch($v.ToLowerInvariant()){
        '/exit'{return 'exit'}
        '/clear'{return 'clear'}
        '/setup'{return 'setup'}
        '/status'{return 'status'}
        '/retry'{return 'status'}
    }
    if(!$v){return 'empty'}
    if($v.Length -gt 3000){return 'long'}
    return 'message'
}
function Show-NexusAI {
    Clear-Host
    Paint '============================================================'
    Paint '                 N E X U S  //  A I'
    Paint 'ENTER: ENVIAR | F12: INICIO | /setup: CONFIGURAR | /status: ESTADO'
    Paint '/clear: BORRAR CHAT | /exit: VOLVER A NEXUS'
    Paint 'IA local. Las respuestas pueden contener errores.'
    Paint '============================================================'
    Show-NexusAiStatus
    foreach($m in @($script:aiHistory.ToArray()|Select-Object -Last 6)){
        if($m.role -eq 'user'){Paint 'TU >' Cyan}else{Paint 'NEXUS AI >'}
        Write-Host $m.content
    }
    while($true){
        $q=Read-Host 'TU (Enter envia)'
        $action=Get-NexusAiInputAction $q
        if($action -eq 'exit'){return}
        if($action -eq 'empty'){continue}
        if($action -eq 'clear'){$script:aiHistory.Clear();Paint 'Conversacion borrada / Conversation cleared';continue}
        if($action -eq 'status'){Show-NexusAiStatus;continue}
        if($action -eq 'setup'){
            try{Invoke-NexusAiSetup}catch{if($script:homeRequested){throw};Paint ('Configuracion fallida: '+$_.Exception.Message) Yellow}
            Paint 'Sigues dentro del chat. Escribe /status o tu mensaje.' Gray
            continue
        }
        if($action -eq 'long'){Paint 'Maximo 3000 caracteres / Maximum 3000 characters' Yellow;continue}
        $model=Get-NexusAiModel
        if(!$model){
            Paint 'PRIMER USO: tu mensaje se conserva mientras preparamos la IA.' Yellow
            Paint 'Motor gratuito Ollama y modelo Qwen2.5 7B (aprox. 4.7 GB de modelo). No hay tarifa por mensaje.'
            if(Confirm-Nexus 'Configurar ahora la IA para responder a este mensaje?'){
                try{Invoke-NexusAiSetup -Recommended}catch{if($script:homeRequested){throw};Paint ('Configuracion fallida: '+$_.Exception.Message) Yellow}
                $model=Get-NexusAiModel
            }
            if(!$model){
                Paint 'IA no preparada; no se ha enviado el mensaje. Puedes reintentar con /setup.' Yellow
                continue
            }
            Paint 'Modelo listo. Enviando tu mensaje original...' Green
        }
        $script:aiHistory.Add(@{role='user';content=$q})
        Paint 'NEXUS AI // Pensando...' Gray
        try{
            $answer=Invoke-NexusAiText $script:aiHistory.ToArray() 1200
            $script:aiHistory.Add(@{role='assistant';content=$answer})
            while($script:aiHistory.Count -gt 10){$script:aiHistory.RemoveAt(0)}
            Paint 'NEXUS AI >'
            Write-Host $answer
            Write-Host ''
        }catch{
            $script:aiHistory.RemoveAt($script:aiHistory.Count-1)
            Paint ('No se pudo generar la respuesta: '+$_.Exception.Message) Yellow
            Paint 'El chat sigue abierto. Prueba /status o /setup.' Gray
        }
    }
}
function Add-NexusAiBook($id){
    if(!(Get-NexusAiModel)){Show-NexusAiStatus;return}
    if(!$id){$id=Read-Host 'Local book ID / ID libro local'}
    if($id -notmatch '^B[a-f0-9]{32}$'){return}
    $b=Get-NexusBookItem $id
    if(!$b -or $b.Kind -ne 'book'){return}
    $topic=Read-Host 'Next chapter idea / Idea para el siguiente capitulo'
    if(!$topic -or $topic.Length -gt 1000){return}
    $tail=$b.Body.Substring([math]::Max(0,$b.Body.Length-2500))
    $prompt='Write one original chapter in Spanish, suitable for all ages. Title: '+$b.Title+'; genre: '+$b.Genre+'; idea: '+$topic+'; previous excerpt: '+$tail
    Paint 'Generating locally / Generando localmente' Gray
    $answer=Invoke-NexusAiText @(@{role='user';content=$prompt}) 1800
    Write-Host $answer
    if(Confirm-Nexus 'Append this reviewed chapter? / Anadir este capitulo revisado?'){
        $b.Body=$b.Body+[Environment]::NewLine+[Environment]::NewLine+$answer
        Save-NexusBook $b
        Paint 'Chapter saved / Capitulo guardado'
    }
}
function Show-NexusLocalVideo {
    $file=Read-Host 'Local video path / Ruta de video local'
    if(!(Test-Path -LiteralPath $file -PathType Leaf)){return}
    $item=Get-Item -LiteralPath $file
    if($item.Extension -notin @('.mp4','.webm','.mov','.wmv','.mkv') -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){Paint 'Unsupported local video / Video local no compatible' Yellow;return}
    if(Confirm-Nexus 'Open local video in Windows default player? / Abrir video local en reproductor de Windows?'){Start-Process -FilePath $item.FullName}
}
function Show-NexusUniverseProfile {
    $p=Get-NexusUniversePrefs
    Paint 'LOCAL PROFILE / PERFIL LOCAL (no online account)'
    Paint ('Saved / Favoritos: '+@($p.Saved).Count+' | Likes: '+@($p.Likes).Count+' | Private drafts / Borradores: '+@(Get-NexusLocalBooks).Count)
    Paint ('Preferences / Preferencias: '+$p.Personalize+' | '+($p.Genres -join ', '))
}


function Import-NexusLocalText {
    $file=Read-Host 'Path to your original local UTF-8 TXT / Ruta a TXT UTF-8 original local'
    if(!(Test-Path -LiteralPath $file -PathType Leaf)){return}
    $f=Get-Item -LiteralPath $file
    if($f.Extension -ne '.txt' -or $f.Length -gt 800000 -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){Paint 'TXT up to 800 KB required / Requiere TXT hasta 800 KB' Yellow;return}
    $body=Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8
    if(!$body -or $body.Length -gt 200000){Paint 'Text limit: 200000 characters / Limite: 200000 caracteres' Yellow;return}
    $title=(Read-Host 'Book title / Titulo del libro').Trim()
    if(!$title -or $title.Length -gt 100){return}
    Paint ($script:universeGenres -join ' | ')
    $genre=Read-Host 'Genre / Genero'
    if($genre -notin $script:universeGenres){$genre='Otros'}
    if(!(Confirm-Nexus 'Import a private local draft? Nothing is uploaded / Importar borrador privado local? No se sube nada')){return}
    $book=[pscustomobject]@{Id=('B'+[guid]::NewGuid().ToString('N'));Title=$title;Genre=$genre;Kind='book';Body=$body;Date=(Get-Date -Format yyyy-MM-dd);Author='Private local draft';Status='local'}
    Save-NexusBook $book
    Paint ('Private draft / Borrador privado: '+$book.Id)
}
function Edit-NexusLocalBook($id){
    if(!$id){$id=Read-Host 'Local book ID / ID de libro local'}
    if($id -notmatch '^B[a-f0-9]{32}$'){Paint 'Only private drafts can be edited / Solo borradores privados' Yellow;return}
    $b=Get-NexusBookItem $id
    if(!$b){return}
    Add-Type -AssemblyName System.Windows.Forms,System.Drawing
    $form=New-Object Windows.Forms.Form
    $form.Text='NEXUS STUDIO // PRIVATE BOOK EDITOR'
    $form.ClientSize=New-Object Drawing.Size(860,640)
    $form.MinimumSize=New-Object Drawing.Size(500,400)
    $form.StartPosition='CenterScreen'
    $form.BackColor=[Drawing.Color]::FromArgb(4,17,9)
    $form.ForeColor=[Drawing.Color]::Lime
    $form.Font=New-Object Drawing.Font('Segoe UI',11)
    $title=New-Object Windows.Forms.TextBox
    $title.Dock='Top';$title.MaxLength=100;$title.Text=$b.Title
    $text=New-Object Windows.Forms.TextBox
    $text.Dock='Fill';$text.Multiline=$true;$text.ScrollBars='Vertical';$text.MaxLength=200000;$text.AcceptsReturn=$true;$text.Text=$b.Body
    $text.BackColor=$form.BackColor;$text.ForeColor=[Drawing.Color]::White
    $save=New-Object Windows.Forms.Button
    $save.Dock='Bottom';$save.Height=48;$save.Text='Guardar borrador privado / Save private draft'
    $save.DialogResult=[Windows.Forms.DialogResult]::OK
    $form.Controls.Add($text);$form.Controls.Add($title);$form.Controls.Add($save)
    $form.KeyPreview=$true
    $form.Add_KeyDown({param($sender,$e)if($e.KeyCode -eq [Windows.Forms.Keys]::F12){$e.Handled=$true;$e.SuppressKeyPress=$true;if([Windows.Forms.MessageBox]::Show('Volver al inicio sin guardar cambios?','NEXUS','YesNo') -eq 'Yes'){$form.DialogResult=[Windows.Forms.DialogResult]::Cancel;$form.Close()}}}.GetNewClosure())
    try{
        $result=$form.ShowDialog()
        if($result -eq [Windows.Forms.DialogResult]::OK){
            if(!$title.Text.Trim() -or !$text.Text.Trim() -or ($b.Kind -eq 'short' -and $text.Text.Length -gt 1500)){Paint 'Invalid or too long draft / Borrador no valido o largo' Yellow;return}
            $b.Title=$title.Text.Trim();$b.Body=$text.Text
            Save-NexusBook $b
            Paint 'Private draft updated / Borrador privado actualizado'
        }
    }finally{$form.Dispose()}
}


function Get-NexusCommunityUrl {
    $record=Read-NexusState 'universe-server.json'
    if(!$record -or !$record.Url){return ''}
    $u=$null
    if(![uri]::TryCreate([string]$record.Url,[UriKind]::Absolute,[ref]$u)){return ''}
    if($u.Scheme -ne 'https' -or $u.UserInfo -or $u.Query -or $u.Fragment -or $u.AbsolutePath -ne '/'){return ''}
    return $u.GetLeftPart([UriPartial]::Authority)
}
function Set-NexusCommunityUrl {
    Paint 'Configure only the official HTTPS address of a trusted deployed Nexus server. No passwords are saved here. / Configura solo el HTTPS oficial de un servidor Nexus de confianza. No se guardan contrasenas.'
    $value=(Read-Host 'HTTPS address / Direccion HTTPS').Trim()
    if($value -eq 'clear'){
        if(Confirm-Nexus 'Remove server configuration? / Eliminar configuracion?'){
            $f=Join-Path $script:settingsPath 'universe-server.json'
            if(Test-Path -LiteralPath $f){Remove-Item -LiteralPath $f}
        }
        return
    }
    $u=$null
    if(![uri]::TryCreate($value,[UriKind]::Absolute,[ref]$u) -or $u.Scheme -ne 'https' -or $u.UserInfo -or $u.Query -or $u.Fragment -or $u.AbsolutePath -ne '/'){Paint 'Use HTTPS origin only / Usa solo origen HTTPS' Yellow;return}
    if(!(Confirm-Nexus ('Check server '+$u.Host+'? / Comprobar servidor?'))){return}
    try{
        $health=Invoke-RestMethod -Uri ($u.GetLeftPart([UriPartial]::Authority)+'/health') -TimeoutSec 10 -MaximumRedirection 0
        if($health.status -ne 'ok' -or $health.schema -ne 1 -or $health.service -ne 'nexus-universe'){throw 'Unexpected service'}
        Save-NexusState 'universe-server.json' ([pscustomobject]@{Url=$u.GetLeftPart([UriPartial]::Authority)})
        Paint 'Server response verified / Respuesta del servidor verificada'
    }catch{Paint 'Server unavailable or not recognized; configuration unchanged / Servidor no disponible o desconocido; sin cambios' Yellow}
}
function Open-NexusCommunity($route=''){
    $base=Get-NexusCommunityUrl
    if(!$base){Paint 'No deployed community server configured. Use globalsetup when hosting is ready / Sin servidor comunitario configurado. Usa globalsetup cuando este alojado.' Yellow;return}
    if($route -notin @('','/feed?kind=video','/feed?kind=book','/feed?kind=short','/write','/login','/signup','/ai','/privacy','/saved','/moderation','/mine')){throw 'Unsupported route'}
    if(Confirm-Nexus ('Open community in browser at '+$base+'? / Abrir comunidad en navegador?')){Start-Process ($base+$route)}
}
function Show-NexusCommunityStatus {
    $base=Get-NexusCommunityUrl
    if(!$base){Paint 'GLOBAL: NOT CONFIGURED / GLOBAL: SIN CONFIGURAR' Yellow;return}
    try{
        $h=Invoke-RestMethod -Uri ($base+'/health') -TimeoutSec 10 -MaximumRedirection 0
        if($h.status -ne 'ok' -or $h.schema -ne 1 -or $h.service -ne 'nexus-universe'){throw 'Unexpected response'}
        Paint ('GLOBAL: ONLINE | AI: '+$h.ai+' | '+$base)
    }catch{Paint 'GLOBAL: UNAVAILABLE / NO DISPONIBLE' Yellow}
}


function Get-NexusMissionMetrics {
    $os=Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $cpu=(Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue|Measure-Object LoadPercentage -Average).Average
    $ram=$null;if($os.TotalVisibleMemorySize){$ram=100*(1-$os.FreePhysicalMemory/$os.TotalVisibleMemorySize)}
    $drive=Get-CimInstance Win32_LogicalDisk -Filter ("DeviceID='"+$env:SystemDrive+"'") -ErrorAction SilentlyContinue
    $free=$null;if($drive.Size){$free=100*$drive.FreeSpace/$drive.Size}
    $gpu=$null
    $eng=@(Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -ErrorAction SilentlyContinue|Where-Object {$null -ne $_.UtilizationPercentage})
    if($eng.Count){$gpu=($eng|Measure-Object UtilizationPercentage -Maximum).Maximum}
    $net=Get-NetAdapterStatistics -ErrorAction SilentlyContinue
    $rx=$null;$tx=$null
    if($net){$rx=($net|Measure-Object ReceivedBytes -Sum).Sum;$tx=($net|Measure-Object SentBytes -Sum).Sum}
    [pscustomobject]@{At=[datetime]::UtcNow;CPU=$cpu;RAM=$ram;GPU=$gpu;DiskFree=$free;Rx=$rx;Tx=$tx}
}
function Show-NexusMissionControl {
    Add-Type -AssemblyName System.Windows.Forms,System.Drawing
    $f=New-Object Windows.Forms.Form
    $f.Text='NEXUS // MISSION CONTROL'
    $f.ClientSize=New-Object Drawing.Size(1120,750);$f.MinimumSize=New-Object Drawing.Size(850,610)
    $f.StartPosition='CenterScreen';$f.BackColor=[Drawing.Color]::FromArgb(3,12,8);$f.ForeColor=[Drawing.Color]::PaleGreen
    $f.Font=New-Object Drawing.Font('Consolas',11)
    $bar=New-Object Windows.Forms.FlowLayoutPanel
    $bar.Dock='Bottom';$bar.Height=100;$bar.Padding=New-Object Windows.Forms.Padding(12);$bar.WrapContents=$true;$bar.AutoScroll=$true
    $canvas=New-Object Windows.Forms.Panel
    $canvas.Dock='Fill'
    $f.Controls.Add($canvas);$f.Controls.Add($bar)
    $ctx=[pscustomobject]@{Selected='';Data=$null;Previous=$null;Job=$null;Next=[datetime]::MinValue;History=(New-Object 'System.Collections.Generic.List[object]');Tick=0;Error=''}
    $actions=[ordered]@{'AI / CHAT'='ai';'PC DOCTOR'='auto';'WI-FI'='wdoctor';'BOOK STUDIO'='write';'SHORTS'='shorts';'GLOBAL FEED'='global';'TELEMETRY CSV'='capture';'COMMANDS'='palette';'CLOSE'=''}
    foreach($item in $actions.GetEnumerator()){
        $btn=New-Object Windows.Forms.Button
        $btn.Text=$item.Key;$btn.Tag=$item.Value;$btn.AutoSize=$true;$btn.Height=34;$btn.FlatStyle='Flat';$btn.BackColor=[Drawing.Color]::FromArgb(10,40,23);$btn.ForeColor=[Drawing.Color]::PaleGreen
        $btn.Add_Click({param($sender,$event)$ctx.Selected=[string]$sender.Tag;$f.Close()}.GetNewClosure())
        $bar.Controls.Add($btn)
    }
    $lime=[Drawing.Color]::FromArgb(73,255,140)
    $muted=[Drawing.Color]::FromArgb(111,157,126)
    $grid=[Drawing.Color]::FromArgb(24,64,39)
    $font1=New-Object Drawing.Font('Consolas',24,[Drawing.FontStyle]::Bold)
    $font2=New-Object Drawing.Font('Consolas',16,[Drawing.FontStyle]::Bold)
    $font3=New-Object Drawing.Font('Consolas',10)
    $brush=New-Object Drawing.SolidBrush($lime);$dim=New-Object Drawing.SolidBrush($muted)
    $card=New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(8,29,17))
    $pen=New-Object Drawing.Pen($grid,1)
    $seriesPens=@((New-Object Drawing.Pen($lime,2)),(New-Object Drawing.Pen([Drawing.Color]::Cyan,2)),(New-Object Drawing.Pen([Drawing.Color]::Gold,2)))
    $version=$script:version;$count=$script:catalog.Count
    $canvas.Add_Paint({
        param($sender,$e)
        $g=$e.Graphics;$w=$canvas.ClientSize.Width;$h=$canvas.ClientSize.Height
        if($w -lt 100 -or $h -lt 100){return}
        $g.SmoothingMode=[Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $g.Clear([Drawing.Color]::FromArgb(3,12,8))
        for($x=0;$x -lt $w;$x+=30){$g.DrawLine($pen,$x,0,$x,$h)}
        for($y=0;$y -lt $h;$y+=30){$g.DrawLine($pen,0,$y,$w,$y)}
        $g.DrawString('N E X U S  / /  M I S S I O N  C O N T R O L',$font1,$brush,18,16)
        $g.DrawString(('V'+$version+'  |  '+$count+' COMMANDS  |  '+(Get-Date -Format 'HH:mm:ss')),$font3,$dim,20,58)
        $g.DrawString(('LOCAL TELEMETRY  //  '+$(if($ctx.Data){'SAMPLE RECEIVED'}else{'WAITING FOR SAMPLE'})),$font3,$dim,20,78)
        $cw=[int](($w-54)/2);$ch=74
        $d=$ctx.Data
        $vals=@($d.CPU,$d.RAM,$d.GPU,$d.DiskFree,$d.Down,$d.Up)
        $labels=@('CPU LOAD','RAM USED','GPU BUSIEST ENGINE','SYSTEM DISK FREE','ALL ADAPTER RX','ALL ADAPTER TX')
        for($i=0;$i -lt 6;$i++){
            $cx=18+($i%2)*($cw+18);$cy=105+[math]::Floor($i/2)*($ch+10)
            $g.FillRectangle($card,[int]$cx,[int]$cy,$cw,$ch);$g.DrawRectangle($pen,[int]$cx,[int]$cy,$cw,$ch)
            $g.DrawString($labels[$i],$font3,$dim,[single]($cx+10),[single]($cy+8))
            $v=$vals[$i];$line='N/A'
            if($null -ne $v){$line=([math]::Round([double]$v,1)).ToString()+$(if($i -lt 4){' %'}else{' Mb/s'})}
            $g.DrawString($line,$font2,$brush,[single]($cx+10),[single]($cy+29))
            if($i -lt 4 -and $null -ne $v){
                $bw=[int]([math]::Min(100,[math]::Max(0,[double]$v))*($cw-22)/100)
                if($bw -gt 0){$g.FillRectangle($brush,[int]($cx+10),[int]($cy+65),$bw,3)}
            }
        }
        $chartY=365;$chartH=[math]::Max(70,$h-$chartY-30)
        $g.FillRectangle($card,18,$chartY,($w-36),$chartH);$g.DrawRectangle($pen,18,$chartY,($w-36),$chartH)
        $g.DrawString('CPU / GREEN    RAM / CYAN    GPU ENGINE / GOLD',$font3,$dim,30,($chartY+8))
        $keys=@('CPU','RAM','GPU')
        for($k=0;$k -lt 3;$k++){
            for($i=1;$i -lt $ctx.History.Count;$i++){
                $a=$ctx.History[$i-1].($keys[$k]);$b=$ctx.History[$i].($keys[$k])
                if($null -eq $a -or $null -eq $b){continue}
                $x1=30+($w-60)*($i-1)/59;$x2=30+($w-60)*$i/59
                $y1=$chartY+$chartH-10-($chartH-38)*[math]::Min(100,[math]::Max(0,$a))/100
                $y2=$chartY+$chartH-10-($chartH-38)*[math]::Min(100,[math]::Max(0,$b))/100
                $g.DrawLine($seriesPens[$k],[single]$x1,[single]$y1,[single]$x2,[single]$y2)
            }
        }
        $footer=if($ctx.Error){$ctx.Error}else{'GPU engine peak, not total GPU. Network totals include virtual adapters. / Datos reales.'}
        $g.DrawString($footer,$font3,$dim,18,($h-22))
    }.GetNewClosure())
    $source=(Get-Command Get-NexusMissionMetrics -CommandType Function).ScriptBlock.ToString()
    $timer=New-Object Windows.Forms.Timer
    $timer.Interval=180
    $timer.Add_Tick({
        $ctx.Tick++
        try{
            if($ctx.Job -and $ctx.Job.State -in @('Completed','Failed','Stopped')){
                $rows=@(Receive-Job $ctx.Job -ErrorAction SilentlyContinue)
                if($rows.Count){
                    $m=$rows[-1];$down=$null;$up=$null
                    if($ctx.Previous){
                        $sec=([datetime]$m.At-[datetime]$ctx.Previous.At).TotalSeconds
                        if($sec -gt 0){
                            if($null -ne $m.Rx -and $null -ne $ctx.Previous.Rx -and $m.Rx -ge $ctx.Previous.Rx){$down=8*($m.Rx-$ctx.Previous.Rx)/$sec/1e6}
                            if($null -ne $m.Tx -and $null -ne $ctx.Previous.Tx -and $m.Tx -ge $ctx.Previous.Tx){$up=8*($m.Tx-$ctx.Previous.Tx)/$sec/1e6}
                        }
                    }
                    $ctx.Previous=$m
                    $ctx.Data=[pscustomobject]@{CPU=$m.CPU;RAM=$m.RAM;GPU=$m.GPU;DiskFree=$m.DiskFree;Down=$down;Up=$up}
                    if($ctx.History.Count -ge 60){$ctx.History.RemoveAt(0)}
                    $ctx.History.Add($ctx.Data);$ctx.Error=''
                }else{$ctx.Error='Telemetry unavailable / Telemetria no disponible'}
                Remove-Job $ctx.Job -Force -ErrorAction SilentlyContinue;$ctx.Job=$null;$ctx.Next=(Get-Date).AddSeconds(2)
            }
            if(!$ctx.Job -and (Get-Date) -ge $ctx.Next){
                $ctx.Job=Start-Job -ScriptBlock {param($code)& ([scriptblock]::Create($code))} -ArgumentList $source
            }
        }catch{$ctx.Error='Telemetry error / Error de telemetria';$ctx.Next=(Get-Date).AddSeconds(5)}
        $canvas.Invalidate()
    }.GetNewClosure())
    $f.KeyPreview=$true;$f.Add_KeyDown({param($sender,$e)if($e.KeyCode -in @([Windows.Forms.Keys]::Escape,[Windows.Forms.Keys]::F12)){$sender.Close()}})
    try{$timer.Start();[void]$f.ShowDialog()}finally{
        $timer.Stop()
        if($ctx.Job){Stop-Job $ctx.Job -ErrorAction SilentlyContinue;Remove-Job $ctx.Job -Force -ErrorAction SilentlyContinue}
        foreach($o in @($timer,$font1,$font2,$font3,$brush,$dim,$card,$pen)+$seriesPens+@($f)){$o.Dispose()}
    }
    return $ctx.Selected
}
function Show-NexusPalette {
    Add-Type -AssemblyName System.Windows.Forms,System.Drawing
    $f=New-Object Windows.Forms.Form
    $f.Text='NEXUS // COMMAND PALETTE';$f.ClientSize=New-Object Drawing.Size(820,570);$f.MinimumSize=New-Object Drawing.Size(600,380);$f.StartPosition='CenterScreen'
    $f.BackColor=[Drawing.Color]::FromArgb(6,23,13);$f.ForeColor=[Drawing.Color]::PaleGreen;$f.Font=New-Object Drawing.Font('Consolas',11)
    $q=New-Object Windows.Forms.TextBox;$q.Dock='Top'
    $list=New-Object Windows.Forms.ListBox;$list.Dock='Fill';$list.BackColor=$f.BackColor;$list.ForeColor=$f.ForeColor
    $info=New-Object Windows.Forms.Label;$info.Dock='Bottom';$info.Height=65;$info.Text='Search commands; double-click to select. / Busca; doble clic para seleccionar.'
    $f.Controls.Add($list);$f.Controls.Add($q);$f.Controls.Add($info)
    $rows=@($script:catalog|Sort-Object Name)
    $ctx=[pscustomobject]@{Matches=@();Selected=''}
    $refresh={
        $term=$q.Text.Trim()
        $ctx.Matches=@($rows|Where-Object { !$term -or ($_.Name+' '+$_.Category+' '+$_.EN+' '+$_.ES).IndexOf($term,[StringComparison]::OrdinalIgnoreCase) -ge 0 })
        $list.BeginUpdate()
        try{$list.Items.Clear();foreach($r in $ctx.Matches){[void]$list.Items.Add(('{0,-22} {1,-13} {2}' -f $r.Name,$r.Category,$r.ES))}}finally{$list.EndUpdate()}
    }.GetNewClosure()
    $q.Add_TextChanged($refresh)
    $list.Add_SelectedIndexChanged({if($list.SelectedIndex -ge 0){$r=$ctx.Matches[$list.SelectedIndex];$info.Text=$r.EN+[Environment]::NewLine+$r.ES}}.GetNewClosure())
    $list.Add_DoubleClick({if($list.SelectedIndex -ge 0){$ctx.Selected=$ctx.Matches[$list.SelectedIndex].Name;$f.Close()}}.GetNewClosure())
    & $refresh
    $f.KeyPreview=$true
    $f.Add_KeyDown({param($sender,$e)if($e.KeyCode -eq [Windows.Forms.Keys]::F12){$e.Handled=$true;$e.SuppressKeyPress=$true;$ctx.Selected='';$f.Close()}}.GetNewClosure())
    try{[void]$f.ShowDialog()}finally{$f.Dispose()}
    if($ctx.Selected){Paint ('Selected / Elegido: '+$ctx.Selected);if(Confirm-Nexus 'Open selected command? / Abrir comando seleccionado?'){$script:queuedCommand=$ctx.Selected}}
}
function Save-NexusTelemetry {
    $answer=Read-Host 'Number of samples / Numero de muestras (2-30, default 10)'
    if(!$answer){$answer='10'}
    if($answer -notmatch '^\d{1,2}$' -or [int]$answer -lt 2 -or [int]$answer -gt 30){return}
    if(!(Confirm-Nexus 'Capture local CPU RAM GPU disk and network totals to a local CSV? / Guardar telemetria local en CSV?')){return}
    $n=[int]$answer;$rows=New-Object 'System.Collections.Generic.List[object]'
    try{
        for($i=0;$i -lt $n;$i++){
            Write-Progress -Activity 'NEXUS TELEMETRY' -Status ('Sample / Muestra '+($i+1)+'/'+$n) -PercentComplete (100*$i/$n)
            $rows.Add((Get-NexusMissionMetrics))
            if($i -lt $n-1){Start-Sleep -Seconds 2}
        }
        $file=Join-Path (Get-NexusUniverseDir) ('telemetry-'+[guid]::NewGuid().ToString('N')+'.csv')
        $rows.ToArray()|Export-Csv -LiteralPath $file -NoTypeInformation -Encoding UTF8
        Paint ('Saved / Guardado: '+$file)
        $rows.ToArray()|Measure-Object CPU,RAM,GPU,DiskFree -Average -Maximum -Minimum|Format-Table -AutoSize
    }finally{Write-Progress -Activity 'NEXUS TELEMETRY' -Completed}
}
function Show-NexusGpuDetails {
    $n=Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue
    if($n){
        & $n.Source '--query-gpu=name,temperature.gpu,utilization.gpu,memory.used,memory.total,power.draw,clocks.gr,driver_version' '--format=csv'
        if($LASTEXITCODE -eq 0){return}
    }
    Paint 'NVIDIA telemetry not available; showing Windows inventory / Telemetria NVIDIA no disponible; inventario Windows' Yellow
    Get-CimInstance Win32_VideoController|Select-Object Name,DriverVersion,VideoModeDescription|Format-List
}
function Show-NexusStorageMap {
    Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3'|ForEach-Object {
        if($_.Size){[pscustomobject]@{Drive=$_.DeviceID;TotalGB=[math]::Round($_.Size/1GB,1);FreeGB=[math]::Round($_.FreeSpace/1GB,1);Gauge=(Format-NexusGauge 'Used' (100*(1-$_.FreeSpace/$_.Size)) 20)}}
    }|Format-Table -Wrap
}
function Show-NexusStartupReview {
    Paint 'Read-only startup inventory / Inventario de inicio, solo lectura'
    Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue|Select-Object Name,Location|Sort-Object Name|Format-Table -Wrap
    Paint 'No startup entry changed / No se ha modificado ninguna entrada' Gray
}
function Show-NexusReliability {
    $start=(Get-Date).AddDays(-7)
    Get-WinEvent -FilterHashtable @{LogName='System';Level=1,2;StartTime=$start} -MaxEvents 150 -ErrorAction SilentlyContinue|Group-Object ProviderName,Id|Sort-Object Count -Descending|Select-Object -First 15 Count,Name|Format-Table -Wrap
    Paint 'Last 7 days, up to 150 system errors; not proof of hardware failure / Ultimos 7 dias, hasta 150 errores; no prueba de averia fisica.' Gray
}
function Show-NexusAiAsk($question){
    if(!(Get-NexusAiModel)){Show-NexusAiStatus;return}
    if(!$question){$question=Read-Host 'Question / Pregunta'}
    if(!$question -or $question.Length -gt 3000){return}
    Write-Host (Invoke-NexusAiText @(@{role='user';content=$question}) 1000)
}
function Show-NexusAiExplain {
    if(!(Get-NexusAiModel)){Show-NexusAiStatus;return}
    $m=Get-NexusMissionMetrics
    $summary=$m|Select-Object CPU,RAM,GPU,DiskFree|ConvertTo-Json -Compress
    Paint ('Measured local data / Datos locales: '+$summary)
    if(!(Confirm-Nexus 'Ask local AI to explain these resource measurements? / Pedir explicacion a IA local?')){return}
    $question='Explain this single PC resource sample in Spanish for a beginner. Do not invent missing values, temperatures or causes; GPU is busiest engine. Suggest safe read-only next steps; never claim a fault from one sample: '+$summary
    Write-Host (Invoke-NexusAiText @(@{role='user';content=$question}) 1000)
}
function Show-NexusAiStory {
    if(!(Get-NexusAiModel)){Show-NexusAiStatus;return}
    $title=(Read-Host 'Story title / Titulo').Trim()
    if(!$title -or $title.Length -gt 100){return}
    Paint ($script:universeGenres -join ' | ')
    $genre=Read-Host 'Genre / Genero';if($genre -notin $script:universeGenres){$genre='Otros'}
    $idea=Read-Host 'Plot idea / Idea de argumento'
    if(!$idea -or $idea.Length -gt 1000){return}
    $prompt='Write the first complete chapter of an original Spanish story, suitable for all ages. Title: '+$title+'; genre: '+$genre+'; plot: '+$idea
    $body=Invoke-NexusAiText @(@{role='user';content=$prompt}) 1800
    Write-Host $body
    if(Confirm-Nexus 'Save as private draft? / Guardar como borrador privado?'){
        $b=[pscustomobject]@{Id=('B'+[guid]::NewGuid().ToString('N'));Title=$title;Genre=$genre;Kind='book';Body=$body;Date=(Get-Date -Format yyyy-MM-dd);Author='Private local draft';Status='local'}
        Save-NexusBook $b
        Paint ('Book ID / ID libro: '+$b.Id+' | Continue / Continua: aibook '+$b.Id)
    }
}
function Show-NexusFocus {
    $n=Read-Host 'Minutes / Minutos (1-120)'
    if($n -notmatch '^\d{1,3}$' -or [int]$n -lt 1 -or [int]$n -gt 120){return}
    $end=(Get-Date).AddMinutes([int]$n)
    Paint 'Focus timer. Press Q to cancel / Temporizador. Pulsa Q para cancelar.'
    while((Get-Date) -lt $end){
        $left=$end-(Get-Date)
        Write-Progress -Activity 'NEXUS FOCUS' -Status $left.ToString('mm\:ss') -PercentComplete ([math]::Max(0,[math]::Min(100,100*(1-$left.TotalMinutes/[int]$n))))
        if((Console-Ready) -and [Console]::KeyAvailable){$k=[Console]::ReadKey($true).Key;if($k -eq 'F12'){Write-Progress -Activity 'NEXUS FOCUS' -Completed;Request-NexusHome};if($k -eq 'Q'){Write-Progress -Activity 'NEXUS FOCUS' -Completed;return}}
        Start-Sleep -Milliseconds 250
    }
    Write-Progress -Activity 'NEXUS FOCUS' -Completed
    Paint 'Focus complete / Tiempo completado'
    if($script:sound){try{[Console]::Beep(880,120);[Console]::Beep(1175,180)}catch{}}
}


function Show-NexusBookForge {
    if(!(Get-NexusAiModel)){Show-NexusAiStatus;return}
    $title=(Read-Host 'Book title / Titulo del libro').Trim()
    if(!$title -or $title.Length -gt 100){return}
    $premise=Read-Host 'Plot and characters / Argumento y personajes'
    if(!$premise -or $premise.Length -gt 2000){return}
    Paint ($script:universeGenres -join ' | ')
    $genre=Read-Host 'Genre / Genero';if($genre -notin $script:universeGenres){$genre='Otros'}
    $n=Read-Host 'Number of chapters / Numero de capitulos (1-8)'
    if($n -notmatch '^[1-8]$'){return}
    if(!(Confirm-Nexus 'Generate chapters locally, saving each accepted chapter? / Generar capitulos localmente y guardar cada capitulo aceptado?')){return}
    $outline=Invoke-NexusAiText @(@{role='user';content=('Plan an original Spanish book for all ages in '+$n+' chapters. Keep the outline concise, each chapter distinct. Title: '+$title+'; plot: '+$premise)}) 650
    Write-Host $outline
    if(!(Confirm-Nexus 'Use this outline? / Usar este esquema?')){return}
    $book=[pscustomobject]@{Id=('B'+[guid]::NewGuid().ToString('N'));Title=$title;Genre=$genre;Kind='book';Body='';Date=(Get-Date -Format yyyy-MM-dd);Author='Private local draft';Status='local'}
    for($i=1;$i -le [int]$n;$i++){
        Paint ('BOOK FORGE // CAPITULO '+$i+'/'+$n)
        $tail=$book.Body.Substring([math]::Max(0,$book.Body.Length-1400))
        $prompt='Write chapter '+$i+' of '+$n+' in Spanish as original age-appropriate fiction, in coherent prose. Do not repeat earlier chapters. Title: '+$title+'; plot: '+$premise+'; outline: '+$outline+'; previous excerpt: '+$tail
        try{$body=Invoke-NexusAiText @(@{role='user';content=$prompt}) 1200}catch{Paint ('Generation stopped / Generacion detenida: '+$_.Exception.Message) Yellow;break}
        Write-Host $body
        if(!(Confirm-Nexus 'Accept and save this chapter? No stops generation / Aceptar y guardar este capitulo? No detiene la generacion.')){break}
        $book.Body=($book.Body+[Environment]::NewLine+[Environment]::NewLine+'Capitulo '+$i+[Environment]::NewLine+$body).Trim()
        Save-NexusBook $book
        Paint ('Saved / Guardado: '+$book.Id)
    }
    if($book.Body){Paint ('Read / Leer: read '+$book.Id);Paint ('Edit / Editar: bookedit '+$book.Id)}
}
function Show-NexusAiTranscript {
    if(!$script:aiHistory.Count){Paint 'No active conversation / No hay conversacion activa';return}
    if(!(Confirm-Nexus 'Export current chat locally? It may contain private information / Exportar chat localmente? Puede contener informacion privada.')){return}
    $file=Join-Path (Get-NexusUniverseDir) ('chat-'+[guid]::NewGuid().ToString('N')+'.txt')
    $lines=foreach($m in $script:aiHistory){$m.role.ToUpperInvariant()+': '+$m.content+[Environment]::NewLine}
    Set-Content -LiteralPath $file -Value $lines -Encoding UTF8
    Paint ('Saved / Guardado: '+$file)
}
function Show-NexusSessionStats {
    $items=@($script:history|ForEach-Object {($_ -split '\s+',2)[0].ToLowerInvariant()}|Where-Object {$script:lookup.ContainsKey($_)})
    Paint ('Recognized commands this session / Comandos reconocidos en esta sesion: '+$items.Count)
    $items|Group-Object|Sort-Object Count -Descending|Select-Object -First 12 Count,Name|Format-Table -AutoSize
}


function Show-NexusDesktop($initial='home',[switch]$Test){
    Add-Type -AssemblyName System.Windows.Forms,System.Drawing
    $bg=[Drawing.Color]::FromArgb(5,12,10)
    $panelColor=[Drawing.Color]::FromArgb(13,29,23)
    $inputColor=[Drawing.Color]::FromArgb(8,21,16)
    $lime=[Drawing.Color]::FromArgb(76,255,158)
    $soft=[Drawing.Color]::FromArgb(207,239,222)
    $muted=[Drawing.Color]::FromArgb(124,166,145)
    $font=New-Object Drawing.Font('Segoe UI',11)
    $headline=New-Object Drawing.Font('Segoe UI',22,[Drawing.FontStyle]::Bold)
    $mono=New-Object Drawing.Font('Consolas',10)
    $f=New-Object Windows.Forms.Form
    $f.Text='NEXUS // INFINITY WORKSPACE '+$script:version
    $f.ClientSize=New-Object Drawing.Size(1240,780)
    $f.MinimumSize=New-Object Drawing.Size(940,620)
    $f.StartPosition='CenterScreen';$f.BackColor=$bg;$f.ForeColor=$soft;$f.Font=$font
    $f.KeyPreview=$true
    $root=New-Object Windows.Forms.TableLayoutPanel
    $root.Dock='Fill';$root.ColumnCount=2;$root.RowCount=3
    [void]$root.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new([Windows.Forms.SizeType]::Absolute,210))
    [void]$root.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new([Windows.Forms.SizeType]::Percent,100))
    foreach($h in @(90,-1,42)){
        if($h -lt 0){[void]$root.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Percent,100))}
        else{[void]$root.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Absolute,$h))}
    }
    $f.Controls.Add($root)
    $header=New-Object Windows.Forms.Label
    $header.Dock='Fill';$header.Padding=New-Object Windows.Forms.Padding(22,9,10,5);$header.ForeColor=$lime;$header.Font=$headline
    $header.Text='N E X U S  //  I N F I N I T Y'
    $root.Controls.Add($header,0,0);$root.SetColumnSpan($header,2)
    $side=New-Object Windows.Forms.FlowLayoutPanel
    $side.Dock='Fill';$side.FlowDirection='TopDown';$side.WrapContents=$false;$side.AutoScroll=$true;$side.BackColor=$panelColor;$side.Padding=New-Object Windows.Forms.Padding(10)
    $root.Controls.Add($side,0,1)
    $stage=New-Object Windows.Forms.Panel
    $stage.Dock='Fill';$stage.Padding=New-Object Windows.Forms.Padding(16,6,16,10);$stage.BackColor=$bg
    $root.Controls.Add($stage,1,1)
    $footer=New-Object Windows.Forms.Label
    $footer.Dock='Fill';$footer.Padding=New-Object Windows.Forms.Padding(12,6,5,0);$footer.Font=$mono;$footer.ForeColor=$muted
    $root.Controls.Add($footer,0,2);$root.SetColumnSpan($footer,2)
    $ctx=[pscustomobject]@{Page='';Selected='';Pages=@{};Nav=@{};Job=$null;Chat=(New-Object 'System.Collections.Generic.List[object]');Pending='';Reply='';Started=[datetime]::MinValue;Books=@();BookId='';BookDirty=$false;Loading=$false;NotesDirty=$false;Catalog=@();FeedIndex=0;Model='';Ticks=0}
    $ver=$script:version;$count=$script:catalog.Count
    $rows=@($script:catalog|Sort-Object Name)
    $genres=@($script:universeGenres);$allowed=@($script:aiAllowedModels)
    $prefs=$null;$bookRoot='';$notePath=''
    if(!$Test){
        foreach($m in $script:aiHistory){$ctx.Chat.Add($m)}
        $bookRoot=Get-NexusUniverseDir
        $notePath=Join-Path $bookRoot 'workspace-notes.txt'
        $prefs=Get-NexusUniversePrefs
    }
    $makeButton={
        param($name,$width=145)
        $b=New-Object Windows.Forms.Button
        $b.Text=$name;$b.Width=$width;$b.Height=38;$b.FlatStyle='Flat';$b.FlatAppearance.BorderColor=[Drawing.Color]::FromArgb(39,87,61)
        $b.BackColor=$panelColor;$b.ForeColor=$lime;$b.Font=$font;$b.Margin=New-Object Windows.Forms.Padding(4)
        return $b
    }.GetNewClosure()
    $makeLabel={
        param($value)
        $l=New-Object Windows.Forms.Label
        $l.Text=$value;$l.Dock='Fill';$l.ForeColor=$soft;$l.TextAlign='MiddleLeft';$l.AutoEllipsis=$true
        return $l
    }.GetNewClosure()
    $makeText={
        param([bool]$multi=$false)
        $t=New-Object Windows.Forms.TextBox
        $t.Dock='Fill';$t.BackColor=$inputColor;$t.ForeColor=$soft;$t.BorderStyle='FixedSingle'
        if($multi){$t.Multiline=$true;$t.ScrollBars='Vertical';$t.AcceptsReturn=$true;$t.WordWrap=$true}
        return $t
    }.GetNewClosure()
    $makeLayout={
        param($name,$heights)
        $p=New-Object Windows.Forms.TableLayoutPanel
        $p.Dock='Fill';$p.BackColor=$bg;$p.ColumnCount=1;$p.RowCount=$heights.Count
        [void]$p.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new([Windows.Forms.SizeType]::Percent,100))
        foreach($h in $heights){
            if($h -lt 0){[void]$p.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Percent,100))}
            else{[void]$p.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Absolute,$h))}
        }
        $stage.Controls.Add($p);$p.Visible=$false;$ctx.Pages[$name]=$p
        return $p
    }.GetNewClosure()
    $makeBar={
        $p=New-Object Windows.Forms.FlowLayoutPanel
        $p.Dock='Fill';$p.WrapContents=$true;$p.AutoScroll=$true;$p.BackColor=$bg
        return $p
    }.GetNewClosure()
    $go={
        param($key)
        if(!$ctx.Pages.ContainsKey($key)){return}
        foreach($k in $ctx.Pages.Keys){$ctx.Pages[$k].Visible=($k -eq $key)}
        $ctx.Pages[$key].BringToFront()
        foreach($k in $ctx.Nav.Keys){$ctx.Nav[$k].BackColor=if($k -eq $key){[Drawing.Color]::FromArgb(27,65,43)}else{$panelColor}}
        $ctx.Page=$key
    }.GetNewClosure()
    foreach($entry in ([ordered]@{'home'='01  CONTROL CENTER';'chat'='02  NEXUS AI';'books'='03  BOOK STUDIO';'feed'='04  DISCOVER';'tools'='05  COMMAND LAB';'notes'='06  WORKSPACE NOTES'}).GetEnumerator()){
        $btn=& $makeButton $entry.Value 184
        $btn.Tag=$entry.Key;$btn.TextAlign='MiddleLeft';$btn.Height=48
        $btn.Add_Click({param($sender,$event)& $go ([string]$sender.Tag)}.GetNewClosure())
        $side.Controls.Add($btn);$ctx.Nav[$entry.Key]=$btn
    }
    # Branded external links: use fixed destinations and the default browser.
    # In UI tests only, record the destination without launching a browser.
    $externalState=[pscustomobject]@{Last=''}
    $externalTest=[bool]$Test
    $gamesButton=& $makeButton 'IVANGUYS (F10)' 184
    $youtubeButton=& $makeButton 'YOUTUBE (Ctrl+Y)' 184
    $presentationButton=& $makeButton 'CAPACIDADES (Ctrl+P)' 184
    $gamesButton.Tag=Get-NexusExternalUrl 'ivanguys'
    $youtubeButton.Tag=Get-NexusExternalUrl 'youtube'
    $openExternal={
        param($sender,$event)
        $destination=[string]$sender.Tag
        $externalState.Last=$destination
        if(!$externalTest){
            try{Start-Process -FilePath $destination -ErrorAction Stop}
            catch{[void][Windows.Forms.MessageBox]::Show('No se pudo abrir el navegador.','NEXUS')}
        }
    }.GetNewClosure()
    $gamesButton.Add_Click($openExternal)
    $youtubeButton.Add_Click($openExternal)
    $side.Controls.Add($gamesButton);$side.Controls.Add($youtubeButton);$side.Controls.Add($presentationButton)
    $presentationState=[pscustomobject]@{Opened=$false}
    $presentationFn=(Get-Command Show-NexusCapabilities -CommandType Function).ScriptBlock
    $presentationButton.Add_Click({$presentationState.Opened=$true;if(!$externalTest){& $presentationFn}}.GetNewClosure())
    $shortcutFn=(Get-Command Get-NexusPresentationShortcut -CommandType Function).ScriptBlock
    $exitBtn=& $makeButton 'INICIO NEXUS (F12)' 184
    $exitBtn.Add_Click({$ctx.Selected='';$f.Close()}.GetNewClosure());$side.Controls.Add($exitBtn)
    $choose={
        param($name)
        $ctx.Selected=[string]$name
        $f.Close()
        if(!$f.IsDisposed -and $f.Visible){$ctx.Selected=''}
    }.GetNewClosure()
    # HOME
    $homePage=& $makeLayout 'home' @(58,70,72,-1)
    $h=& $makeLabel 'INFINITY WORKSPACE';$h.Font=$headline;$h.ForeColor=$lime;$homePage.Controls.Add($h,0,0)
    $sub=& $makeLabel ('V'+$ver+' / '+$count+' comandos. Centro local de aplicaciones, IA y diagnostico. No es un sistema operativo independiente.')
    $homePage.Controls.Add($sub,0,1)
    $status=& $makeLabel 'Recursos del equipo: pulsa Actualizar para obtener una muestra real.'
    $homePage.Controls.Add($status,0,2)
    $cards=& $makeBar
    $homePage.Controls.Add($cards,0,3)
    foreach($e in ([ordered]@{'MISSION CONTROL'='mission';'PC DOCTOR'='auto';'WI-FI DOCTOR'='wdoctor';'GPU TELEMETRY'='gpuinfo';'BOOK FORGE'='bookforge';'LOCAL AI SETUP'='aisetup';'GLOBAL CATALOG'='global';'MATRIX RAIN'='matrix';'INTEGRITY TEST'='selftest'}).GetEnumerator()){
        $b=& $makeButton $e.Key 188;$b.Height=72;$b.Tag=$e.Value
        $b.Add_Click({param($sender,$event)& $choose ([string]$sender.Tag)}.GetNewClosure())
        $cards.Controls.Add($b)
    }
    $sample=& $makeButton 'ACTUALIZAR RECURSOS' 188;$sample.Height=72;$cards.Controls.Add($sample)
    $metricFn=(Get-Command Get-NexusMissionMetrics -CommandType Function).ScriptBlock
    $sample.Add_Click({
        $sample.Enabled=$false
        try{
            $status.Text='Midiendo...';$status.Refresh()
            $m=& $metricFn
            $status.Text=('CPU: '+$(if($null -eq $m.CPU){'N/A'}else{[math]::Round($m.CPU,1).ToString()+'%'})+'  |  RAM: '+$(if($null -eq $m.RAM){'N/A'}else{[math]::Round($m.RAM,1).ToString()+'%'})+'  |  GPU motor: '+$(if($null -eq $m.GPU){'N/A'}else{[math]::Round($m.GPU,1).ToString()+'%'})+'  |  Disco libre: '+$(if($null -eq $m.DiskFree){'N/A'}else{[math]::Round($m.DiskFree,1).ToString()+'%'}))
        }catch{$status.Text='No se pudo obtener la muestra.'}finally{$sample.Enabled=$true}
    }.GetNewClosure())
    # LOCAL AI: live streamed text, cancellation, no execution of generated commands.
    $chat=& $makeLayout 'chat' @(45,-1,84,54,30)
    $aiHeader=& $makeLabel 'NEXUS AI  /  LOCAL INFERENCE';$aiHeader.Font=$headline;$aiHeader.ForeColor=$lime
    $chat.Controls.Add($aiHeader,0,0)
    $log=New-Object Windows.Forms.RichTextBox
    $log.Dock='Fill';$log.ReadOnly=$true;$log.BackColor=$inputColor;$log.ForeColor=$soft;$log.BorderStyle='FixedSingle';$log.Font=$font;$log.DetectUrls=$false
    $chat.Controls.Add($log,0,1)
    $prompt=& $makeText $true;$prompt.MaxLength=3000
    $chat.Controls.Add($prompt,0,2)
    $chatBar=& $makeBar;$chat.Controls.Add($chatBar,0,3)
    $send=& $makeButton 'ENVIAR' 110;$stop=& $makeButton 'DETENER' 110;$clear=& $makeButton 'BORRAR CHAT' 130;$setup=& $makeButton 'MODELOS' 110;$export=& $makeButton 'EXPORTAR' 110
    $stop.Enabled=$false
    foreach($b in @($send,$stop,$clear,$setup,$export)){$chatBar.Controls.Add($b)}
    $aiStatus=& $makeLabel 'Enter: enviar | Shift+Enter: nueva linea | MODELOS: configurar IA local.'
    $chat.Controls.Add($aiStatus,0,4)
    $append={
        param([string]$txt,[Drawing.Color]$color)
        $log.SelectionStart=$log.TextLength;$log.SelectionLength=0;$log.SelectionColor=$color
        $log.AppendText($txt);$log.SelectionColor=$soft;$log.ScrollToCaret()
    }.GetNewClosure()
    foreach($m in $ctx.Chat){
        $role=if($m.role -eq 'user'){'TU'}else{'NEXUS AI'}
        & $append ($role+' > '+$m.content+[Environment]::NewLine+[Environment]::NewLine) $soft
    }
    $finish={
        param([bool]$ok,[string]$message)
        if($ok -and $ctx.Reply.Trim()){
            $ctx.Chat.Add(@{role='user';content=$ctx.Pending})
            $ctx.Chat.Add(@{role='assistant';content=$ctx.Reply})
            while($ctx.Chat.Count -gt 10){$ctx.Chat.RemoveAt(0)}
        }
        & $append ([Environment]::NewLine+[Environment]::NewLine) $soft
        $ctx.Pending='';$ctx.Reply=''
        $send.Enabled=$true;$stop.Enabled=$false;$clear.Enabled=$true;$setup.Enabled=$true;$export.Enabled=$true
        $aiStatus.Text=$message
    }.GetNewClosure()
    $modelFn=(Get-Command Get-NexusAiModel -CommandType Function).ScriptBlock
    $send.Add_Click({
        if($ctx.Job){return}
        $q=$prompt.Text.Trim()
        if(!$q){return}
        $aiStatus.Text='Buscando modelo local...';$aiStatus.Refresh()
        try{$model=& $modelFn}catch{$model=$null}
        if(!$model -or $model -notin $allowed){$aiStatus.Text='Primera configuracion necesaria. Se abrira el asistente de instalacion.';if([Windows.Forms.MessageBox]::Show('Configurar la IA local gratuita ahora? Se descargara el motor y un modelo con tu permiso.','NEXUS AI','YesNo') -eq 'Yes'){& $choose 'aisetup'};return}
        $ctx.Model=$model;$ctx.Pending=$q;$ctx.Reply='';$ctx.Started=Get-Date
        $msgs=@(@{role='system';content='You are NEXUS AI, a helpful educational and creative assistant for all ages. Reply in the user language. Do not request private data or assist harmful or unauthorized computer activity. Never claim to control the PC. Write original age-appropriate fiction.'})+@($ctx.Chat.ToArray()|Select-Object -Last 8)+@(@{role='user';content=$q})
        $payload=@{model=$model;messages=$msgs;stream=$true;options=@{num_ctx=4096;num_predict=1800};keep_alive='2m'}|ConvertTo-Json -Depth 8 -Compress
        & $append ('TU > '+$q+[Environment]::NewLine+[Environment]::NewLine) $soft
        & $append ('NEXUS AI > ') $lime
        $prompt.Clear();$send.Enabled=$false;$stop.Enabled=$true;$clear.Enabled=$false;$setup.Enabled=$false;$export.Enabled=$false
        try{
            $ctx.Job=Start-Job -ArgumentList $payload -ScriptBlock {
                param($json)
                $res=$null;$reader=$null
                try{
                    $req=[Net.HttpWebRequest]::Create('http://127.0.0.1:11434/api/chat')
                    $req.Method='POST';$req.ContentType='application/json';$req.Proxy=$null;$req.AllowAutoRedirect=$false;$req.Timeout=60000;$req.ReadWriteTimeout=120000
                    $bytes=[Text.Encoding]::UTF8.GetBytes($json);$req.ContentLength=$bytes.Length
                    $st=$req.GetRequestStream();try{$st.Write($bytes,0,$bytes.Length)}finally{$st.Dispose()}
                    $res=$req.GetResponse();$reader=New-Object IO.StreamReader($res.GetResponseStream(),[Text.Encoding]::UTF8)
                    while(!$reader.EndOfStream){
                        $line=$reader.ReadLine()
                        if(!$line){continue}
                        $o=$line|ConvertFrom-Json
                        if($o.error){throw 'Local model error'}
                        if($o.message.content){[pscustomobject]@{Kind='chunk';Text=[string]$o.message.content}}
                        if($o.done){
                            $rate=$null
                            if($o.eval_duration -gt 0){$rate=[math]::Round($o.eval_count/($o.eval_duration/1e9),1)}
                            [pscustomobject]@{Kind='done';Tokens=$o.eval_count;Rate=$rate}
                            return
                        }
                    }
                    throw 'Stream ended early'
                }catch{[pscustomobject]@{Kind='error';Text='Local generation interrupted. Check Ollama and model.'}}
                finally{if($reader){$reader.Dispose()};if($res){$res.Dispose()}}
            }
            $aiStatus.Text=('Generando con '+$model+' ...')
        }catch{& $finish $false 'No se pudo iniciar el proceso de IA.'}
    }.GetNewClosure())
    $prompt.Add_KeyDown({
        param($sender,$event)
        if($event.KeyCode -eq [Windows.Forms.Keys]::Enter -and !$event.Shift){
            $event.SuppressKeyPress=$true;$event.Handled=$true
            if($send.Enabled){$send.PerformClick()}
        }
    }.GetNewClosure())
    $f.Add_Shown({if($ctx.Page -eq 'chat'){[void]$prompt.Focus()}}.GetNewClosure())
    $stop.Add_Click({
        if($ctx.Job){Stop-Job $ctx.Job -ErrorAction SilentlyContinue;Remove-Job $ctx.Job -Force -ErrorAction SilentlyContinue;$ctx.Job=$null}
        & $finish $false 'Generacion detenida. El fragmento no se conserva en el contexto.'
    }.GetNewClosure())
    $clear.Add_Click({$ctx.Chat.Clear();$log.Clear();$aiStatus.Text='Conversacion borrada.'}.GetNewClosure())
    $setup.Add_Click({& $choose 'aisetup'}.GetNewClosure())
    $export.Add_Click({
        if(!$log.Text.Trim() -or !$bookRoot){return}
        if([Windows.Forms.MessageBox]::Show('Guardar la conversacion visible como TXT privado?','NEXUS', 'YesNo') -ne 'Yes'){return}
        try{
            $file=Join-Path $bookRoot ('chat-'+[guid]::NewGuid().ToString('N')+'.txt')
            [IO.File]::WriteAllText($file,$log.Text,[Text.Encoding]::UTF8);$aiStatus.Text='Guardado: '+$file
        }catch{$aiStatus.Text='No se pudo guardar.'}
    }.GetNewClosure())
    # PRIVATE BOOK STUDIO
    $books=& $makeLayout 'books' @(48,50,45,-1,52,32)
    $bh=& $makeLabel 'BOOK STUDIO  /  PRIVATE LIBRARY';$bh.Font=$headline;$bh.ForeColor=$lime;$books.Controls.Add($bh,0,0)
    $bookList=New-Object Windows.Forms.ComboBox
    $bookList.Dock='Fill';$bookList.DropDownStyle='DropDownList';$bookList.BackColor=$inputColor;$bookList.ForeColor=$soft
    $books.Controls.Add($bookList,0,1)
    $title=& $makeText;$title.MaxLength=100;$books.Controls.Add($title,0,2)
    $body=& $makeText $true;$body.MaxLength=200000;$books.Controls.Add($body,0,3)
    $bookBar=& $makeBar;$books.Controls.Add($bookBar,0,4)
    $newBook=& $makeButton 'NUEVO' 95;$saveBook=& $makeButton 'GUARDAR' 110;$loadBook=& $makeButton 'CARGAR' 100;$readBook=& $makeButton 'LEER EN NEXUS' 145;$forge=& $makeButton 'BOOK FORGE' 125
    foreach($b in @($newBook,$saveBook,$loadBook,$readBook,$forge)){$bookBar.Controls.Add($b)}
    $bookStatus=& $makeLabel 'Borradores locales. Selecciona un libro y pulsa Cargar, o crea uno nuevo.'
    $books.Controls.Add($bookStatus,0,5)
    $reloadBooks={
        $ctx.Books=@()
        $bookList.Items.Clear()
        if(!$bookRoot){return}
        foreach($file in @(Get-ChildItem -LiteralPath $bookRoot -Filter 'B*.json' -File -ErrorAction SilentlyContinue)){
            if($file.Name -notmatch '^B[a-f0-9]{32}\.json$' -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
            try{
                $b=Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8|ConvertFrom-Json
                if($b.Id -eq $file.BaseName -and $b.Title -and $b.Body){$ctx.Books+=@($b);[void]$bookList.Items.Add($b.Title+'  /  '+$b.Id)}
            }catch{}
        }
    }.GetNewClosure()
    $discard={
        if(!$ctx.BookDirty){return $true}
        return ([Windows.Forms.MessageBox]::Show('Descartar cambios del libro no guardados?','NEXUS','YesNo') -eq 'Yes')
    }.GetNewClosure()
    $title.Add_TextChanged({if(!$ctx.Loading){$ctx.BookDirty=$true}}.GetNewClosure())
    $body.Add_TextChanged({if(!$ctx.Loading){$ctx.BookDirty=$true};$bookStatus.Text=($body.TextLength.ToString()+' caracteres / max. 200000')}.GetNewClosure())
    $newBook.Add_Click({
        if(!(& $discard)){return}
        $ctx.Loading=$true;$ctx.BookId='';$title.Clear();$body.Clear();$bookList.SelectedIndex=-1;$ctx.Loading=$false;$ctx.BookDirty=$false
        $bookStatus.Text='Nuevo borrador. Introduce titulo y contenido.'
    }.GetNewClosure())
    $loadBook.Add_Click({
        if($bookList.SelectedIndex -lt 0 -or !(& $discard)){return}
        $b=$ctx.Books[$bookList.SelectedIndex];$ctx.Loading=$true;$ctx.BookId=$b.Id;$title.Text=$b.Title;$body.Text=$b.Body;$ctx.Loading=$false;$ctx.BookDirty=$false
        $bookStatus.Text='Cargado: '+$b.Id
    }.GetNewClosure())
    $saveBook.Add_Click({
        if(!$title.Text.Trim() -or !$body.Text.Trim() -or !$bookRoot){$bookStatus.Text='Introduce titulo y contenido.';return}
        try{
            $id=$ctx.BookId
            if(!$id){$id='B'+[guid]::NewGuid().ToString('N')}
            if($id -notmatch '^B[a-f0-9]{32}$'){throw 'Invalid book id'}
            $file=Join-Path $bookRoot ($id+'.json')
            if((Test-Path -LiteralPath $file) -and ((Get-Item -LiteralPath $file).Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid path'}
            $old=$ctx.Books|Where-Object Id -eq $id|Select-Object -First 1
            $kind=if($old){$old.Kind}else{'book'};$genre=if($old){$old.Genre}else{'Otros'}
            if($kind -eq 'short' -and $body.TextLength -gt 1500){$bookStatus.Text='El short admite 1500 caracteres.';return}
            $b=[pscustomobject]@{Id=$id;Title=$title.Text.Trim();Body=$body.Text;Kind=$kind;Genre=$genre;Date=(Get-Date -Format yyyy-MM-dd);Author='Private local draft';Status='local'}
            $b|ConvertTo-Json -Depth 4|Set-Content -LiteralPath $file -Encoding UTF8
            $ctx.BookId=$id;$ctx.BookDirty=$false;& $reloadBooks
            $bookStatus.Text='Guardado: '+$id
        }catch{$bookStatus.Text='No se pudo guardar el borrador.'}
    }.GetNewClosure())
    $readBook.Add_Click({if($ctx.BookId){& $choose ('read '+$ctx.BookId)}else{$bookStatus.Text='Guarda el borrador primero.'}}.GetNewClosure())
    $forge.Add_Click({& $choose 'bookforge'}.GetNewClosure())
    if(!$Test){& $reloadBooks}
    # SHARED EDITORIAL FEED (explicitly read-only, cached from GitHub)
    $feed=& $makeLayout 'feed' @(48,54,48,-1,100,35)
    $fh=& $makeLabel 'DISCOVER  /  EDITORIAL + PRIVADO';$fh.Font=$headline;$fh.ForeColor=$lime;$feed.Controls.Add($fh,0,0)
    $feedBar=& $makeBar;$feed.Controls.Add($feedBar,0,1)
    $refreshFeed=& $makeButton 'CARGAR CATALOGO' 180;$filterFeed=New-Object Windows.Forms.ComboBox;$filterFeed.Width=180;$filterFeed.DropDownStyle='DropDownList'
    foreach($item in @('Todo','Shorts','Libros','PDF','Videos')){[void]$filterFeed.Items.Add($item)};$filterFeed.SelectedIndex=0
    $feedBar.Controls.Add($refreshFeed);$feedBar.Controls.Add($filterFeed)
    $feedTitle=& $makeLabel 'No se ha cargado el catalogo.';$feedTitle.ForeColor=$lime;$feedTitle.Font=$headline;$feed.Controls.Add($feedTitle,0,2)
    $feedText=& $makeText $true;$feedText.ReadOnly=$true;$feed.Controls.Add($feedText,0,3)
    $feedNav=& $makeBar;$feed.Controls.Add($feedNav,0,4)
    $prev=& $makeButton 'ANTERIOR' 110;$next=& $makeButton 'SIGUIENTE' 110;$like=& $makeButton 'ME GUSTA' 120;$fav=& $makeButton 'FAVORITO' 120
    $uploadBtn=& $makeButton 'SUBIR / CREAR' 145;$openMediaBtn=& $makeButton 'ABRIR ARCHIVO' 145
    foreach($b in @($prev,$next,$like,$fav,$uploadBtn,$openMediaBtn)){$feedNav.Controls.Add($b)}
    $uploadBtn.Add_Click({& $choose 'upload'}.GetNewClosure())
    $feedStatus=& $makeLabel 'Catalogo editorial y biblioteca privada. Publicacion global no disponible.'
    $feed.Controls.Add($feedStatus,0,5)
    $feedState=[pscustomobject]@{All=@();Items=@();Index=0;Prefs=$prefs}
    $openMediaBtn.Add_Click({if($feedState.Items.Count){$p=$feedState.Items[$feedState.Index];if($p.Id -match '^M[a-f0-9]{32}$'){& $choose ('mediaopen '+$p.Id)}else{& $choose ('read '+$p.Id)}}}.GetNewClosure())
    $renderFeed={
        if(!$feedState.Items.Count){$feedTitle.Text='Sin resultados';$feedText.Clear();$prev.Enabled=$false;$next.Enabled=$false;$like.Enabled=$false;$fav.Enabled=$false;return}
        $p=$feedState.Items[$feedState.Index]
        $feedTitle.Text=$p.Title;$feedText.Text=$p.Body
        $feedStatus.Text=($p.Id+' / '+$p.Genre+' / '+$p.Date+' / '+($feedState.Index+1)+' de '+$feedState.Items.Count+$(if($p.Status -eq 'local-only'){' / PRIVADO'}else{' / EDITORIAL'}))
        $prev.Enabled=$feedState.Index -gt 0;$next.Enabled=$feedState.Index -lt $feedState.Items.Count-1
        $like.Enabled=($p.Id -match '^N\d{4,8}$');$fav.Enabled=$like.Enabled
        $like.Text=if($p.Id -in @($feedState.Prefs.Likes)){'QUITAR LIKE'}else{'ME GUSTA'}
        $fav.Text=if($p.Id -in @($feedState.Prefs.Saved)){'QUITAR FAVORITO'}else{'FAVORITO'}
    }.GetNewClosure()
    $rebuildFeed={
        $subset=@($feedState.All)
        if($filterFeed.SelectedIndex -eq 1){$subset=@($subset|Where-Object Kind -eq 'short')}
        if($filterFeed.SelectedIndex -eq 2){$subset=@($subset|Where-Object Kind -eq 'book')}
        if($filterFeed.SelectedIndex -eq 3){$subset=@($subset|Where-Object Kind -eq 'pdf')}
        if($filterFeed.SelectedIndex -eq 4){$subset=@($subset|Where-Object Kind -eq 'video')}
        $feedState.Items=$subset;$feedState.Index=0;& $renderFeed
    }.GetNewClosure()
    $getCatalog=(Get-Command Get-NexusMediaFeed -CommandType Function).ScriptBlock
    $rank=(Get-Command Get-NexusRankedFeed -CommandType Function).ScriptBlock
    $savePrefs=(Get-Command Save-NexusUniversePrefs -CommandType Function).ScriptBlock
    $refreshFeed.Add_Click({
        $refreshFeed.Enabled=$false;$feedTitle.Text='Cargando...';$feedTitle.Refresh()
        try{$feedState.All=@(& $rank @(& $getCatalog) $feedState.Prefs);& $rebuildFeed}catch{$feedTitle.Text='Catalogo no disponible.'}
        finally{$refreshFeed.Enabled=$true}
    }.GetNewClosure())
    $filterFeed.Add_SelectedIndexChanged($rebuildFeed)
    $prev.Add_Click({if($feedState.Index -gt 0){$feedState.Index--;& $renderFeed}}.GetNewClosure())
    $next.Add_Click({if($feedState.Index -lt $feedState.Items.Count-1){$feedState.Index++;& $renderFeed}}.GetNewClosure())
    $react={
        param($k)
        if(!$feedState.Items.Count -or !$feedState.Prefs){return}
        $id=$feedState.Items[$feedState.Index].Id
        $old=@($feedState.Prefs.$k)
        if($id -in $old){$feedState.Prefs.$k=@($old|Where-Object {$_ -ne $id})}else{$feedState.Prefs.$k=@($old+$id)}
        try{& $savePrefs $feedState.Prefs;& $renderFeed}catch{$feedState.Prefs.$k=$old;$feedStatus.Text='No se pudo guardar la preferencia.'}
    }.GetNewClosure()
    $like.Add_Click({& $react 'Likes'}.GetNewClosure());$fav.Add_Click({& $react 'Saved'}.GetNewClosure())
    & $renderFeed
    # COMMAND LAB: filter existing full catalog, no arbitrary code evaluation.
    $toolsPage=& $makeLayout 'tools' @(48,46,-1,62,54)
    $th=& $makeLabel 'COMMAND LAB  /  BUSCADOR';$th.Font=$headline;$th.ForeColor=$lime;$toolsPage.Controls.Add($th,0,0)
    $search=& $makeText;$toolsPage.Controls.Add($search,0,1)
    $list=New-Object Windows.Forms.ListBox
    $list.Dock='Fill';$list.BackColor=$inputColor;$list.ForeColor=$soft;$list.Font=$mono;$toolsPage.Controls.Add($list,0,2)
    $detail=& $makeLabel 'Busca por nombre, categoria o descripcion.'
    $toolsPage.Controls.Add($detail,0,3)
    $toolBar=& $makeBar;$toolsPage.Controls.Add($toolBar,0,4)
    $launch=& $makeButton 'ABRIR COMANDO' 190;$toolBar.Controls.Add($launch)
    $toolState=[pscustomobject]@{Matches=@()}
    $filter={
        $q=$search.Text.Trim()
        $toolState.Matches=@($rows|Where-Object {!$q -or ($_.Name+' '+$_.Category+' '+$_.EN+' '+$_.ES).IndexOf($q,[StringComparison]::OrdinalIgnoreCase) -ge 0})
        $list.BeginUpdate();try{$list.Items.Clear();foreach($r in $toolState.Matches){[void]$list.Items.Add(('{0,-24} {1,-16} {2}' -f $r.Name,$r.Category,$r.ES))}}finally{$list.EndUpdate()}
        $detail.Text=$toolState.Matches.Count.ToString()+' resultados'
    }.GetNewClosure()
    $search.Add_TextChanged($filter)
    $list.Add_SelectedIndexChanged({if($list.SelectedIndex -ge 0){$detail.Text=$toolState.Matches[$list.SelectedIndex].ES+[Environment]::NewLine+$toolState.Matches[$list.SelectedIndex].EN}}.GetNewClosure())
    $launchTool={
        if($list.SelectedIndex -ge 0){
            $name=$toolState.Matches[$list.SelectedIndex].Name
            if([Windows.Forms.MessageBox]::Show(('Abrir '+$name+' en la terminal?'),'NEXUS','YesNo') -eq 'Yes'){& $choose $name}
        }
    }.GetNewClosure()
    $launch.Add_Click($launchTool);$list.Add_DoubleClick($launchTool);& $filter
    # WORKSPACE NOTES: local scratchpad, explicit save.
    $notes=& $makeLayout 'notes' @(48,-1,55,34)
    $nh=& $makeLabel 'WORKSPACE  /  NOTAS PRIVADAS';$nh.Font=$headline;$nh.ForeColor=$lime;$notes.Controls.Add($nh,0,0)
    $note=& $makeText $true;$note.MaxLength=100000;$notes.Controls.Add($note,0,1)
    if($notePath -and (Test-Path -LiteralPath $notePath -PathType Leaf)){try{if(!((Get-Item -LiteralPath $notePath).Attributes -band [IO.FileAttributes]::ReparsePoint)){$note.Text=Get-Content -LiteralPath $notePath -Raw -Encoding UTF8}}catch{}}
    $noteBar=& $makeBar;$notes.Controls.Add($noteBar,0,2)
    $noteSave=& $makeButton 'GUARDAR NOTAS' 170;$noteBar.Controls.Add($noteSave)
    $noteStatus=& $makeLabel 'Solo en este equipo. Guardado manual.';$notes.Controls.Add($noteStatus,0,3)
    $note.Add_TextChanged({$ctx.NotesDirty=$true;$noteStatus.Text='Cambios sin guardar.'}.GetNewClosure())
    $noteSave.Add_Click({
        if(!$notePath){return}
        try{
            if((Test-Path -LiteralPath $notePath) -and ((Get-Item -LiteralPath $notePath).Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid notes path'}
            [IO.File]::WriteAllText($notePath,$note.Text,[Text.Encoding]::UTF8);$ctx.NotesDirty=$false;$noteStatus.Text='Notas guardadas localmente.'
        }catch{$noteStatus.Text='No se pudo guardar.'}
    }.GetNewClosure())
    # One UI timer: only reads results of the local AI job and updates a clock.
    $timer=New-Object Windows.Forms.Timer;$timer.Interval=120
    $timer.Add_Tick({
        $ctx.Ticks++
        if($ctx.Ticks%8 -eq 0){$footer.Text=('NEXUS '+$ver+'   /   '+$count+' COMMANDS   /   '+(Get-Date -Format 'HH:mm:ss')+'   /   LOCAL WORKSPACE   /   ESC: TERMINAL')}
        if(!$ctx.Job){return}
        try{
            $done=$false;$ok=$false;$msg=''
            foreach($part in @(Receive-Job $ctx.Job -ErrorAction SilentlyContinue)){
                if($part.Kind -eq 'chunk'){
                    $t=[string]$part.Text
                    if($ctx.Reply.Length+$t.Length -le 40000){$ctx.Reply+=$t;& $append $t $soft}
                }elseif($part.Kind -eq 'done'){
                    $done=$true;$ok=$true;$msg='Generacion completada'
                    if($null -ne $part.Tokens){$msg+=' | '+$part.Tokens+' tokens'}
                    if($null -ne $part.Rate){$msg+=' | '+$part.Rate+' tokens/s'}
                }elseif($part.Kind -eq 'error'){$done=$true;$msg=[string]$part.Text}
            }
            if($done -or $ctx.Job.State -in @('Completed','Failed','Stopped')){
                Remove-Job $ctx.Job -Force -ErrorAction SilentlyContinue;$ctx.Job=$null
                if(!$msg){$msg='Generacion interrumpida.'}
                & $finish $ok $msg
            }elseif(((Get-Date)-$ctx.Started).TotalSeconds -gt 300){
                Stop-Job $ctx.Job -ErrorAction SilentlyContinue;Remove-Job $ctx.Job -Force -ErrorAction SilentlyContinue;$ctx.Job=$null
                & $finish $false 'Tiempo limite local alcanzado.'
            }
        }catch{
            if($ctx.Job){Stop-Job $ctx.Job -ErrorAction SilentlyContinue;Remove-Job $ctx.Job -Force -ErrorAction SilentlyContinue;$ctx.Job=$null}
            & $finish $false 'Error de generacion local.'
        }
    }.GetNewClosure())
    $f.Add_FormClosing({
        param($sender,$event)
        if(($ctx.BookDirty -or $ctx.NotesDirty) -and [Windows.Forms.MessageBox]::Show('Hay cambios locales sin guardar. Salir sin guardarlos?','NEXUS','YesNo') -ne 'Yes'){
            $event.Cancel=$true;$ctx.Selected='';return
        }
        if($ctx.Job -and [Windows.Forms.MessageBox]::Show('Detener la generacion y salir?','NEXUS','YesNo') -ne 'Yes'){$event.Cancel=$true;$ctx.Selected=''}
    }.GetNewClosure())
    $f.Add_KeyDown({
        param($sender,$e)
        $shortcut=& $shortcutFn $e.KeyCode $e.Control $e.Shift $e.Alt
        if($shortcut){$e.Handled=$true;$e.SuppressKeyPress=$true;if($shortcut -eq 'youtube'){$youtubeButton.PerformClick()}else{$presentationButton.PerformClick()};return}
        switch($e.KeyCode){
            'F10' {$e.Handled=$true;$e.SuppressKeyPress=$true;$gamesButton.PerformClick()}
            'Escape' {$e.Handled=$true;$e.SuppressKeyPress=$true;$ctx.Selected='';$f.Close()}
            'F12' {$e.Handled=$true;$e.SuppressKeyPress=$true;$ctx.Selected='';$f.Close()}
        }
    }.GetNewClosure())
    if(!$ctx.Pages.ContainsKey($initial)){$initial='home'}
    & $go $initial
    $footer.Text=('NEXUS '+$ver+' / '+$count+' COMMANDS / LOCAL WORKSPACE')
    try{
        if($Test){
            $f.CreateControl()
            foreach($p in $ctx.Pages.Values){$p.CreateControl();$p.PerformLayout()}
            if($ctx.Pages.Count -ne 6 -or $ctx.Nav.Count -ne 6 -or $toolState.Matches.Count -ne $count){throw 'Workspace UI construction failed'}
            $f.Show();[Windows.Forms.Application]::DoEvents()
            $gamesButton.PerformClick()
            if($externalState.Last -ne (Get-NexusExternalUrl 'ivanguys')){throw 'IVANGUYS button failed'}
            $youtubeButton.PerformClick()
            if($externalState.Last -ne (Get-NexusExternalUrl 'youtube')){throw 'YouTube button failed'}
            $presentationButton.PerformClick()
            if(!$presentationState.Opened){throw 'Presentation button failed'}
            $f.Hide()
            Write-Host '[OK] Infinity workspace constructed: six pages, full catalog, external links and presentation button verified'
        }else{
            $timer.Start();[void]$f.ShowDialog()
            $script:aiHistory.Clear();foreach($m in $ctx.Chat){$script:aiHistory.Add($m)}
            if($ctx.Selected){$script:queuedCommand=$ctx.Selected}
        }
    }finally{
        $timer.Stop()
        if($ctx.Job){Stop-Job $ctx.Job -ErrorAction SilentlyContinue;Remove-Job $ctx.Job -Force -ErrorAction SilentlyContinue}
        $timer.Dispose();$f.Dispose();$font.Dispose();$headline.Dispose();$mono.Dispose()
    }
}


function Get-NexusAssetLimit($ext){
    switch(([string]$ext).ToLowerInvariant()){
        '.mp4'{return [long]5000000000}
        '.pdf'{return [long]100000000}
        '.txt'{return [long]800000}
        default{return [long]0}
    }
}
function Get-NexusMediaRoot {
    $root=Join-Path (Get-NexusUniverseDir) 'Media'
    [void](New-Item -ItemType Directory -Path $root -Force)
    if((Get-Item -LiteralPath $root).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Invalid media directory'}
    return $root
}
function Test-NexusMediaHeader($path,$ext){
    $fs=[IO.File]::OpenRead($path)
    try{
        $b=New-Object byte[] 16;$n=$fs.Read($b,0,$b.Length)
        if($ext -eq '.pdf'){return ($n -ge 5 -and [Text.Encoding]::ASCII.GetString($b,0,5) -eq '%PDF-')}
        if($ext -eq '.mp4'){return ($n -ge 12 -and [Text.Encoding]::ASCII.GetString($b,4,4) -eq 'ftyp')}
        return ($ext -eq '.txt' -and $n -gt 0)
    }finally{$fs.Dispose()}
}
function Copy-NexusMedia($source,$dest,[long]$length,[scriptblock]$progress){
    $inFile=$null;$outFile=$null;$sha=[Security.Cryptography.SHA256]::Create()
    try{
        $inFile=[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if($inFile.Length -ne $length){throw 'Archivo modificado'}
        $outFile=[IO.File]::Open($dest,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
        $buf=New-Object byte[] (4MB);$total=[long]0
        while(($n=$inFile.Read($buf,0,$buf.Length)) -gt 0){
            $total+=$n;if($total -gt $length){throw 'Archivo modificado durante la copia'}
            $outFile.Write($buf,0,$n);[void]$sha.TransformBlock($buf,0,$n,$buf,0)
            if($progress){& $progress $total $length}
        }
        if($total -ne $length){throw 'Copia incompleta'}
        [void]$sha.TransformFinalBlock([byte[]]@(),0,0)
        $outFile.Flush()
        return ([BitConverter]::ToString($sha.Hash).Replace('-','').ToLowerInvariant())
    }finally{
        if($inFile){$inFile.Dispose()};if($outFile){$outFile.Dispose()};$sha.Dispose()
    }
}
function Get-NexusMediaItems {
    $root=Get-NexusMediaRoot
    foreach($f in @(Get-ChildItem -LiteralPath $root -File -Filter 'M*.json' -ErrorAction SilentlyContinue)){
        if($f.Name -notmatch '^M[a-f0-9]{32}\.json$' -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){continue}
        try{
            $p=Get-Content -LiteralPath $f.FullName -Raw -Encoding UTF8|ConvertFrom-Json
            if($p.Id -ne $f.BaseName -or $p.Extension -notin @('.pdf','.mp4') -or !$p.Title){continue}
            $file=Join-Path $root ($p.Id+$p.Extension)
            if(!(Test-Path -LiteralPath $file -PathType Leaf)){continue}
            $i=Get-Item -LiteralPath $file
            if(($i.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $i.Length -ne [long]$p.Bytes){continue}
            [pscustomobject]@{Id=$p.Id;Title=$p.Title;Genre=$p.Genre;Kind=$(if($p.Extension -eq '.mp4'){'video'}else{'pdf'});Date=$p.Date;Body=$p.Body;Author='Biblioteca privada de este equipo';Extension=$p.Extension;Bytes=[long]$p.Bytes;SHA256=$p.SHA256;Path=$file;Status='local-only'}
        }catch{}
    }
}
function Import-NexusMedia($file,$title,$genre,$body,$kind,[scriptblock]$progress){
    if(!$title.Trim() -or $title.Length -gt 100){throw 'Introduce un titulo de 1 a 100 caracteres'}
    if($genre -notin $script:universeGenres){$genre='Otros'}
    if($file){
        $i=Get-Item -LiteralPath $file -ErrorAction Stop
        if($i.PSIsContainer -or ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $i.FullName.StartsWith('\\')){throw 'Selecciona un archivo local normal'}
        $ext=$i.Extension.ToLowerInvariant();$limit=Get-NexusAssetLimit $ext
        if(!$limit -or $i.Length -lt 1 -or $i.Length -gt $limit){throw 'Formato o tamano no permitido'}
        if(!(Test-NexusMediaHeader $i.FullName $ext)){throw 'Cabecera incompatible'}
        if($ext -eq '.txt'){$body=[IO.File]::ReadAllText($i.FullName,[Text.UTF8Encoding]::new($false,$true))}
        else{
            if($body.Length -gt 1500){throw 'Descripcion: maximo 1500 caracteres'}
            $root=Get-NexusMediaRoot;$drive=[IO.DriveInfo]::new([IO.Path]::GetPathRoot($root))
            if($drive.AvailableFreeSpace -lt ($i.Length+100MB)){throw 'Espacio insuficiente para conservar la copia'}
            $id='M'+[guid]::NewGuid().ToString('N');$tmp=Join-Path $root ($id+'.part');$dest=Join-Path $root ($id+$ext);$meta=Join-Path $root ($id+'.json')
            try{
                $hash=Copy-NexusMedia $i.FullName $tmp $i.Length $progress
                [IO.File]::Move($tmp,$dest)
                $p=[pscustomobject]@{Id=$id;Title=$title;Genre=$genre;Extension=$ext;Body=$body;Date=(Get-Date -Format yyyy-MM-dd);Bytes=[long]$i.Length;SHA256=$hash;Status='local-only'}
                $p|ConvertTo-Json -Depth 3|Set-Content -LiteralPath $meta -Encoding UTF8
                return $p
            }catch{
                foreach($p in @($tmp,$dest,$meta)){if(Test-Path -LiteralPath $p -PathType Leaf){Remove-Item -LiteralPath $p -ErrorAction SilentlyContinue}}
                throw
            }
        }
    }
    if($kind -notin @('short','book')){$kind='book'}
    if(!$body.Trim() -or $body.Length -gt 200000 -or ($kind -eq 'short' -and $body.Length -gt 1500)){throw 'Texto vacio o demasiado largo (short 1500; libro 200000)'}
    $p=[pscustomobject]@{Id=('B'+[guid]::NewGuid().ToString('N'));Title=$title;Genre=$genre;Kind=$kind;Body=$body;Date=(Get-Date -Format yyyy-MM-dd);Author='Private local draft';Status='local'}
    Save-NexusBook $p
    return $p
}
function Get-NexusMediaFeed {
    $all=@(Get-NexusGlobalCatalog)
    $all+=@(Get-NexusCloudFeed)
    $all+=@(Get-NexusMediaItems)
    $all+=@(Get-NexusLocalBooks|ForEach-Object {[pscustomobject]@{Id=$_.Id;Title=$_.Title;Kind=$_.Kind;Genre=$_.Genre;Date=$_.Date;Body=$_.Body;Author='Biblioteca privada de este equipo';Status='local-only'}})
    return $all
}
function Show-NexusUploadCenter([switch]$Test){
    Add-Type -AssemblyName System.Windows.Forms,System.Drawing
    $f=New-Object Windows.Forms.Form
    $f.Text='NEXUS // CREATE & UPLOAD';$f.ClientSize=New-Object Drawing.Size(720,580);$f.MinimumSize=New-Object Drawing.Size(620,520);$f.StartPosition='CenterScreen'
    $f.BackColor=[Drawing.Color]::FromArgb(5,20,12);$f.ForeColor=[Drawing.Color]::PaleGreen;$f.Font=New-Object Drawing.Font('Segoe UI',11)
    $root=New-Object Windows.Forms.TableLayoutPanel;$root.Dock='Fill';$root.ColumnCount=1;$root.RowCount=10;$root.Padding=New-Object Windows.Forms.Padding(16)
    [void]$root.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new([Windows.Forms.SizeType]::Percent,100))
    foreach($h in @(45,32,44,28,38,28,38,-1,50,45)){
        if($h -lt 0){[void]$root.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Percent,100))}
        else{[void]$root.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Absolute,$h))}
    }
    $f.Controls.Add($root)
    $lab=New-Object Windows.Forms.Label;$lab.Dock='Fill';$lab.Text='CREAR PUBLICACION / MEDIA STUDIO';$lab.Font=New-Object Drawing.Font('Segoe UI',18,[Drawing.FontStyle]::Bold);$root.Controls.Add($lab,0,0)
    $notice=New-Object Windows.Forms.Label;$notice.Dock='Fill';$notice.Text='ONLINE: textos y archivos hasta 25 MB; originales locales hasta 5 GB.';$root.Controls.Add($notice,0,1)
    $choose=New-Object Windows.Forms.Button;$choose.Dock='Fill';$choose.Text='SELECCIONAR ARCHIVO (.txt, .pdf, .mp4)';$root.Controls.Add($choose,0,2)
    $fileInfo=New-Object Windows.Forms.Label;$fileInfo.Dock='Fill';$fileInfo.Text='Sin archivo: escribe texto directamente.';$fileInfo.AutoEllipsis=$true;$root.Controls.Add($fileInfo,0,3)
    $title=New-Object Windows.Forms.TextBox;$title.Dock='Fill';$title.MaxLength=100;$root.Controls.Add($title,0,4)
    $label=New-Object Windows.Forms.Label;$label.Dock='Fill';$label.Text='Titulo arriba / Genero y tipo de texto abajo';$root.Controls.Add($label,0,5)
    $options=New-Object Windows.Forms.FlowLayoutPanel;$options.Dock='Fill';$options.WrapContents=$false;$root.Controls.Add($options,0,6)
    $genre=New-Object Windows.Forms.ComboBox;$genre.Width=190;$genre.DropDownStyle='DropDownList'
    foreach($g in $script:universeGenres){[void]$genre.Items.Add($g)};$genre.SelectedIndex=0;$options.Controls.Add($genre)
    $kind=New-Object Windows.Forms.ComboBox;$kind.Width=160;$kind.DropDownStyle='DropDownList'
    foreach($k in @('Short / texto','Libro / texto largo')){[void]$kind.Items.Add($k)};$kind.SelectedIndex=0;$options.Controls.Add($kind)
    $body=New-Object Windows.Forms.TextBox;$body.Dock='Fill';$body.Multiline=$true;$body.ScrollBars='Vertical';$body.MaxLength=200000;$root.Controls.Add($body,0,7)
    $actions=New-Object Windows.Forms.FlowLayoutPanel;$actions.Dock='Fill';$root.Controls.Add($actions,0,8)
    $save=New-Object Windows.Forms.Button;$save.Width=170;$save.Height=40;$save.Text='GUARDAR BORRADOR';$actions.Controls.Add($save)
    $pub=New-Object Windows.Forms.Button;$pub.Width=140;$pub.Height=40;$pub.Text='PUBLICAR ONLINE';$pub.Enabled=$true;$pub.FlatStyle='Flat';$pub.BackColor=[Drawing.Color]::FromArgb(45,235,135);$pub.ForeColor=[Drawing.Color]::FromArgb(4,20,10);$pub.Font=New-Object Drawing.Font('Segoe UI',10,[Drawing.FontStyle]::Bold);$actions.Controls.Add($pub)
    $clear=New-Object Windows.Forms.Button;$clear.Width=100;$clear.Height=40;$clear.Text='QUITAR ARCHIVO';$actions.Controls.Add($clear)
    $back=New-Object Windows.Forms.Button;$back.Width=115;$back.Height=40;$back.Text='INICIO (F12)';$actions.Controls.Add($back)
    $status=New-Object Windows.Forms.Label;$status.Dock='Fill';$status.Text='MP4: 5 GB | PDF: 100 MB | TXT: 800 KB';$root.Controls.Add($status,0,9)
    foreach($t in @($title,$body)){$t.BackColor=[Drawing.Color]::FromArgb(10,32,18);$t.ForeColor=[Drawing.Color]::White}
    $ctx=[pscustomobject]@{File='';Busy=$false;Cancel=$false}
    $limitFn=(Get-Command Get-NexusAssetLimit -CommandType Function).ScriptBlock
    $choose.Add_Click({
        $dialog=New-Object Windows.Forms.OpenFileDialog
        $dialog.Filter='Contenido compatible|*.txt;*.pdf;*.mp4|Texto TXT|*.txt|Documento PDF|*.pdf|Video MP4|*.mp4'
        $dialog.CheckFileExists=$true;$dialog.Multiselect=$false
        try{
            if($dialog.ShowDialog() -ne [Windows.Forms.DialogResult]::OK){return}
            $i=Get-Item -LiteralPath $dialog.FileName
            $limit=& $limitFn $i.Extension
            if(!$limit -or $i.Length -lt 1 -or $i.Length -gt $limit){$status.Text='Archivo fuera del limite permitido.';return}
            $ctx.File=$i.FullName;$fileInfo.Text=$i.Name+' / '+$i.Length.ToString('N0')+' bytes'
            if(!$title.Text.Trim()){$title.Text=$i.BaseName.Substring(0,[math]::Min(100,$i.BaseName.Length))}
            if($i.Extension -eq '.txt'){$kind.SelectedIndex=1}
            $status.Text='Archivo seleccionado. Puedes pulsar PUBLICAR ONLINE directamente.'
        }catch{$status.Text='No se pudo seleccionar el archivo.'}finally{$dialog.Dispose()}
    }.GetNewClosure())
    $clear.Add_Click({$ctx.File='';$fileInfo.Text='Sin archivo: escribe texto directamente.';$status.Text='MP4: 5 GB | PDF: 100 MB | TXT: 800 KB'}.GetNewClosure())
    $back.Add_Click({if($ctx.Busy){$ctx.Cancel=$true}else{$f.Close()}}.GetNewClosure())
    $submit={
        param([bool]$online)
        if($ctx.Busy){return}
        if(!$title.Text.Trim()){$status.Text='Escribe un titulo.';return}
        if(!$ctx.File -and !$body.Text.Trim()){$status.Text='Escribe texto o selecciona un archivo.';return}
        if($ctx.File){
            try{
                $item=Get-Item -LiteralPath $ctx.File -ErrorAction Stop
                if($online -and $item.Extension -ne '.txt' -and $item.Length -gt 25000000){$status.Text='Limite ONLINE gratuito: 25 MB. Guarda el original localmente.';return}
            }catch{$status.Text='No se encuentra el archivo seleccionado.';return}
        }
        $k=if($kind.SelectedIndex -eq 0){'short'}else{'book'}
        if(!$ctx.File -and $k -eq 'short' -and $body.TextLength -gt 1500){$status.Text='Selecciona Libro para textos largos (short: 1500 caracteres).';return}
        $f.Tag=[pscustomobject]@{Online=$online;File=$ctx.File;Title=$title.Text.Trim();Genre=[string]$genre.SelectedItem;Body=$body.Text;Kind=$k}
        $f.Close()
    }.GetNewClosure()
    $pub.Add_Click({& $submit $true}.GetNewClosure())
    $save.Add_Click({& $submit $false}.GetNewClosure())
    $f.KeyPreview=$true;$f.Add_KeyDown({param($sender,$event)if($event.KeyCode -eq [Windows.Forms.Keys]::F12){$event.Handled=$true;if($ctx.Busy){$ctx.Cancel=$true}else{$f.Close()}}}.GetNewClosure())
    $f.Add_FormClosing({param($sender,$event)if($ctx.Busy){$ctx.Cancel=$true;$event.Cancel=$true}}.GetNewClosure())
    if($Test){
        try{
            if(!$pub.Enabled){throw 'Publish button disabled before draft'}
            $title.Text='Test title';$body.Text='Test body'
            $f.Show();[Windows.Forms.Application]::DoEvents()
            $pub.PerformClick()
            if(!$f.Tag -or !$f.Tag.Online -or $f.Tag.Title -ne 'Test title'){throw 'Direct online click failed'}
            Write-Host '[PASS] Media Studio direct online button (no draft or network)'
        }finally{$f.Dispose()}
        return
    }
    $selection=$null
    try{[void]$f.ShowDialog();$selection=$f.Tag}finally{$f.Dispose()}
    if(!$selection){return}
    if(!$selection.Online -and !(Confirm-Nexus 'Guardar solo un borrador privado?')){return}
    try{
        $p=Import-NexusMedia $selection.File $selection.Title $selection.Genre $selection.Body $selection.Kind {
            param($done,$total)
            Write-Progress -Activity 'Preparando archivo' -PercentComplete (100*$done/$total)
            Test-NexusHomeKey
        }
        if(!$p.Id){throw 'No se pudo preparar el contenido'}
        if($selection.Online){
            Paint 'Preparado. Continuamos con tu cuenta y el envio mundial.'
            Send-NexusCloudPublication $p.Id
        }else{Paint ('Borrador privado: '+$p.Id)}
    }finally{Write-Progress -Activity 'Preparando archivo' -Completed}
}
function Open-NexusMedia($id){
    if(!$id){$id=Read-Host 'ID M... del archivo privado'}
    $p=Get-NexusMediaItems|Where-Object Id -eq $id|Select-Object -First 1
    if(!$p){Paint 'Archivo no encontrado' Yellow;return}
    if(Confirm-Nexus 'Abrir archivo privado en lector o reproductor Windows? / Open local file?'){Start-Process -FilePath $p.Path}
}
function Show-NexusMediaLibrary {
    $rows=@(Get-NexusMediaItems)
    if(!$rows.Count){Paint 'No hay archivos privados. Ejecuta upload.';return}
    $rows|Select-Object Id,Kind,Title,@{n='MB';e={[math]::Round($_.Bytes/1000000,2)}},Status|Format-Table -Wrap
    Paint 'mediaopen ID | mediacheck ID | upload | feed'
}
function Test-NexusMediaIntegrity($id){
    if(!$id){$id=Read-Host 'ID M... del archivo privado'}
    $p=Get-NexusMediaItems|Where-Object Id -eq $id|Select-Object -First 1
    if(!$p){Paint 'Archivo no encontrado' Yellow;return}
    $h=(Get-FileHash -LiteralPath $p.Path -Algorithm SHA256).Hash
    if($h -eq $p.SHA256){Paint 'SHA256 OK: copia coincide con el original importado'}
    else{Paint 'SHA256 MISMATCH: archivo modificado' Yellow}
}


function Test-NexusMediaCopy {
    $root=Join-Path ([IO.Path]::GetTempPath()) ('nexus-test-'+[guid]::NewGuid().ToString('N'))
    [void](New-Item -ItemType Directory -Path $root)
    try{
        $source=Join-Path $root 'input.pdf';$dest=Join-Path $root 'copy.pdf'
        $bytes=[Text.Encoding]::ASCII.GetBytes('%PDF-1.7 synthetic test header only')
        [IO.File]::WriteAllBytes($source,$bytes)
        $h=Copy-NexusMedia $source $dest $bytes.Length $null
        return ((Test-NexusMediaHeader $source '.pdf') -and !(Test-NexusMediaHeader $source '.mp4') -and $h -eq (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -and (Get-Item -LiteralPath $dest).Length -eq $bytes.Length)
    }finally{Remove-Item -LiteralPath $root -Recurse -Force}
}


function Send-NexusNativePublication($id){
    if(!$id){$id=Read-Host 'ID de borrador (B...) o archivo (M...)'}
    $file=$null
    if($id -match '^M[a-f0-9]{32}$'){
        $p=Get-NexusMediaItems|Where-Object Id -eq $id|Select-Object -First 1
        if($p){$file=$p.Path}
    }elseif($id -match '^B[a-f0-9]{32}$'){$p=Get-NexusBookItem $id}
    if(!$p){Paint 'Publicacion privada no encontrada' Yellow;return}
    $base=Get-NexusCommunityUrl
    if(!$base){$base='https://nexus-universe.onrender.com'}
    try{
        $cap=Invoke-RestMethod -Uri ($base+'/api/native/capabilities') -TimeoutSec 15 -MaximumRedirection 0 -ErrorAction Stop
    }catch{Paint 'Servidor sin API de publicacion activa. Tu contenido sigue guardado localmente.' Yellow;return}
    if($cap.service -ne 'nexus-universe' -or $cap.schema -ne 1 -or $cap.uploads -ne $true -or $cap.moderation -ne $true){
        Paint 'Publicacion global desactivada. No se ha enviado nada.' Yellow;return
    }
    Paint ('Destino HTTPS: '+$base)
    if(!(Confirm-Nexus 'Enviar contenido original o autorizado a revision humana? No incluyas datos personales, rostros ni voces ajenos sin permiso.')){return}
    $alias=Read-Host 'Alias de tu cuenta Nexus'
    if($alias -notmatch '^[A-Za-z0-9_-]{3,24}$'){return}
    $secure=Microsoft.PowerShell.Utility\Read-Host 'Contrasena de cuenta Nexus' -AsSecureString
    $ptr=[IntPtr]::Zero;$token='';$fs=$null;$headers=@{}
    try{
        $ptr=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
        $pw=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
        $credentials=@{alias=$alias;password=$pw}|ConvertTo-Json -Compress
        try{
            $auth=Invoke-RestMethod -Uri ($base+'/api/native/login') -Method Post -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($credentials)) -MaximumRedirection 0 -TimeoutSec 20 -ErrorAction Stop
        }finally{$pw=$null;$credentials=$null;[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr);$ptr=[IntPtr]::Zero;$secure.Dispose()}
        $token=[string]$auth.token
        if($token -notmatch '^[A-Za-z0-9_-]{43}$'){throw 'Respuesta de autenticacion invalida'}
        $headers=@{Authorization=('Bearer '+$token)}
        $meta=@{title=$p.Title;body=[string]$p.Body;genre=$p.Genre;kind=$p.Kind;original=$true}
        if(!$file){
            $result=Invoke-RestMethod -Uri ($base+'/api/native/posts') -Method Post -Headers $headers -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes(($meta|ConvertTo-Json -Depth 3 -Compress))) -MaximumRedirection 0 -TimeoutSec 30 -ErrorAction Stop
        }else{
            $limit=[long]$cap.limits.($p.Kind)
            if($p.Bytes -gt $limit -or $cap.chunk -ne 4194304){throw 'Servidor no admite este archivo o protocolo'}
            $fs=[IO.File]::Open($file,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
            $sha=[Security.Cryptography.SHA256]::Create()
            try{$digest=[BitConverter]::ToString($sha.ComputeHash($fs)).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
            if($fs.Length -ne $p.Bytes -or $digest -ne $p.SHA256){throw 'El archivo local ha cambiado'}
            $meta.size=[long]$p.Bytes;$meta.sha256=$digest
            $up=Invoke-RestMethod -Uri ($base+'/api/native/uploads') -Method Post -Headers $headers -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes(($meta|ConvertTo-Json -Depth 3 -Compress))) -MaximumRedirection 0 -TimeoutSec 30 -ErrorAction Stop
            $uid=[string]$up.id;$offset=[long]$up.offset
            if($uid -notmatch '^[a-f0-9]{32}$' -or $offset -lt 0 -or $offset -gt $fs.Length){throw 'Respuesta de subida invalida'}
            $fs.Position=$offset
            while($offset -lt $fs.Length){
                Test-NexusHomeKey
                $buf=New-Object byte[] ([int][math]::Min(4194304,$fs.Length-$offset))
                $read=0
                while($read -lt $buf.Length){$n=$fs.Read($buf,$read,$buf.Length-$read);if($n -le 0){throw 'Lectura incompleta'};$read+=$n}
                $h=@{Authorization=$headers.Authorization;'X-Offset'=[string]$offset}
                $ack=Invoke-RestMethod -Uri ($base+'/api/native/uploads/'+$uid) -Method Put -Headers $h -ContentType 'application/octet-stream' -Body $buf -MaximumRedirection 0 -TimeoutSec 90 -ErrorAction Stop
                if([long]$ack.offset -ne ($offset+$read)){throw 'Confirmacion de bloque invalida'}
                $offset=[long]$ack.offset
                Write-Progress -Activity 'NEXUS / SUBIDA A REVISION' -Status ([math]::Round($offset/1000000,1).ToString()+' MB') -PercentComplete (100*$offset/$fs.Length)
            }
            $result=Invoke-RestMethod -Uri ($base+'/api/native/uploads/'+$uid+'/complete') -Method Post -Headers $headers -MaximumRedirection 0 -TimeoutSec 240 -ErrorAction Stop
        }
        if($result.status -ne 'pending' -or !$result.id){throw 'No se ha confirmado el envio'}
        Paint ('ENVIADO A REVISION: #'+$result.id+' | No es publico hasta aprobacion.')
    }catch{
        if($script:homeRequested){throw}
        Paint 'Envio no confirmado. El original local se conserva. Repite publish para reanudar si existe una subida pendiente.' Yellow
    }finally{
        Write-Progress -Activity 'NEXUS / SUBIDA A REVISION' -Completed
        if($fs){$fs.Dispose()}
        if($ptr -ne [IntPtr]::Zero){[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)}
        if($token){try{[void](Invoke-RestMethod -Uri ($base+'/api/native/logout') -Method Post -Headers $headers -MaximumRedirection 0 -TimeoutSec 5 -ErrorAction Stop)}catch{}}
        $token='';$headers=@{}
    }
}


$script:cloudUrl='https://atdixjhbxqjfhfcfqzyy.supabase.co'
$script:cloudKey='sb_publishable_EKvgw1v1yrB2Qx349N660A_yhnm2Iy1'
function Invoke-NexusCloud($route,$method='Get',$body=$null,$token=''){
    $h=@{apikey=$script:cloudKey}
    if($token){$h.Authorization='Bearer '+$token}
    $args2=@{Uri=($script:cloudUrl+$route);Method=$method;Headers=$h;TimeoutSec=30;MaximumRedirection=0;ErrorAction='Stop'}
    if($null -ne $body){$args2.ContentType='application/json';$args2.Body=[Text.Encoding]::UTF8.GetBytes(($body|ConvertTo-Json -Depth 6 -Compress))}
    Invoke-RestMethod @args2
}
function Get-NexusCloudFeed {
    try{
        $rows=Invoke-NexusCloud '/rest/v1/nexus_posts?select=id,alias,title,body,kind,genre,created_at,status,media_path,media_bytes&status=eq.approved&order=created_at.desc&limit=100'
        foreach($p in @($rows)){
            if(!$p.id -or $p.status -ne 'approved'){continue}
            [pscustomobject]@{Id=('G'+([guid]$p.id).ToString('N'));Title=(Convert-NexusPlain $p.title);Body=(Convert-NexusPlain $p.body);Kind=$p.kind;Genre=$p.genre;Date=([string]$p.created_at).Substring(0,10);Author=(Convert-NexusPlain $p.alias);Status='online';MediaPath=$p.media_path;Bytes=$p.media_bytes}
        }
    }catch{Paint 'Feed mundial temporalmente no disponible' Yellow}
}

function Show-NexusWorldFeed($kind='all'){
    $all=@(Get-NexusCloudFeed)
    if($kind -ne 'all'){$all=@($all|Where-Object Kind -eq $kind)}
    $script:universeQueue=$all
    $script:universeIndex=0
    Paint ('NEXUS WORLDWIDE | '+$all.Count+' publicaciones publicas recuperadas de Internet')
    Paint 'No incluye borradores de este ordenador.'
    if(!$all.Count){Paint 'No hay resultados publicos o no se pudo conectar.' Yellow;return}
    Show-NexusCatalogTable $all
    Show-NexusUniverseCurrent
}

function Get-NexusCloudSession($signup=$false){
    $remembered=$null
    try{$remembered=Read-NexusState 'universe-account.json'}catch{}
    $defaultAlias=[string]$remembered.Alias
    $typed=Read-Host ('Alias de cuenta NEXUS (sin correo)'+$(if($defaultAlias){' [Enter: '+$defaultAlias+']'}else{''}))
    $alias=([string]$typed).Trim().ToLowerInvariant()
    if(!$alias -and !$signup){$alias=$defaultAlias}
    if($alias -notmatch '^[a-z0-9_-]{3,24}$' -or $alias -match '^nexus'){throw 'Alias invalido'}
    $invite=''
    if($signup){$invite=(Read-Host 'Invitacion privada NX-...').Trim();if($invite -notmatch '^NX-[a-f0-9]{32}$'){throw 'Invitacion invalida'}}
    $sec=Microsoft.PowerShell.Utility\Read-Host 'Contrasena de cuenta NEXUS' -AsSecureString
    $ptr=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
    try{
        $pw=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
        if($pw.Length -lt 12 -or $pw.Length -gt 128){throw 'Contrasena de 12 a 128 caracteres'}
        if($signup){
            Paint 'Creando cuenta en Internet...' Gray
            $reg=Invoke-NexusCloud '/functions/v1/nexus-register' 'Post' @{invite=$invite;alias=$alias;password=$pw}
            if($reg.created -ne $true){throw 'Registro no confirmado'}
        }
        $result=Invoke-NexusCloud '/auth/v1/token?grant_type=password' 'Post' @{email=($alias+'@nexus.invalid');password=$pw}
        if(!$result.access_token -or !$result.user.id){throw 'Autenticacion no confirmada'}
        try{Save-NexusState 'universe-account.json' ([pscustomobject]@{Alias=$alias})}catch{}
        Paint ('SESION CONFIRMADA: '+$alias) Green
        return $result
    }finally{[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr);$sec.Dispose();$pw=$null}
}
function Register-NexusCloud {
    try{
        if(!(Confirm-Nexus 'Crear cuenta privada con invitacion? Guarda tu contrasena: no hay recuperacion por correo.')){return}
        $session=Get-NexusCloudSession $true
        Paint 'CUENTA CREADA Y AUTENTICADA EN EL SERVIDOR' Green
        try{$null=Invoke-NexusCloud '/auth/v1/logout' 'Post' $null $session.access_token}catch{}
    }catch{if($script:homeRequested){throw};Paint ('Registro no completado: '+$_.Exception.Message) Yellow}
}
function Show-NexusCloudModeration {
    $session=$null
    try{
        $session=Get-NexusCloudSession
        if($session.user.app_metadata.nexus_moderator -ne $true){Paint 'Se requiere cuenta moderadora.' Yellow;return}
        $rows=@(Invoke-NexusCloud '/rest/v1/nexus_posts?status=eq.pending&select=id,alias,title,body,kind,media_path,media_bytes&order=created_at.asc&limit=50' 'Get' $null $session.access_token)
        foreach($p in $rows){
            Paint ($p.id+' | '+$p.alias+' | '+$p.kind+' | '+$p.title)
            Write-Host (Convert-NexusPlain $p.body)
            if($p.media_path){Paint 'Archivo pendiente: revisalo en el panel privado de Supabase antes de aprobar.' Yellow}
        }
        if(!$rows.Count){Paint 'No hay publicaciones pendientes';return}
        $id=Read-Host 'ID UUID a revisar (Enter cancela)'
        $p=$rows|Where-Object id -eq $id|Select-Object -First 1
        if(!$p){return}
        $decision=Read-Host 'A = aprobar tras revisar todo | R = rechazar | Enter cancelar'
        if($decision -notin @('a','r')){return}
        $status=if($decision -eq 'a'){'approved'}else{'rejected'}
        if(!(Confirm-Nexus ('Confirmar '+$status+'? Revisa contenido, privacidad y derechos primero.'))){return}
        $null=Invoke-NexusCloud ('/rest/v1/nexus_posts?id=eq.'+$id+'&status=eq.pending') 'Patch' @{status=$status} $session.access_token
        $check=@(Invoke-NexusCloud ('/rest/v1/nexus_posts?id=eq.'+$id+'&select=id,status') 'Get' $null $session.access_token)
        if($check.Count -ne 1 -or $check[0].status -ne $status){throw 'Cambio no confirmado'}
        Paint ('ESTADO CONFIRMADO: '+$status) Green
    }catch{if($script:homeRequested){throw};Paint ('Moderacion no completada: '+$_.Exception.Message) Yellow}
    finally{if($session.access_token){try{$null=Invoke-NexusCloud '/auth/v1/logout' 'Post' $null $session.access_token}catch{}}}
}
function Send-NexusCloudPublication($id){
    if(!$id){$id=Read-Host 'ID de borrador B... o archivo M...'}
    $p=$null;$file=$null
    if($id -match '^B[a-f0-9]{32}$'){$p=Get-NexusBookItem $id}
    elseif($id -match '^M[a-f0-9]{32}$'){$p=Get-NexusMediaItems|Where-Object Id -eq $id|Select-Object -First 1;if($p){$file=$p.Path}}
    if(!$p){Paint 'Borrador no encontrado' Yellow;return}
    if($file -and $p.Bytes -gt 25000000){Paint 'Limite ONLINE gratuito: 25 MB. El original de hasta 5 GB sigue en tu equipo.' Yellow;return}
    if(!(Confirm-Nexus 'Enviar a revision mundial? Solo contenido propio/autorizado, sin datos personales ni material inapropiado.')){return}
    $session=$null;$publicationId='';$created=$false;$received=$false;$stage='cuenta'
    try{
        Paint '1. Ya tengo cuenta NEXUS'
        Paint '2. Es mi primera vez (crear cuenta con invitacion)'
        $choice=Read-Host 'Escribe 2 si nunca has creado una cuenta; 1 si ya tienes una'
        if($choice -notin @('1','2')){Paint ('Envio cancelado. Tu borrador: '+$id) Yellow;return}
        $session=Get-NexusCloudSession ($choice -eq '2')
        $alias=([string]$session.user.email).Split('@')[0]
        if(!$session.access_token -or !$session.user.id){throw 'Cuenta no autenticada'}
        $stage='envio de publicacion'
        $publicationId=[guid]::NewGuid().ToString()
        $row=@{id=$publicationId;alias=$alias;title=$p.Title;body=[string]$p.Body;kind=$p.Kind;genre=$p.Genre;original=$true}
        if($file){
            $row.media_path=[string]$session.user.id+'/'+$publicationId+$p.Extension;$row.media_bytes=[long]$p.Bytes
            if((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $p.SHA256){throw 'Archivo local modificado'}
        }
        $null=Invoke-NexusCloud '/rest/v1/nexus_posts' 'Post' $row $session.access_token
        $created=$true
        if($file){
            $stage='subida de archivo'
            $mime=if($p.Kind -eq 'pdf'){'application/pdf'}else{'video/mp4'}
            $h=@{apikey=$script:cloudKey;Authorization=('Bearer '+$session.access_token);'x-upsert'='false'}
            $null=Invoke-RestMethod -Uri ($script:cloudUrl+'/storage/v1/object/nexus-media/'+$row.media_path) -Headers $h -Method Post -ContentType $mime -InFile $file -TimeoutSec 180 -MaximumRedirection 0 -ErrorAction Stop
        }
        $stage='verificacion del servidor'
        $confirmed=@(Invoke-NexusCloud ('/rest/v1/nexus_posts?id=eq.'+$publicationId+'&select=id,status,title') 'Get' $null $session.access_token)
        if($confirmed.Count -ne 1 -or $confirmed[0].id -ne $publicationId -or $confirmed[0].status -ne 'pending'){throw 'Servidor no confirma el registro'}
        $received=$true
        $publicId='G'+([guid]$publicationId).ToString('N')
        Paint ('RECIBIDO EN INTERNET - PENDIENTE DE REVISION: '+$publicId) Green
        Paint 'Aun NO es publico. globalmine permite comprobar su estado.' Yellow
        if($session.user.app_metadata.nexus_moderator -eq $true -and !$file){
            Paint 'REVISION DEL MODERADOR:'
            Paint (Convert-NexusPlain $p.Title)
            Write-Host (Convert-NexusPlain $p.Body)
            if(Confirm-Nexus 'Has revisado el texto completo y confirmas que puede ser publico (sin datos personales ni contenido inapropiado)?'){
                $stage='aprobacion'
                $null=Invoke-NexusCloud ('/rest/v1/nexus_posts?id=eq.'+$publicationId+'&status=eq.pending') 'Patch' @{status='approved'} $session.access_token
                $stage='lectura publica'
                $publicCheck=@(Invoke-NexusCloud ('/rest/v1/nexus_posts?id=eq.'+$publicationId+'&status=eq.approved&select=id,status,title'))
                if($publicCheck.Count -eq 1 -and $publicCheck[0].id -eq $publicationId -and $publicCheck[0].status -eq 'approved'){
                    Paint ('PUBLICADO EN INTERNET Y VERIFICADO COMO VISITANTE: '+$publicId) Green
                    Paint 'En cualquier otro ordenador actualizado escribe global.'
                }else{Paint 'Aprobacion no verificada publicamente. Comprueba globalmine.' Yellow}
            }
        }elseif($file){Paint 'Los archivos requieren revision completa antes de hacerse publicos.' Yellow}
        Paint 'Para revisar pendientes: globalmoderate (cuenta moderadora).' Gray
    }catch{
        if($created -and !$received -and $stage -eq 'subida de archivo' -and $session.access_token){try{$null=Invoke-NexusCloud ('/rest/v1/nexus_posts?id=eq.'+$publicationId+'&status=eq.pending') 'Patch' @{status='withdrawn'} $session.access_token}catch{}}
        $http='';try{$http=[int]$_.Exception.Response.StatusCode}catch{}
        if($script:homeRequested){throw}
        Paint ('Fallo en '+$stage+' | HTTP '+$http+' | borrador: '+$id) Yellow
        if($publicationId){Paint ('ID remoto: '+$publicationId+' - comprueba globalmine antes de repetir.') Yellow}
        try{
            $serverError=$_.ErrorDetails.Message|ConvertFrom-Json
            $code=[string]$(if($serverError.error_code){$serverError.error_code}elseif($serverError.code){$serverError.code}else{$serverError.error})
            if($code -match '^[a-zA-Z0-9_-]{1,80}$'){Paint ('Codigo del servidor: '+$code) Yellow}
        }catch{}
        if($received){Paint 'El envio ya fue recibido; el fallo posterior no borra la publicacion.' Yellow}
        if($http -in @(400,401,403)){Paint 'Comprueba alias, contrasena e invitacion. No necesitas correo.' Yellow}
        elseif($http -eq 429){Paint 'Limite de solicitudes alcanzado. Reintenta mas tarde.' Yellow}
        else{Paint 'Comprueba la conexion y vuelve a ejecutar publish con el ID anterior.' Yellow}
    }finally{if($session.access_token){try{$null=Invoke-NexusCloud '/auth/v1/logout' 'Post' $null $session.access_token}catch{}}}
}
function Show-NexusCloudMine {
    try{
        $session=Get-NexusCloudSession
        if(!$session.access_token){return}
        try{
            Invoke-NexusCloud ('/rest/v1/nexus_posts?owner=eq.'+$session.user.id+'&select=id,title,kind,status,created_at&order=created_at.desc') 'Get' $null $session.access_token|Format-Table -Wrap|Out-Host
        }finally{try{$null=Invoke-NexusCloud '/auth/v1/logout' 'Post' $null $session.access_token}catch{}}
    }catch{Paint 'No se pudo consultar la cuenta' Yellow}
}




function Get-NexusOverclockAssessment([string]$processor,[string]$board){
    $intel=$processor -match '(?i)\bIntel\b'
    $unlocked=$processor -match '(?i)\b(?:i[3579]-\d{4,5}(?:K|KF|KS|X|XE)|(?:Ultra\s+[579]\s+)\d{3}K[F]?)\b'
    $bSeries=$board -match '(?i)\bB[67]\d{2}\b'
    $zSeries=$board -match '(?i)\bZ[678]\d{2}\b'
    if($intel -and $bSeries){$cpuStatus='NO: chipset B de Intel; no overclock convencional de CPU.'}
    elseif($intel -and $processor -match '(?i)\bi[3579]-\d{4,5}[A-Z]*\b' -and !$unlocked){$cpuStatus='NO: procesador Intel sin multiplicador desbloqueado.'}
    elseif($intel -and $unlocked -and $zSeries){$cpuStatus='POSIBLE: CPU y chipset parecen compatibles; confirmar modelo y firmware con el fabricante.'}
    else{$cpuStatus='NO VERIFICADO: consultar documentación exacta del equipo.'}
    $memoryStatus='NO VERIFICADO: depende de placa, módulos y firmware.'
    if($board -match '(?i)\bB760M\s+DS3H(?:\s+AX)?\s+DDR4\b'){$memoryStatus='XMP DDR4 compatible según especificación Gigabyte; confirmar perfil del kit en UEFI.'}
    return [pscustomobject]@{CPU=$cpuStatus;Memory=$memoryStatus}
}
function Get-NexusOverclockInventory {
    $processors=@(Get-CimInstance Win32_Processor)
    $boards=@(Get-CimInstance Win32_BaseBoard)
    $bios=Get-CimInstance Win32_BIOS|Select-Object -First 1
    $ram=@(Get-CimInstance Win32_PhysicalMemory)
    $gpus=@(Get-CimInstance Win32_VideoController)
    $firmware='Desconocido'
    try{$kind=(Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control' -Name PEFirmwareType -ErrorAction Stop).PEFirmwareType
        if($kind -eq 2){$firmware='UEFI'}elseif($kind -eq 1){$firmware='BIOS heredada'}
    }catch{}
    $assessment=Get-NexusOverclockAssessment (($processors|ForEach-Object Name)-join ' / ') (($boards|ForEach-Object Product)-join ' / ')
    [pscustomobject]@{Processors=$processors;Boards=$boards;Bios=$bios;RAM=$ram;GPUs=$gpus;Firmware=$firmware;Assessment=$assessment}
}
function Show-NexusOverclock {
    while($true){
        Clear-Host
        Paint 'NEXUS // OVERCLOCK CONTROL CENTER'
        $i=Get-NexusOverclockInventory
        $i.Processors|Select-Object Name,CurrentClockSpeed,MaxClockSpeed|Format-Table -AutoSize|Out-Host
        $i.Boards|Select-Object Manufacturer,Product,Version|Format-Table -AutoSize|Out-Host
        $i.Bios|Select-Object Manufacturer,SMBIOSBIOSVersion|Format-Table -AutoSize|Out-Host
        $i.RAM|Select-Object DeviceLocator,Manufacturer,PartNumber,Speed,ConfiguredClockSpeed|Format-Table -AutoSize|Out-Host
        $i.GPUs|Select-Object Name,DriverVersion|Format-Table -AutoSize|Out-Host
        Paint ('Firmware: '+$i.Firmware)
        Paint ('CPU OC: '+$i.Assessment.CPU) Gray
        Paint ('RAM OC: '+$i.Assessment.Memory) Gray
        Paint 'Las velocidades CIM son valores notificados, no mediciones instantáneas de todos los núcleos.' Gray
        Paint 'No se escriben voltajes, multiplicadores ni firmware automáticamente.' Yellow
        Paint '1. Telemetría GPU NVIDIA (si es compatible)'
        Paint '2. Benchmark breve de CPU (carga de cálculo)'
        Paint '3. Guía de ajuste y recuperación'
        Paint '4. Reiniciar y entrar en UEFI'
        Paint '5. Actualizar inventario'
        Paint 'Enter / Q / F12. Volver'
        $choice=Read-Host 'Opción'
        switch($choice){
            '1'{Show-NexusGpuDetails;[void](Read-Host 'Enter para regresar')}
            '2'{if(Confirm-Nexus 'Ejecutar prueba breve de CPU? No es una prueba completa de estabilidad.'){Invoke-NexusBench;[void](Read-Host 'Enter para regresar')}}
            '3'{
                Paint 'GUÍA DE OVERCLOCK Y RECUPERACIÓN'
                Write-Host '1. Guarda una copia de tus archivos y la clave de recuperación de cifrado si existe. Fotografía tus ajustes UEFI originales.'
                Write-Host '2. Comprueba el manual de tu placa, la compatibilidad del procesador y el kit de memoria. No desactives protecciones térmicas.'
                Write-Host '3. Si la placa y el kit lo admiten, selecciona el perfil XMP oficial del fabricante. No aumentes voltajes manualmente.'
                Write-Host '4. Guarda, arranca Windows y compara las frecuencias y el rendimiento. Usa las pruebas de memoria y estabilidad recomendadas por el fabricante.'
                Write-Host '5. Si hay errores, temperaturas anormales o reinicios, restaura el ajuste previo. Si no arranca, sigue el procedimiento Clear CMOS del manual exacto de tu placa, con el equipo apagado y desconectado.'
                Write-Host 'El overclock puede causar inestabilidad, pérdida de datos o afectar a la garantía. No uses ajustes de otro modelo.'
                [void](Read-Host 'Enter para regresar')
            }
            '4'{
                if($i.Firmware -ne 'UEFI'){Paint 'Arranque UEFI no confirmado. Usa el acceso manual indicado por el fabricante.' Yellow;[void](Read-Host 'Enter');continue}
                if(!(Test-NexusAdmin)){Paint 'Abre CMD como administrador para esta opción.' Yellow;[void](Read-Host 'Enter');continue}
                Paint 'Guarda y cierra todos los trabajos antes de continuar. El ordenador se reiniciará.' Yellow
                if((Read-Host 'Escribe REINICIAR para entrar en UEFI') -ceq 'REINICIAR'){
                    $shutdown=Join-Path $env:SystemRoot 'System32\shutdown.exe'
                    & $shutdown /r /fw /t 0
                    if($LASTEXITCODE -ne 0){Paint ('Windows rechazó la solicitud: '+$LASTEXITCODE) Yellow;[void](Read-Host 'Enter')}
                    else{return}
                }
            }
            '5'{continue}
            default{return}
        }
    }
}

function Get-NexusPresentationShortcut($key,[bool]$control,[bool]$shift,[bool]$alt){
    if(!$control -or $shift -or $alt){return ''}
    switch([string]$key){
        'Y'{return 'youtube'}
        'P'{return 'capabilities'}
        default{return ''}
    }
}
function Get-NexusCapabilitiesText {
    $count=$script:catalog.Count
    $fields=@($script:catalog|Where-Object {$_.Class}).Count
    $actions=$count-$fields
    $intro=@'
1. ¿DE QUÉ ES CAPAZ NEXUS OS? (RESUMEN)
Una plataforma informática para Windows con {COUNT} comandos y 6 aplicaciones gráficas: inteligencia artificial local, publicaciones en Internet, diagnóstico, reparación y optimización de ordenadores, análisis de Wi-Fi, monitorización y creación de contenido.

2. TODAS LAS CAPACIDADES DE NEXUS OS
{COUNT} comandos registrados | 6 aplicaciones gráficas
{FIELDS} consultas técnicas específicas | {ACTIONS} otros comandos

INTELIGENCIA ARTIFICIAL
• Conversaciones con IA, procesamiento local mediante Ollama y funcionamiento sin Internet tras instalar el modelo.
• Respuestas sin pagar por consulta, resolución de preguntas, generación de textos, historias, capítulos y borradores de libros de varios capítulos.
• Análisis de datos informáticos y explicación del rendimiento del ordenador.
• Interfaz gráfica, respuesta progresiva, cancelación, historial durante la sesión y exportación de conversaciones.
• Selección de modelos, instalación guiada del motor y descarga de modelos.

RED SOCIAL MUNDIAL
• Registro mediante invitación e inicio de sesión.
• Envío de publicaciones de texto corto, texto largo, TXT, PDF y MP4 a revisión.
• Base de datos mundial, almacenamiento online y lectura de publicaciones aprobadas desde distintos ordenadores.
• Feed mundial, shorts verticales 9:16 y navegación entre publicaciones.
• Búsqueda por fecha, identificador, título, autor y género; identificadores únicos.
• Me gusta y favoritos locales, recomendaciones personalizadas, clasificación por géneros, orden cronológico y preferencias.
• Moderación, aprobación y rechazo de contenido, consulta de estado, confirmación de recepción y verificación de visibilidad pública de textos aprobados.
• Denuncias guardadas localmente; importación local de vídeos de hasta 5 GB; PDF hasta 100 MB y TXT hasta 800 KB.
• Archivos online hasta 25 MB; comprobación SHA-256 de archivos locales.
• La lectura de textos aprobados está disponible; la apertura de PDF/MP4 remotos no está verificada. Las publicaciones requieren revisión.

CREACIÓN Y LECTURA DE LIBROS
• Escritura de libros, editor gráfico, creación de capítulos y generación mediante IA.
• Biblioteca privada, catálogo compartido, lectura por páginas, marcadores, recuperación de borradores.
• Exportación de textos, impresión a PDF, clasificación por géneros, búsqueda y preparación de publicaciones.

DIAGNÓSTICO INFORMÁTICO
• Diagnóstico general y avanzado, análisis de componentes, posibles anomalías, comparación con mediciones anteriores.
• Análisis de errores, fallos recientes y estabilidad; generación de informes.
• Información de procesador, GPU, RAM, discos duros y SSD, placa base, BIOS, USB, periféricos, monitores, sonido, impresoras, controladores, servicios, procesos, temperaturas y sensores disponibles.

RENDIMIENTO Y VIDEOJUEGOS
• Monitorización de CPU, RAM, GPU, almacenamiento y tráfico de red; gráficas de rendimiento.
• Pruebas de cálculo de CPU, presión de recursos, posibles cuellos de botella y recomendaciones para videojuegos.
• FPS y tiempos de fotogramas mediante archivos de mediciones reales.
• Consumo, frecuencias, memoria y temperatura de GPU NVIDIA compatibles.
• Lectura y escritura de discos, comparación antes/después, captura y exportación de telemetría CSV.
• Optimización y restauración de planes de energía, supervisión de umbrales, revisión del inicio y limpieza reversible de temporales.
• Centro de overclock: inventario de BIOS, CPU, placa, RAM y GPU; evaluación de compatibilidad, guía XMP, telemetría y benchmark, acceso UEFI con confirmación. Sin escritura directa de voltajes o firmware.

REDES WI-FI E INTERNET
• Detección de redes cercanas, intensidad de señal, latencia, pérdidas, estabilidad, descarga y congestión de canales.
• Recomendación de canales, mediciones de cobertura por habitaciones y mapa de muestras.
• Diagnóstico de conexión, posibles conflictos IP, adaptadores y controladores Wi-Fi.
• IPv4, IPv6, MAC propias, puertas de enlace, DNS, comparación DNS, DHCP, renovación DHCP y limpieza de caché DNS.
• Puertos y conexiones locales TCP/UDP, tablas de rutas, rastreo de rutas, tráfico, errores y descartes de paquetes, velocidad de enlace e informes.

ADMINISTRACIÓN DE ROUTERS
• Puerta de enlace, administración autorizada, diagnóstico de conectividad, recomendaciones de ubicación y optimización.
• Análisis de canales, cambio autorizado y restauración de canales OpenWrt compatibles.
• Vecinos de red, firmware, recursos, DNS, evaluación de latencia para QoS, copia de determinados ajustes y reinicio autorizado de OpenWrt compatible.

SEGURIDAD INFORMÁTICA
• Protecciones de Windows, cortafuegos, conexiones activas y procesos asociados.
• Actualizaciones pendientes, dispositivos con errores, integridad SHA-256.
• Diagnóstico remoto autorizado, asistencia remota consentida, eventos críticos, controladores y servicios.

REPARACIÓN DE WINDOWS
• Diagnóstico previo, reparación SFC, comprobación y reparación DISM.
• Reparaciones dirigidas de conectividad, restauración de ajustes compatibles.
• Copia, restauración y gestión de temporales recuperables; eliminación definitiva con confirmación.
• Restauración de ajustes energéticos Wi-Fi y otros cambios compatibles de NEXUS.

CONSULTAS TÉCNICAS AVANZADAS
El catálogo de abajo incluye las {FIELDS} consultas específicas, con cada área y propiedad individual.

INTERFAZ Y PERSONALIZACIÓN
• Estética Matrix, lluvia animada, escritorio Infinity, panel de rendimiento, estudio de IA, estudio de libros, explorador, buscador gráfico de comandos y notas.
• Temas verde, cian y ámbar; sonido opcional; velocidad configurable; ayuda bilingüe; historial.
• Atajos: F10 IVANGUYS Studio, Ctrl+Y YouTube, Ctrl+P presentación, F12 inicio.
• Comprobación de versiones, auditoría de catálogo y pruebas internas.

OTRAS HERRAMIENTAS
• Calculadora, cronómetro, temporizador de concentración, calendario, números aleatorios, moneda y dados virtuales.
• UUID, números binarios y hexadecimales, ASCII, paleta de colores, fecha, hora, zonas horarias y estadísticas de utilización.

IMPORTANTE
NEXUS funciona sobre Windows: no es un sistema operativo independiente. Las consultas y ajustes dependen de hardware y permisos. Los cambios requieren consentimiento. La IA requiere el modelo instalado; las publicaciones online dependen de conexión, cuenta y moderación.
'@
    return $intro.Replace('{COUNT}',[string]$count).Replace('{FIELDS}',[string]$fields).Replace('{ACTIONS}',[string]$actions)
}
function Get-NexusCapabilitiesCatalog {
    $lines=New-Object 'System.Collections.Generic.List[string]'
    $lines.Add(('CATÁLOGO COMPLETO DE '+$script:catalog.Count+' COMANDOS'))
    foreach($group in ($script:catalog|Group-Object Category|Sort-Object Name)){
        $lines.Add('')
        $lines.Add(($group.Name.ToUpperInvariant()+' — '+$group.Count+' comandos'))
        foreach($entry in $group.Group){$lines.Add(('{0,-16} {1}' -f $entry.Name,$entry.ES))}
    }
    return ($lines -join [Environment]::NewLine)
}
function Show-NexusCapabilities([switch]$Test){
    $presentation=Get-NexusCapabilitiesText
    $catalogText=Get-NexusCapabilitiesCatalog
    Add-Type -AssemblyName System.Windows.Forms,System.Drawing
    $f=New-Object Windows.Forms.Form
    $f.Text='NEXUS MATRIX OS V'+$script:version+' // PRESENTACIÓN'
    $f.ClientSize=New-Object Drawing.Size(1050,740)
    $f.MinimumSize=New-Object Drawing.Size(680,480)
    $f.StartPosition='CenterScreen';$f.KeyPreview=$true
    $f.BackColor=[Drawing.Color]::FromArgb(7,18,13);$f.ForeColor=[Drawing.Color]::PaleGreen
    $font=New-Object Drawing.Font('Segoe UI',12)
    $titleFont=New-Object Drawing.Font('Segoe UI',21,[Drawing.FontStyle]::Bold)
    $f.Font=$font
    $root=New-Object Windows.Forms.TableLayoutPanel
    $root.Dock='Fill';$root.ColumnCount=1;$root.RowCount=3;$root.Padding=New-Object Windows.Forms.Padding(16)
    [void]$root.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new([Windows.Forms.SizeType]::Percent,100))
    [void]$root.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Absolute,65))
    [void]$root.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Percent,100))
    [void]$root.RowStyles.Add([Windows.Forms.RowStyle]::new([Windows.Forms.SizeType]::Absolute,48))
    $f.Controls.Add($root)
    $heading=New-Object Windows.Forms.Label
    $heading.Dock='Fill';$heading.Font=$titleFont;$heading.Text='NEXUS  //  CAPACIDADES  //  V'+$script:version
    $root.Controls.Add($heading,0,0)
    $tabs=New-Object Windows.Forms.TabControl;$tabs.Dock='Fill'
    $root.Controls.Add($tabs,0,1)
    foreach($section in @(@{Name='PRESENTACIÓN COMPLETA';Text=$presentation},@{Name=('TODOS LOS '+$script:catalog.Count+' COMANDOS');Text=$catalogText})){
        $page=New-Object Windows.Forms.TabPage;$page.Text=$section.Name
        $reader=New-Object Windows.Forms.RichTextBox;$reader.Dock='Fill';$reader.ReadOnly=$true;$reader.DetectUrls=$false
        $reader.BackColor=[Drawing.Color]::FromArgb(10,27,19);$reader.ForeColor=[Drawing.Color]::FromArgb(220,244,229)
        $reader.Font=$font;$reader.BorderStyle='None';$reader.WordWrap=$true;$reader.ScrollBars='Vertical';$reader.Text=$section.Text
        $reader.SelectionStart=0;$reader.SelectionLength=0
        $page.Controls.Add($reader);$tabs.TabPages.Add($page)
    }
    $close=New-Object Windows.Forms.Button;$close.Dock='Fill';$close.Text='VOLVER (F12 / ESC)';$close.FlatStyle='Flat';$root.Controls.Add($close,0,2)
    $close.Add_Click({$f.Close()}.GetNewClosure())
    $f.Add_KeyDown({param($sender,$e)if($e.KeyCode -in @([Windows.Forms.Keys]::F12,[Windows.Forms.Keys]::Escape)){$e.Handled=$true;$e.SuppressKeyPress=$true;$f.Close()}}.GetNewClosure())
    try{
        if($Test){
            $f.Show();[Windows.Forms.Application]::DoEvents()
            if($tabs.TabCount -ne 2 -or $tabs.TabPages[0].Controls[0].Text -ne $presentation -or $tabs.TabPages[1].Controls[0].Text -ne $catalogText){throw 'Presentation view content mismatch'}
            $tabs.SelectedIndex=1;[Windows.Forms.Application]::DoEvents()
            $close.PerformClick()
            Write-Host '[PASS] Full presentation and command catalog constructed and navigated'
        }else{[void]$f.ShowDialog()}
    }finally{$f.Dispose();$font.Dispose();$titleFont.Dispose()}
}

function Get-NexusExternalUrl($site){
    switch($site){
        'ivanguys'{return 'https://ivanalonsomendez15-cpu.github.io/ivanguys-web/studio/'}
        'youtube'{return 'https://www.youtube.com/@ivanguys_gamer'}
        default{throw 'Acceso externo no reconocido'}
    }
}
function Open-NexusExternal($site){
    $url=Get-NexusExternalUrl $site
    Start-Process -FilePath $url -ErrorAction Stop
    Paint ('Abriendo en tu navegador: '+$url)
}

function Get-RainLine($width) {
    $builder=New-Object System.Text.StringBuilder
    for($i=0;$i -lt $width;$i++){if($script:rng.Next(5) -eq 0){[void]$builder.Append(' ')}else{[void]$builder.Append($script:rainChars[$script:rng.Next($script:rainChars.Length)])}}
    $builder.ToString()
}

# F12 is a navigation shortcut, not an instruction to abort a Windows repair.
# Only interrupt Nexus-owned input and safe monitoring loops.
function Test-NexusHomeRequest($record){
    $e=$record
    while($e){
        if($e.Message -eq 'NEXUS_RETURN_HOME'){return $true}
        $e=$e.InnerException
    }
    return $false
}
function Request-NexusHome {
    $script:homeRequested=$true
    $script:queuedCommand=''
    throw [System.OperationCanceledException]::new('NEXUS_RETURN_HOME')
}
function Read-Host {
    param([Parameter(Position=0)][string]$Prompt='')
    # All Nexus prompts use plain input. Keep redirected hosts compatible.
    $native=$false
    try{$native=(-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected)}catch{}
    if(!$native){return (Microsoft.PowerShell.Utility\Read-Host $Prompt)}
    [Console]::Write($(if($Prompt){$Prompt+': '}else{''}))
    $inputBuffer=New-Object Text.StringBuilder
    while($true){
        $key=[Console]::ReadKey($true)
        if($key.Key -eq [ConsoleKey]::F12){
            [Console]::WriteLine()
            Request-NexusHome
        }
        if($key.Key -eq [ConsoleKey]::Enter){
            [Console]::WriteLine()
            return $inputBuffer.ToString()
        }
        if($key.Key -eq [ConsoleKey]::Backspace){
            if($inputBuffer.Length -gt 0){
                [void]$inputBuffer.Remove($inputBuffer.Length-1,1)
                [Console]::Write("`b `b")
            }
            continue
        }
        if($key.KeyChar -ne [char]0 -and ![char]::IsControl($key.KeyChar)){
            [void]$inputBuffer.Append($key.KeyChar)
            [Console]::Write($key.KeyChar)
        }
    }
}
function Test-NexusHomeKey {
    try{
        if(![Console]::IsInputRedirected -and [Console]::KeyAvailable){
            $k=[Console]::ReadKey($true)
            if($k.Key -eq [ConsoleKey]::F12){Request-NexusHome}
        }
    }catch{if($script:homeRequested){throw}}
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
    $oldCursor=$true
    try{$oldCursor=[Console]::CursorVisible}catch{}
    try {
        try{[Console]::CursorVisible=$false}catch{}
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
    }finally{try{[Console]::CursorVisible=$oldCursor}catch{};Clear-Host}
}
function Read-Nexus {
    Clear-Host
    if(!(Console-Ready)){Paint ('NEXUS MATRIX OS '+$script:version+' | '+$script:catalog.Count+' COMMANDS');return (Read-Host 'NEXUS@SYSTEM')}
    $buffer=''
    $index=$script:history.Count
    $tick=0
    $rainRows=@('','','','','','','','')
    $oldCursor=$true
    try{$oldCursor=[Console]::CursorVisible}catch{}
    try {
        try{[Console]::CursorVisible=$false}catch{}
        while($true){
            $w=[Math]::Min(150,[Console]::WindowWidth-2)
            if($w -lt 30){return (Read-Host 'NEXUS')}
            $h=[Console]::WindowHeight
            if($h -lt 13){return (Read-Host 'NEXUS')}
            $rainRows=@((Get-RainLine $w)) + @($rainRows[0..6])
            for($y=0;$y -lt 3;$y++){Write-At 0 $y $rainRows[$y] $(if(($y+$tick)%3 -eq 0){'DarkGreen'}else{$script:tone})}
            Write-At 0 3 ('=' * $w) 'DarkGreen'
            Write-At 0 4 ('     N E X U S   / /   M A T R I X   O S   '+$script:version) $script:tone
            Write-At 0 5 ('     ONLINE  |  '+$script:catalog.Count+' COMMANDS  |  '+(Get-Date -Format 'HH:mm:ss')) 'White'
            if($h -ge 18){
                Update-NexusDashboard
                Show-NexusDashboardLines
                Write-At 0 10 ('=' * $w) 'DarkGreen'
                Write-At 0 11 'F1 HELP | F2 AUTO | F5 MISSION | F6 AI | F8 DESKTOP | F9 AI STUDIO' 'Gray'
                Write-At 0 12 'F10 IVANGUYS | Ctrl+Y YOUTUBE | Ctrl+P CAPACIDADES | F12 INICIO' $script:tone
                $promptRow=13
            }else{
                Write-At 0 6 '     [OK] DIAGNOSTICS   [OK] COMMAND ENGINE   [OK] RAIN' $script:tone
                Write-At 0 7 'F10 IVANGUYS | Ctrl+Y YOUTUBE | Ctrl+P CAPACIDADES | F12 INICIO' 'Gray'
                Write-At 0 8 ('=' * $w) 'DarkGreen'
                $promptRow=9
            }
            $shown=$buffer
            if($shown.Length -gt ($w-19)){$shown=$shown.Substring($shown.Length-($w-19))}
            $cursor=if($tick%12 -lt 6){'_'}else{' '}
            Write-At 0 $promptRow ('NEXUS@SYSTEM > '+$shown+$cursor) $script:tone
            for($y=$promptRow+1;$y -lt [Math]::Min($h-1,$promptRow+16);$y++){Write-At 0 $y $rainRows[($y-$promptRow-1)%8] 'DarkGreen'}
            while([Console]::KeyAvailable){
                $k=[Console]::ReadKey($true)
                $shortcut=Get-NexusPresentationShortcut $k.Key ([bool]($k.Modifiers -band [ConsoleModifiers]::Control)) ([bool]($k.Modifiers -band [ConsoleModifiers]::Shift)) ([bool]($k.Modifiers -band [ConsoleModifiers]::Alt))
                if($shortcut){return $shortcut}
                switch($k.Key){
                    'Enter' {return $buffer}
                    'Backspace' {if($buffer.Length){$buffer=$buffer.Substring(0,$buffer.Length-1)}}
                    'Escape' {$buffer=''}
                    'F1' {return 'help'}
                    'F2' {return 'auto'}
                    'F3' {return 'live'}
                    'F4' {return 'panel'}
                    'F5' {return 'mission'}
                    'F6' {return 'ai'}
                    'F7' {return 'palette'}
                    'F8' {return 'desktop'}
                    'F9' {return 'aistudio'}
                    'F10' {return 'ivanguys'}
                    'F12' {return ''}
                    'Tab' {
                        if($buffer -and $buffer -notmatch '\s'){
                            $suggest=@($script:catalog|Where-Object {$_.Name.StartsWith($buffer,[StringComparison]::OrdinalIgnoreCase)}|Select-Object -First 1)
                            if($suggest.Count){$buffer=$suggest[0].Name}
                        }
                    }
                    'UpArrow' {if($index -gt 0){$index--; $buffer=$script:history[$index]}}
                    'DownArrow' {if($index -lt $script:history.Count-1){$index++;$buffer=$script:history[$index]}else{$index=$script:history.Count;$buffer=''}}
                    default {if(-not [char]::IsControl($k.KeyChar) -and $buffer.Length -lt 240){$buffer+=$k.KeyChar}}
                }
            }
            $tick++;Start-Sleep -Milliseconds $script:delay
        }
    }finally{try{[Console]::CursorVisible=$oldCursor}catch{}}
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
            if($script:language -ne 'es'){Write-Host ('     EN: '+$e.EN) -ForegroundColor White}
            if($script:language -ne 'en'){Write-Host ('     ES: '+$e.ES) -ForegroundColor Gray}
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
if($env:NEXUS_MODE -eq '--cloudtest'){
    $items=@(Get-NexusCloudFeed)
    if(!($items|Where-Object {$_.Title -eq 'Bienvenido a NEXUS Universe' -and $_.Status -eq 'online'})){throw 'Live public cloud feed did not return editorial welcome'}
    Write-Host '[PASS] Live public Supabase feed retrieved via Nexus Windows client'
    return
}
if($env:NEXUS_MODE -eq '--selftest'){Invoke-NexusSelfTest;return}
if($env:NEXUS_MODE -eq '--uitest'){Show-NexusDesktop 'home' -Test;Show-NexusUploadCenter -Test;Show-NexusCapabilities -Test;return}
$oldFg=$Host.UI.RawUI.ForegroundColor
$oldBg=$Host.UI.RawUI.BackgroundColor
$oldTitle=$Host.UI.RawUI.WindowTitle
try {
    $Host.UI.RawUI.BackgroundColor='Black'
    $Host.UI.RawUI.ForegroundColor=$script:tone
    $Host.UI.RawUI.WindowTitle='NEXUS MATRIX OS '+$script:version+' | '+$script:catalog.Count+' COMMANDS'
    if($script:catalog.Count -ne 666 -or $script:lookup.Count -ne 666){throw 'Catalog integrity error'}
    $script:queuedCommand=''
    $script:homeRequested=$false
    Start-NexusBoot
    while($true){
        $script:homeRequested=$false
        try {
        if($script:queuedCommand){$line=$script:queuedCommand;$script:queuedCommand=''}else{$line=Read-Nexus}
        Stop-NexusDashboard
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
        if($script:language -ne 'es'){Write-Host ('EN: '+$e.EN)}
        if($script:language -ne 'en'){Write-Host ('ES: '+$e.ES)}
        Write-Host ''
        try {
            if($e.Class){Invoke-Field $e | Out-Host}
            elseif($name -eq 'about'){Paint ('NEXUS MATRIX OS '+$script:version+' - Windows diagnostic shell');Write-Host 'Not a standalone OS / No es un sistema operativo independiente.';Write-Host 'Diagnostics; changes require consent. Hardware support varies. / Diagnostico; los cambios requieren permiso. Compatibilidad variable.'}
            elseif($name -eq 'stats'){$script:catalog | Group-Object Category | Sort-Object Count -Descending | Format-Table Name,Count | Out-Host;Paint ('TOTAL: '+$script:catalog.Count)}
            elseif($name -eq 'speed'){switch($argText.ToLowerInvariant()){'slow'{$script:delay=130};'normal'{$script:delay=60};'fast'{$script:delay=25};default{Paint 'speed slow | normal | fast' Yellow}};Paint ('Frame delay / Intervalo: '+$script:delay+' ms')}
            elseif($name -eq 'theme'){switch($argText.ToLowerInvariant()){'green'{$script:tone='Green'};'cyan'{$script:tone='Cyan'};'amber'{$script:tone='Yellow'};default{Paint 'theme green | cyan | amber' Yellow}};Paint ('Theme / Tema: '+$script:tone)}
            elseif($name -eq 'lang'){if($argText -in @('es','en','both')){$script:language=$argText;Paint ('Language / Idioma: '+$script:language)}else{Paint 'lang es | en | both' Yellow}}
            elseif($name -eq 'calc'){Invoke-Calc $argText | Out-Host}
            else{& $e.Action | Out-Host}
        }catch{if($script:homeRequested){throw};Paint ('Unavailable / No disponible: '+$_.Exception.Message) Yellow}
        if(!$script:queuedCommand -and !$script:homeRequested){Write-Host '';[void](Read-Host 'Enter o F12 para volver al inicio')}
        }catch{
            if(!$script:homeRequested){throw}
        }finally{
            if($script:homeRequested){$script:queuedCommand='';Stop-NexusDashboard;Clear-Host}
        }
    }
}finally{
    Stop-NexusDashboard
    $Host.UI.RawUI.ForegroundColor=$oldFg
    $Host.UI.RawUI.BackgroundColor=$oldBg
    $Host.UI.RawUI.WindowTitle=$oldTitle
}
