"""Reemplaza las capturas de telefono (es-419) de la ficha de Play Store con el set v1.2.3."""
import os
import sys
import google.auth
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

sys.stdout.reconfigure(encoding='utf-8')

CREDENTIALS_FILE = r"C:\Users\Cesar\.config\gcloud\play-console-mcp-co-paternidad.json"
PACKAGE_NAME = "com.coparentingmx.app"
LANGUAGE = "es-419"
ASSETS_DIR = r"D:\03_Proyectos\co-paternidad\docs\store_assets\v1.2.3_oficiales\android_phone_1080x1920"

creds, _ = google.auth.load_credentials_from_file(
    CREDENTIALS_FILE,
    scopes=["https://www.googleapis.com/auth/androidpublisher"]
)
service = build("androidpublisher", "v3", credentials=creds)

edit = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
edit_id = edit["id"]
print(f"Edit ID: {edit_id}")

try:
    screenshots = sorted(f for f in os.listdir(ASSETS_DIR) if f.endswith(".png"))
    assert len(screenshots) == 6, screenshots

    print("Eliminando capturas anteriores (phoneScreenshots es-419)...")
    service.edits().images().deleteall(
        packageName=PACKAGE_NAME, editId=edit_id, language=LANGUAGE, imageType="phoneScreenshots"
    ).execute()

    for idx, sc in enumerate(screenshots):
        path = os.path.join(ASSETS_DIR, sc)
        res = service.edits().images().upload(
            packageName=PACKAGE_NAME,
            editId=edit_id,
            language=LANGUAGE,
            imageType="phoneScreenshots",
            media_body=MediaFileUpload(path, mimetype="image/png")
        ).execute()
        print(f"  [{idx+1}/6] {sc} -> {res.get('image', {}).get('id')}")

    service.edits().commit(packageName=PACKAGE_NAME, editId=edit_id).execute()
    print("Cambios confirmados en Play Console.")
except Exception:
    service.edits().delete(packageName=PACKAGE_NAME, editId=edit_id).execute()
    raise
