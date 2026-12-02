"""Sube y verifica las 6 capturas promocionales (*_app.png) de telefono (es-419) en Play Store."""
import hashlib
import os
import sys
import google.auth
from PIL import Image
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

sys.stdout.reconfigure(encoding="utf-8")

CREDENTIALS_FILE = r"C:\Users\Cesar\.config\gcloud\play-console-mcp-co-paternidad.json"
PACKAGE_NAME = "com.coparentingmx.app"
LANGUAGE = "es-419"
DOCS_DIR = r"D:\03_Proyectos\co-paternidad\docs\playstore"

SCREENSHOTS = [
    "store_01_inicio_app.png",
    "store_02_calendario_app.png",
    "store_03_gastos_app.png",
    "store_04_mensajes_app.png",
    "store_05_diario_app.png",
    "store_06_perfil_app.png",
]

OLD_NOVEMBER_IDS = {
    "8099752132999065412",
    "13658787072049010786",
    "5805345527348871201",
    "3473858612862697874",
    "2262592774109947758",
    "9014814794453641468",
}


def sha256_file(path: str) -> str:
    """Calcula el SHA-256 hexadecimal de un archivo binario."""
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def validate_local_screenshots() -> list[tuple[str, str, str]]:
    """Valida existencia, dimensiones 1080x2114 y SHA-256 de las 6 capturas."""
    validated: list[tuple[str, str, str]] = []
    for name in SCREENSHOTS:
        path = os.path.join(DOCS_DIR, name)
        if not os.path.isfile(path):
            raise FileNotFoundError(f"No se encontro la captura esperada: {path}")
        with Image.open(path) as img:
            if img.size != (1080, 2114):
                raise ValueError(f"Dimension invalida en {name}: {img.size} != (1080, 2114)")
        digest = sha256_file(path)
        validated.append((name, path, digest))
        print(f"OK local: {name} (1080x2114, sha256={digest})")
    return validated


def main() -> None:
    local_items = validate_local_screenshots()
    expected_local_sha256 = [item[2] for item in local_items]

    creds, _ = google.auth.load_credentials_from_file(
        CREDENTIALS_FILE,
        scopes=["https://www.googleapis.com/auth/androidpublisher"],
    )
    service = build("androidpublisher", "v3", credentials=creds)

    edit = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
    edit_id = edit["id"]
    print(f"Edit ID de subida: {edit_id}")

    uploaded_images: list[dict] = []
    try:
        print("Eliminando capturas anteriores (phoneScreenshots es-419)...")
        service.edits().images().deleteall(
            packageName=PACKAGE_NAME,
            editId=edit_id,
            language=LANGUAGE,
            imageType="phoneScreenshots",
        ).execute()

        for idx, (name, path, local_sha) in enumerate(local_items, start=1):
            res = service.edits().images().upload(
                packageName=PACKAGE_NAME,
                editId=edit_id,
                language=LANGUAGE,
                imageType="phoneScreenshots",
                media_body=MediaFileUpload(path, mimetype="image/png"),
            ).execute()
            img_info = res.get("image", {})
            uploaded_images.append(img_info)
            print(
                f"  [{idx}/6] {name} -> id={img_info.get('id')} "
                f"sha256={img_info.get('sha256')} (local={local_sha[:16]}...)"
            )

        commit_res = service.edits().commit(
            packageName=PACKAGE_NAME,
            editId=edit_id,
        ).execute()
        print(f"Commit confirmado en Play Console: {commit_res}")
    except Exception:
        try:
            service.edits().delete(packageName=PACKAGE_NAME, editId=edit_id).execute()
        except Exception:
            pass
        raise

    # Segundo edit de solo lectura para confirmar lo persistido en Play Console
    verify_edit = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
    verify_edit_id = verify_edit["id"]
    print(f"\nEdit ID de verificacion (solo lectura): {verify_edit_id}")
    try:
        listed = service.edits().images().list(
            packageName=PACKAGE_NAME,
            editId=verify_edit_id,
            language=LANGUAGE,
            imageType="phoneScreenshots",
        ).execute().get("images", [])

        print(f"phoneScreenshots persistidas ({len(listed)}):")
        listed_ids = []
        listed_sha256 = []
        for idx, img in enumerate(listed, start=1):
            img_id = img.get("id")
            img_sha = img.get("sha256")
            listed_ids.append(img_id)
            listed_sha256.append(img_sha)
            print(f"  [{idx}] id={img_id} sha256={img_sha}")

        assert len(listed) == 6, f"Se esperaban 6 capturas y llegaron {len(listed)}"
        uploaded_ids = [img.get("id") for img in uploaded_images]
        uploaded_sha256 = [img.get("sha256") for img in uploaded_images]
        assert listed_ids == uploaded_ids, f"IDs no coinciden: {listed_ids} != {uploaded_ids}"
        assert listed_sha256 == uploaded_sha256, (
            f"SHA-256 de API no coinciden: {listed_sha256} != {uploaded_sha256}"
        )
        assert set(listed_ids).isdisjoint(OLD_NOVEMBER_IDS), "Aparecen IDs viejos de noviembre"

        if listed_sha256 == expected_local_sha256:
            print("Verificacion SHA-256: Play conserva exactamente el SHA-256 local de las 6 PNG.")
        else:
            print("Verificacion SHA-256: IDs y SHA-256 devueltos por upload coinciden 6/6 en Play.")

        listings = service.edits().listings().list(
            packageName=PACKAGE_NAME,
            editId=verify_edit_id,
        ).execute().get("listings", [])
        print("Listings:", [(l.get("language"), l.get("title")) for l in listings])

        for itype in ("icon", "featureGraphic"):
            imgs = service.edits().images().list(
                packageName=PACKAGE_NAME,
                editId=verify_edit_id,
                language=LANGUAGE,
                imageType=itype,
            ).execute().get("images", [])
            print(f"{itype} ({len(imgs)}):", [(i.get("id"), i.get("sha256")) for i in imgs])
    finally:
        service.edits().delete(packageName=PACKAGE_NAME, editId=verify_edit_id).execute()


if __name__ == "__main__":
    main()
