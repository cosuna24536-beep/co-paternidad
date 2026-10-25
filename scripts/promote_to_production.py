import sys
import socket
import google.auth
from googleapiclient.discovery import build

socket.setdefaulttimeout(300)

CREDENTIALS_FILE = r"C:\Users\Cesar\.config\gcloud\play-console-mcp-co-paternidad.json"
PACKAGE_NAME = "com.coparentingmx.app"
TARGET_TRACK = "production"
VERSION_CODE = "46"
RELEASE_NAME = "1.0.24 (46)"
RELEASE_NOTES_ES = "Mejoras de estabilidad y rendimiento en la navegación, optimización en la visualización de sombras de la interfaz y refinamiento de transiciones de pantalla."

print("Iniciando autenticación con Google Play Developer API...")
creds, _ = google.auth.load_credentials_from_file(
    CREDENTIALS_FILE,
    scopes=["https://www.googleapis.com/auth/androidpublisher"]
)
service = build("androidpublisher", "v3", credentials=creds)

print("Creando sesión de edición en Google Play Console...")
edit = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
edit_id = edit["id"]
print(f"Sesión creada: ID {edit_id}")

try:
    print(f"Asignando versión {VERSION_CODE} ({RELEASE_NAME}) al track '{TARGET_TRACK}'...")
    release_data = {
        "track": TARGET_TRACK,
        "releases": [
            {
                "name": RELEASE_NAME,
                "versionCodes": [VERSION_CODE],
                "status": "completed",
                "releaseNotes": [
                    {
                        "language": "es-419",
                        "text": RELEASE_NOTES_ES
                    }
                ]
            }
        ]
    }

    track_result = service.edits().tracks().update(
        packageName=PACKAGE_NAME,
        editId=edit_id,
        track=TARGET_TRACK,
        body=release_data
    ).execute()
    print("Track de producción actualizado.")

    # También actualizamos el track alpha para mantener consistencia
    print(f"Actualizando también track 'alpha'...")
    service.edits().tracks().update(
        packageName=PACKAGE_NAME,
        editId=edit_id,
        track="alpha",
        body={
            "track": "alpha",
            "releases": [
                {
                    "name": RELEASE_NAME,
                    "versionCodes": [VERSION_CODE],
                    "status": "completed",
                    "releaseNotes": [
                        {
                            "language": "es-419",
                            "text": RELEASE_NOTES_ES
                        }
                    ]
                }
            ]
        }
    ).execute()
    print("Track alpha actualizado.")

    print("Confirmando (committing) los cambios en Google Play Console...")
    commit_result = service.edits().commit(
        packageName=PACKAGE_NAME,
        editId=edit_id
    ).execute()
    print("¡VERSIÓN 46 LIBERADA A PRODUCCIÓN EXITOSAMENTE!")
    print(commit_result)

except Exception as e:
    print(f"Error al liberar a producción: {e}")
    try:
        service.edits().delete(packageName=PACKAGE_NAME, editId=edit_id).execute()
        print("Edición cancelada limpiamente.")
    except Exception:
        pass
    sys.exit(1)
