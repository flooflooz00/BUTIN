# Lance tous les tests automatiques de BUTIN (sans fenêtre), puis le test réseau à deux.
#
# Usage, depuis le dossier du projet :
#   powershell -ExecutionPolicy Bypass -File tests\lancer_tests.ps1
#
# Chaque test joue une petite partie tout seul et affiche ce qu'il vérifie.
# Le résumé à la fin indique les tests qui ont eu des erreurs de script.

param(
    [string]$Godot = "$env:USERPROFILE\Desktop\Godot_4.7.2\Godot_v4.7.2-stable_win64_console.exe"
)

$projet = Split-Path -Parent $PSScriptRoot
$sortie = Join-Path $env:TEMP "butin_tests"
New-Item -ItemType Directory -Force $sortie | Out-Null
$resume = @()

$tests = @("smoke_test", "guard_test", "crouch_test", "sound_test", "features_test", "piano_test",
           "alarm_test", "bag_test", "dog_test", "upstairs_test", "planque_test", "planque_flow_test", "bijouterie_test", "musee_test", "accueil_test", "entrepot_test", "equipement_test", "tenue_test", "speciaux_test", "yacht_test", "checkup_test", "musique_test")
foreach ($t in $tests) {
    $log = Join-Path $sortie "$t.txt"
    # Chaque test a 4 minutes au maximum : au-delà, il est bloqué et on l'arrête.
    $process = Start-Process $Godot -ArgumentList "--headless", "--path", "`"$projet`"", "-s", "res://tests/$t.gd" `
        -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru -NoNewWindow
    $fini = $process.WaitForExit(240000)
    if (-not $fini) { $process.Kill() }
    Get-Content "$log.err" | Add-Content $log
    Remove-Item "$log.err"
    $erreurs = (Select-String -Path $log -CaseSensitive -Pattern "SCRIPT ERROR|SHADER ERROR|PROBLÈME").Count
    $etat = if (-not $fini) { "BLOQUÉ (arrêté au bout de 4 min), voir $log" } elseif ($erreurs -eq 0) { "OK" } else { "$erreurs erreur(s), voir $log" }
    $resume += "{0,-18} {1}" -f $t, $etat
}

# Tests réseau : un hôte et un invité sur ce même ordinateur.
foreach ($paire in @(@("reseau", "net_host", "net_client"), @("balance", "net_balance_host", "net_balance_client"), @("port", "net_port_host", "net_port_client"))) {
    $logHote = Join-Path $sortie "$($paire[1]).txt"
    $logInvite = Join-Path $sortie "$($paire[2]).txt"
    $hote = Start-Process $Godot -ArgumentList "--headless", "--path", "`"$projet`"", "-s", "res://tests/$($paire[1]).gd" `
        -RedirectStandardOutput $logHote -PassThru -NoNewWindow
    Start-Sleep -Seconds 2
    & $Godot --headless --path $projet -s "res://tests/$($paire[2]).gd" *> $logInvite
    $hote.WaitForExit(30000) | Out-Null
    $erreurs = (Select-String -Path $logHote, $logInvite -Pattern "SCRIPT ERROR").Count
    $resume += "{0,-16} {1}" -f $paire[0], $(if ($erreurs -eq 0) { "OK" } else { "$erreurs erreur(s), voir $sortie" })
}

Write-Host ""
Write-Host "=== Résumé des tests BUTIN ==="
$resume | ForEach-Object { Write-Host $_ }
Write-Host "(les détails de chaque test sont dans $sortie)"
