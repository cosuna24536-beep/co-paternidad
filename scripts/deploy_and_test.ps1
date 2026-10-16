$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
flutter build apk --debug
if ($LASTEXITCODE -eq 0) {
    Write-Host "Instalando en S22..."
    & $adb -s R5CTA0VZZ8B install -r build/app/outputs/flutter-apk/app-debug.apk
    Write-Host "Instalando en A55..."
    & $adb -s RZCXB1WK7MR install -r build/app/outputs/flutter-apk/app-debug.apk
    Write-Host "Reiniciando app en ambos..."
    & $adb -s R5CTA0VZZ8B shell am start -n com.coparentingmx.app/.MainActivity
    & $adb -s RZCXB1WK7MR shell am start -n com.coparentingmx.app/.MainActivity
    Write-Host "Despliegue completado con exito."
} else {
    Write-Error "Fallo en compilacion"
}
