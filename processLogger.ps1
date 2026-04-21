$logPath = "D:\work\script\test.txt"
$logicalProcessor = (Get-CimInstance Win32_ComputerSystem).NumberOfLogicalProcessors
$bootTime = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime

$startScriptTime = 240
$stopScriptTime  = 420
$interval = 5

$endTime = (Get-Date).AddSeconds(10) # Pour test hors boucle complete

# Check et création du fichier le cas échéant
if (-not (Test-Path $logPath)) {
    New-Item -Path $logPath -ItemType File -Force | Out-Null
}

# Pour test hors boucle complete
# while ((Get-Date) -lt $endTime) {

# Boucle complète de test en startScriptTime et stopScriptTime par défaut entre 4 et 6 minute
while ($true) {
    
    # Indication pour le log du temps en minutes depuis le boot
    $timeSinceBoot = ((Get-Date) - $bootTime).TotalSeconds

    # Pour bouclé temps qu'on est entre les deux valeur nécessaire pour la boucle complète
    if ($timeSinceBoot -ge $startScriptTime -and $timeSinceBoot -le $stopScriptTime) {

        $logTimeSinceStart = [math]::Round($timeSinceBoot, 0)
        Add-Content -Path $logPath -Value "Début de log $(Get-Date) -- $logTimeSinceStart secondes depuis le boot"

        # Prise initial de la valeur des processus
        $startTakeInterval = Get-Process | Select-Object Id, Name, CPU
        # Interval pour une valeur significative
        Start-Sleep -Seconds $interval
        #Prise de valeur suivante
        $endTakeInterval = Get-Process | Select-Object Id, Name, CPU

        # On compare via id le temps de cpu entre la premiere et la deuxieme mesure puis on crée une liste d'objet custom qui contienne les valeurs de ce comparatif 
        $results = foreach ($process in $endTakeInterval) {
            $oldTakeInterval = $startTakeInterval | Where-Object { $_.Id -eq $process.Id }

            if ($oldTakeInterval -and $null -ne $process.CPU -and $null -ne $oldTakeInterval.CPU) {
                $deltaCpu = $process.CPU - $oldTakeInterval.CPU

                if ($deltaCpu -gt 0) {
                    [PSCustomObject]@{
                        Name       = $process.Name
                        Id         = $process.Id
                        DeltaCPU = [math]::Round($deltaCpu, 3)
                        CPUPercent = [math]::Round((($deltaCpu / $interval) / $logicalProcessor) * 100, 2)
                    }
                }
            }
        }

        # On garde les 5 les plus significatif
        $top5 = $results | Sort-Object DeltaCPU -Descending | Select-Object -First 5

        # Pour chaque élément du top 5 on affiche le résultat
        foreach ($item in $top5) {
            Add-Content -Path $logPath -Value ("Nom={0} | PID={1} | CPU(s)={2} | CPU%={3}" -f $item.Name, $item.Id, $item.DeltaCPU, $item.CPUPercent)
        }

        # Un retour à la ligne entre chaque prise de mesure
        Add-Content -Path $logPath -Value ""
    }

    # Si fin de plage log la fin du script

    elseif ($timeSinceBoot -gt $stopScriptTime) {
        Add-Content -Path $logPath -Value "Fin du script $(Get-Date)"
        break
    }

    # Si pas encore dans la plage attendre

    else {
        Start-Sleep -Seconds 1
    }
}