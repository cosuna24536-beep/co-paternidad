---
name: deploy-local
description: Compila APK debug e instala en Samsung S22 y A55 vía ADB. Usa cuando quieras probar un cambio en los dispositivos físicos conectados.
disable-model-invocation: true
---

Ejecuta el script de despliegue local desde la carpeta de Flutter:

```powershell
cd apps/mobile-flutter
powershell -File ../../scripts/deploy_and_test.ps1
```

Espera el mensaje "Despliegue completado con éxito." para confirmar.

Si ADB no encuentra los dispositivos, verifica con:
```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb devices
```

IDs de dispositivos conocidos:
- Samsung Galaxy S22: R5CTA0VZZ8B
- Samsung Galaxy A55: RZCXB1WK7MR
