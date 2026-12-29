# La misma tarea, con la gráfica marcando 94 % en todo lo que se llame llama-server: para ver si se aparta de sí misma y sí de otra
param([string]$Donde, [switch]$Servicio)
function Get-CimInstance {
    if ($args[0] -eq 'Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine') { Get-Process llama-server -ErrorAction SilentlyContinue | ForEach-Object { [pscustomobject]@{ Name = "pid_$($_.Id)_luid_0_phys_0_eng_0_engtype_3D"; UtilizationPercentage = 94 } }; return }
    CimCmdlets\Get-CimInstance @args
}
. "$Donde\programa\nuestro\instalar.ps1" -Servicio -Prueba
