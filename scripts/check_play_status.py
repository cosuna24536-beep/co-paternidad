import google.auth
from googleapiclient.discovery import build
import json
import sys

sys.stdout.reconfigure(encoding='utf-8')

CREDENTIALS_FILE = r'C:\Users\Cesar\.config\gcloud\play-console-mcp-co-paternidad.json'
PACKAGE_NAME = 'com.coparentingmx.app'

creds, _ = google.auth.load_credentials_from_file(
    CREDENTIALS_FILE,
    scopes=['https://www.googleapis.com/auth/androidpublisher']
)
service = build('androidpublisher', 'v3', credentials=creds)

edit = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
edit_id = edit['id']

try:
    print('=== TRACKS ===')
    tracks = service.edits().tracks().list(packageName=PACKAGE_NAME, editId=edit_id).execute()
    for t in tracks.get('tracks', []):
        tname = t.get('track')
        print(f"Track: {tname}")
        for r in t.get('releases', []):
            print(f"  Release: {r.get('name')} | Status: {r.get('status')} | VersionCodes: {r.get('versionCodes')}")

    print('\n=== BUNDLES ===')
    bundles = service.edits().bundles().list(packageName=PACKAGE_NAME, editId=edit_id).execute()
    for b in bundles.get('bundles', []):
        print(f"Bundle VersionCode: {b.get('versionCode')} | SHA1: {b.get('sha1')}")

    print('\n=== LISTINGS ===')
    listings = service.edits().listings().list(packageName=PACKAGE_NAME, editId=edit_id).execute()
    for l in listings.get('listings', []):
        print(f"Language: {l.get('language')} | Title: {l.get('title')}")

    print('\n=== IMAGES (es-419) ===')
    for itype in ['icon', 'featureGraphic', 'phoneScreenshots', 'sevenInchScreenshots', 'tenInchScreenshots']:
        imgs = service.edits().images().list(packageName=PACKAGE_NAME, editId=edit_id, language='es-419', imageType=itype).execute()
        count = len(imgs.get('images', []))
        print(f"Image type {itype}: {count}")

finally:
    service.edits().delete(packageName=PACKAGE_NAME, editId=edit_id).execute()

