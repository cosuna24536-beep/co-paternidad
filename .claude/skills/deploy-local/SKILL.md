---
name: deploy-local
description: Compila APK debug e instala en Samsung S22 y A55 vía ADB. Usa cuando quieras probar un cambio en los dispositivos físicos conectados. Solo APK debug: nunca compila AAB ni publica en Play Store.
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

## Límites (regla del dueño del repo)

- Este skill solo compila APK **debug** e instala en los dispositivos físicos por ADB. Eso se puede hacer automáticamente, sin pedir permiso cada vez.
- **Nunca** compiles un AAB (release) ni subas nada a Play Store producción sin preguntarle primero a Cesar y esperar su autorización explícita.
