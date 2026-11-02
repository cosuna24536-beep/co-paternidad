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
    title = "CoParenting MX – Custodia Compartida"
    short_desc = "Agenda de custodia, gastos y acuerdos entre dos hogares. Con asistente de IA."
    full_desc = """Organiza la crianza compartida sin conflictos. CoParenting MX es la app para madres, padres y tutores que coordinan custodia, gastos y comunicación entre dos hogares.

Todo lo que tu familia necesita en un solo lugar, con trazabilidad verificable y privacidad total.

─────────────────────────────────────────
📅 CALENDARIO DE CUSTODIA Y VISITAS
─────────────────────────────────────────
Agenda días de custodia, citas médicas, actividades escolares y extracurriculares. Sincronizado en tiempo real para ambos progenitores.

─────────────────────────────────────────
💰 GASTOS COMPARTIDOS TRANSPARENTES
─────────────────────────────────────────
Registra cada gasto: escuela, médico, ropa, actividades. Adjunta comprobantes fotográficos o en PDF. Calcula saldos y liquidaciones 50/50 o proporcionales, sin discusiones.

─────────────────────────────────────────
🤖 ASISTENTE DE IA PARA LA CRIANZA
─────────────────────────────────────────
Redacta mensajes en tono neutral, recibe orientación para manejar situaciones difíciles y mantén la comunicación enfocada en el bienestar de tus hijos.

─────────────────────────────────────────
🩺 EXPEDIENTE MÉDICO FAMILIAR
─────────────────────────────────────────
Alergias, vacunas, tipo de sangre, contactos de pediatras y documentos escolares siempre disponibles para ambos padres en cualquier emergencia.

─────────────────────────────────────────
📖 DIARIO DE CRECIMIENTO COMPARTIDO
─────────────────────────────────────────
Guarda fotos, notas y momentos importantes. Comparte recuerdos del crecimiento de tus hijos con el otro progenitor.

─────────────────────────────────────────
📄 REPORTES Y ACUERDOS EN PDF
─────────────────────────────────────────
Genera reportes de gastos y eventos con firma hash SHA-256. Documentación ordenada para mediaciones o juzgados familiares.

─────────────────────────────────────────
🔒 PRIVACIDAD Y SEGURIDAD
─────────────────────────────────────────
Toda la información viaja cifrada. Tus registros son estrictamente confidenciales. Sin anuncios en ningún plan.

─────────────────────────────────────────
💳 PLANES FAMILIARES
─────────────────────────────────────────
• Gratis: Coordinación básica, sin anuncios.
• Esencial ($69/mes): Herramientas completas + 10 consultas de IA al mes. Prueba 14 días.
• Plus IA ($139/mes o $999/año): Hasta 25 consultas de IA al mes. Prueba 10 días.

Una suscripción cubre a toda la familia.

CoParenting MX no es un sustituto de asesoría legal, médica ni terapéutica."""

    print("Actualizando textos de la ficha (Listing)...")
    listing_body = {
        "title": title,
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
