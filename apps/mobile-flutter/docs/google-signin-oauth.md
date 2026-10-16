# Google Sign-In OAuth

Referencia rápida para la configuración de inicio de sesión con Google en CoParenting MX.

## Valores actuales

- Package Android: `com.coparentingmx.app`
- Web Client ID usado por app y backend:
  `711044721382-b7sfr639p6cfklv5cf8grmdckkp7130q.apps.googleusercontent.com`
- Endpoint backend:
  `POST /auth/google`

## SHA-1 importantes

### Debug local

Usar solo para builds locales instalados fuera de Play Store.

- SHA-1:
  `A1:40:BF:FC:AE:0B:97:EC:A6:B2:8B:FF:C6:97:33:4D:AA:E5:7D:69`

Origen:

```powershell
& "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe" -list -v -alias androiddebugkey -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android -keypass android
```

### Google Play App Signing

Usar para usuarios reales que descargan desde Google Play.

- SHA-1:
  `9D:C9:97:AB:48:54:7E:53:7A:C2:E4:66:34:43:4B:8D:B0:99:76:CC`

Origen:

- certificado `deployment_cert.der`
- Play App Signing / certificado de firma de la app

## Regla clave

Si la app se instala desde Play Store, Google Sign-In valida contra la firma de Google Play, no contra el `debug.keystore` local.

## Síntoma ya visto

Error en dispositivo:

- `[16] Account reauth failed`

Causa encontrada:

- cliente OAuth Android configurado con SHA-1 incorrecto
- se estaba usando SHA-1 local/debug en lugar del SHA-1 de Play App Signing para pruebas reales desde Play Store

## Configuración esperada en Google Cloud Console

En `APIs & Services` -> `Credentials`:

1. Cliente OAuth tipo `Web`
   - Client ID:
     `711044721382-b7sfr639p6cfklv5cf8grmdckkp7130q.apps.googleusercontent.com`

2. Cliente OAuth tipo `Android`
   - Package name:
     `com.coparentingmx.app`
   - SHA-1:
     usar el que corresponda al canal de distribución

## Mapa rápido

- Build local debug APK -> SHA-1 debug local
- App instalada desde Google Play -> SHA-1 Play App Signing

## Backend

El backend autoadministrado valida `idToken` con `google-auth-library` y
`audience: GOOGLE_CLIENT_ID`.

Variable confirmada en contenedor:

- `GOOGLE_CLIENT_ID=711044721382-b7sfr639p6cfklv5cf8grmdckkp7130q.apps.googleusercontent.com`

## Checklist si vuelve a fallar

1. Confirmar desde dónde se instaló la app: local o Play Store.
2. Confirmar SHA-1 correcto para ese canal.
3. Verificar cliente OAuth Android con package `com.coparentingmx.app`.
4. Verificar cliente OAuth Web usado por backend y app.
5. Esperar propagación de Google tras cambios.
