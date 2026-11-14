import google.auth
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload
import sys
import os

sys.stdout.reconfigure(encoding='utf-8')

CREDENTIALS_FILE = r'C:\Users\Cesar\.config\gcloud\play-console-mcp-co-paternidad.json'
PACKAGE_NAME = 'com.coparentingmx.app'
MAPPING_FILE = r'D:\03_Proyectos\co-paternidad\apps\mobile-flutter\build\app\outputs\mapping\release\mapping.txt'
VERSION_CODE = 58

creds, _ = google.auth.load_credentials_from_file(
    CREDENTIALS_FILE,
    scopes=['https://www.googleapis.com/auth/androidpublisher']
)
service = build('androidpublisher', 'v3', credentials=creds)

print(f"Verificando mapping.txt: {MAPPING_FILE} ({os.path.getsize(MAPPING_FILE) / 1024 / 1024:.2f} MB)")

edit = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
edit_id = edit['id']
print(f"Edit ID: {edit_id}")

try:
    media = MediaFileUpload(MAPPING_FILE, mimetype='application/octet-stream')
    print(f"Subiendo archivo de desofuscación Proguard para versión {VERSION_CODE}...")
    upload_res = service.edits().deobfuscationfiles().upload(
        packageName=PACKAGE_NAME,
        editId=edit_id,
        apkVersionCode=VERSION_CODE,
        deobfuscationFileType='proguard',
        media_body=media
    ).execute()
    print("Resultado upload deobfuscation:", upload_res)

    print("Haciendo commit del edit...")
    commit_res = service.edits().commit(packageName=PACKAGE_NAME, editId=edit_id).execute()
    print("¡Commit exitoso de mapping.txt!", commit_res)

except Exception as e:
    print("Error:", e)
    try:
        service.edits().delete(packageName=PACKAGE_NAME, editId=edit_id).execute()
    except Exception:
        pass

