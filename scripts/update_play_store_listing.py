import os
import sys
import google.auth
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

sys.stdout.reconfigure(encoding='utf-8')

CREDENTIALS_FILE = r"C:\Users\Cesar\.config\gcloud\play-console-mcp-co-paternidad.json"
PACKAGE_NAME = "com.coparentingmx.app"
LANGUAGE = "es-419"
ASSETS_DIR = r"D:\03_Proyectos\co-paternidad\docs\store_assets"

print("Autenticando con Google Play Developer API...")
creds, _ = google.auth.load_credentials_from_file(
    CREDENTIALS_FILE,
    scopes=["https://www.googleapis.com/auth/androidpublisher"]
)
service = build("androidpublisher", "v3", credentials=creds)

print("Creando sesión de edición...")
edit = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
edit_id = edit["id"]
print(f"Sesión creada: Edit ID {edit_id}")

try:
    # 1. Actualizar Textos de la Ficha
    short_desc = "Calendario, gastos compartidos y acuerdos claros para la crianza colaborativa."
    full_desc = """CoParenting MX es la plataforma integral diseñada para facilitar la coordinación, comunicación y administración familiar entre progenitores en esquemas de crianza compartida y custodia.

Nuestra misión es poner el bienestar de tus hijos en el centro, reduciendo la fricción y brindando transparencia en cada acuerdo, evento y gasto diario.

CARACTERÍSTICAS PRINCIPALES:

• CALENDARIO FAMILIAR COMPARTIDO:
Organiza días de custodia, visitas, citas médicas, eventos escolares y actividades extracurriculares en un calendario sincronizado en tiempo real.

• CONTROL DE GASTOS Y FINANZAS CLARAS:
Registra gastos escolares, médicos y del día a día con soporte para comprobantes fotográficos o en PDF. Calcula saldos y aportaciones de manera justa y transparente entre ambas partes.

• COMUNICACIÓN Y ACUERDOS ESTRUCTURADOS:
Canaliza peticiones de cambios de horario, revisiones de gastos y permisos de forma ordenada, neutral y con trazabilidad verificable para ambas partes.

• ASISTENTE INTELIGENTE DE CRIANZA:
Orientación de comunicación neutral diseñada para ayudarte a redactar mensajes constructivos, libres de confrontación y enfocados 100% en el interés superior de los menores.

• EXPEDIENTE Y DATOS DE EMERGENCIA:
Ten a la mano información médica crucial, alergias, contactos de pediatras y documentos escolares para actuar de inmediato ante cualquier eventualidad.

• PRIVACIDAD Y SEGURIDAD FAMILIAR:
Toda la información viaja protegida con cifrado seguro en tránsito. Tus documentos familiares y registros permanecen estrictamente confidenciales.

Descarga CoParenting MX y transforma la corresponsabilidad parental en un proceso organizado, armónico y seguro para tu familia."""

    print("Actualizando textos de la ficha (Listing)...")
    listing_body = {
        "title": "CoParenting MX",
        "shortDescription": short_desc,
        "fullDescription": full_desc,
        "video": ""
    }
    listing_res = service.edits().listings().update(
        packageName=PACKAGE_NAME,
        editId=edit_id,
        language=LANGUAGE,
        body=listing_body
    ).execute()
    print("Listing actualizado exitosamente.")

    # 2. Actualizar Icono
    icon_path = os.path.join(ASSETS_DIR, "01_icono_512x512.png")
    if os.path.exists(icon_path):
        print(f"Subiendo ícono: {icon_path}...")
        service.edits().images().deleteall(
            packageName=PACKAGE_NAME, editId=edit_id, language=LANGUAGE, imageType="icon"
        ).execute()
        service.edits().images().upload(
            packageName=PACKAGE_NAME,
            editId=edit_id,
            language=LANGUAGE,
            imageType="icon",
            media_body=MediaFileUpload(icon_path, mimetype="image/png")
        ).execute()
        print("Ícono subido exitosamente.")

    # 3. Actualizar Feature Graphic
    fg_path = os.path.join(ASSETS_DIR, "02_grafico_funciones_1024x500.png")
    if os.path.exists(fg_path):
        print(f"Subiendo Feature Graphic: {fg_path}...")
        service.edits().images().deleteall(
            packageName=PACKAGE_NAME, editId=edit_id, language=LANGUAGE, imageType="featureGraphic"
        ).execute()
        service.edits().images().upload(
            packageName=PACKAGE_NAME,
            editId=edit_id,
            language=LANGUAGE,
            imageType="featureGraphic",
            media_body=MediaFileUpload(fg_path, mimetype="image/png")
        ).execute()
        print("Feature Graphic subido exitosamente.")

    # 4. Actualizar Capturas de Pantalla (Phone Screenshots)
    screenshots = [
        "03_screenshot_calendario.png",
        "04_screenshot_chat_ia.png",
        "05_screenshot_gastos.png",
        "06_screenshot_actividades.png"
    ]
    
    print("Eliminando capturas viejas...")
    service.edits().images().deleteall(
        packageName=PACKAGE_NAME, editId=edit_id, language=LANGUAGE, imageType="phoneScreenshots"
    ).execute()

    for idx, sc in enumerate(screenshots):
        sc_path = os.path.join(ASSETS_DIR, sc)
        if os.path.exists(sc_path):
            print(f"Subiendo captura [{idx+1}/{len(screenshots)}]: {sc}...")
            upload_res = service.edits().images().upload(
                packageName=PACKAGE_NAME,
                editId=edit_id,
                language=LANGUAGE,
                imageType="phoneScreenshots",
                media_body=MediaFileUpload(sc_path, mimetype="image/png")
            ).execute()
            print(f"  Captura {sc} subida con ID: {upload_res.get('image', {}).get('id')}")

    # 5. Confirmar cambios (Commit)
    print("Confirmando cambios en Google Play Console...")
    commit_res = service.edits().commit(
        packageName=PACKAGE_NAME,
        editId=edit_id
    ).execute()
    print("¡FICHA DE PLAY STORE ACTUALIZADA EXITOSAMENTE!")
    print(commit_res)

except Exception as e:
    print(f"ERROR actualizando ficha: {e}")
    try:
        service.edits().delete(packageName=PACKAGE_NAME, editId=edit_id).execute()
        print("Sesión cancelada.")
    except Exception:
        pass
    sys.exit(1)
