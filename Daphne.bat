@echo off
title Lanceur Daphne / Hypseus Singe

:: Se place dans le dossier exact du fichier .bat cd /d "%~dp0"

:: Exécute le script PowerShell en contournant la restriction d'exécution et en masquant la console
powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0Daphne.ps1"

exit
