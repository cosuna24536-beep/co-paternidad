import sys
import google.auth
from googleapiclient.discovery import build

sys.stdout.reconfigure(encoding='utf-8')

CREDENTIALS_FILE = r"C:\Users\Cesar\.config\gcloud\play-console-mcp-co-paternidad.json"
PACKAGE_NAME = "com.coparentingmx.app"

creds, _ = google.auth.load_credentials_from_file(
    CREDENTIALS_FILE,
    scopes=["https://www.googleapis.com/auth/androidpublisher"]
)
service = build("androidpublisher", "v3", credentials=creds)

edit = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
edit_id = edit["id"]

try:
    tracks = service.edits().tracks().list(packageName=PACKAGE_NAME, editId=edit_id).execute()
    print("=== ESTADO DE TRACKS EN GOOGLE PLAY CONSOLE ===")
    for t in tracks.get("tracks", []):
        track_name = t.get("track")
        releases = t.get("releases", [])
        if releases:
            print(f"\n[Track: {track_name}]")
            for r in releases:
                print(f"  • Nombre de release : {r.get('name')}")
                print(f"  • Versión (Codes)   : {r.get('versionCodes')}")
                print(f"  • Estado del release: {r.get('status')}")
                if r.get('userFraction'):
                    print(f"  • Porcentaje despliegue: {r.get('userFraction') * 100}%")

finally:
    try:
        service.edits().delete(packageName=PACKAGE_NAME, editId=edit_id).execute()
    except Exception:
        pass
