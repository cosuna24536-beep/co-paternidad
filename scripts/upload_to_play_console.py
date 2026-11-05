import os
import sys
import socket
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload
import google.auth

# Establecer timeout amplio de 5 minutos por paquete
socket.setdefaulttimeout(300)

CREDENTIALS_FILE = r"C:\Users\Cesar\.config\gcloud\play-console-mcp-co-paternidad.json"
AAB_PATH = r"D:\03_Proyectos\co-paternidad\apps\mobile-flutter\build\app\outputs\bundle\release\app-release.aab"
PACKAGE_NAME = "com.coparentingmx.app"
TRACK = "production"

print("Iniciando autenticación con Google Play Developer API...")
creds, _ = google.auth.load_credentials_from_file(
    CREDENTIALS_FILE,
    scopes=["https://www.googleapis.com/auth/androidpublisher"]
)
service = build("androidpublisher", "v3", credentials=creds)

print("Creando sesion de edicion en Google Play Console...")
edit = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
edit_id = edit["id"]
print(f"Sesion de edicion creada: ID {edit_id}")

try:
    print(f"Preparando subida por bloques de 4MB para: {AAB_PATH} ({os.path.getsize(AAB_PATH) / 1024 / 1024:.2f} MB)")
    media = MediaFileUpload(
        AAB_PATH,
        mimetype="application/octet-stream",
        chunksize=1024 * 1024 * 4,  # Chunks de 4MB
        resumable=True
    )
    
    upload_request = service.edits().bundles().upload(
        packageName=PACKAGE_NAME,
        editId=edit_id,
        media_body=media
    )

    response = None
    while response is None:
        status, response = upload_request.next_chunk()
        if status:
            print(f"  Subiendo... {int(status.progress() * 100)}% completado")

    version_code = response["versionCode"]
    print(f"AAB subido con exito. VersionCode asignado: {version_code}")

    print(f"Asignando VersionCode {version_code} al track '{TRACK}'...")
    release_data = {
        "track": TRACK,
        "releases": [
            {
                "name": "1.1.1 (51)",
                "versionCodes": [str(version_code)],
                "status": "completed",
                "releaseNotes": [
                    {
                        "language": "es-419",
                        "text": (
                            "• Nuevo Régimen de Custodia: Acuerda esquemas como semanas alternas, 5-2-2-5 o días fijos con total claridad.\n"
                            "• División visual de gastos: Simula y acuerda porcentajes compartidos de manera justa y transparente.\n"
                            "• Turnos en tu pantalla de inicio: Visualiza al instante a quién le corresponde el cuidado hoy.\n"
                            "• Mejoras en la fluidez táctil y mayor rapidez al coordinar acuerdos familiares.\n"
                            "• ¿Tienes dudas o sugerencias? Escríbenos a contacto@caalisolutions.com o déjanos tu valoración."
                        )
                    }
                ]
            }
        ]
    }
    track_result = service.edits().tracks().update(
        packageName=PACKAGE_NAME,
        editId=edit_id,
        track=TRACK,
        body=release_data
    ).execute()
    print("Track actualizado correctamente.")

    print("Confirmando (committing) los cambios en Google Play Console...")
    commit_result = service.edits().commit(
        packageName=PACKAGE_NAME,
        editId=edit_id
    ).execute()
    print("COMPLETADO EXITOSAMENTE:")
    print(commit_result)

except Exception as e:
    print(f"Error durante la subida: {e}")
    try:
        service.edits().delete(packageName=PACKAGE_NAME, editId=edit_id).execute()
        print("Sesion de edicion cancelada limpiamente.")
    except Exception:
        pass
    sys.exit(1)
