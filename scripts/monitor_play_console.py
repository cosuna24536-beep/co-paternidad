"""
Monitor de CoParenting MX en Google Play Console.
Muestra estado de tracks, métricas de instalaciones y anomalías.

Uso:
    python scripts/monitor_play_console.py
    python scripts/monitor_play_console.py --meses 3   # últimos N meses
"""

import sys
import csv
import io
import gzip
import argparse
from datetime import datetime, timezone
from dateutil.relativedelta import relativedelta

import google.auth
from googleapiclient.discovery import build
from google.oauth2 import service_account
from google.cloud import storage

sys.stdout.reconfigure(encoding="utf-8")

CREDENTIALS_FILE = r"C:\Users\Cesar\.config\gcloud\play-console-mcp-co-paternidad.json"
PACKAGE_NAME     = "com.coparentingmx.app"
GCS_BUCKET_STATS = "pubsite_prod_7213155014536062598"


def _creds(scopes):
    creds, _ = google.auth.load_credentials_from_file(CREDENTIALS_FILE, scopes=scopes)
    return creds


def mostrar_tracks():
    creds   = _creds(["https://www.googleapis.com/auth/androidpublisher"])
    service = build("androidpublisher", "v3", credentials=creds)
    edit    = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
    try:
        tracks = service.edits().tracks().list(
            packageName=PACKAGE_NAME, editId=edit["id"]
        ).execute()
        print("=== TRACKS EN GOOGLE PLAY CONSOLE ===")
        for t in tracks.get("tracks", []):
            releases = t.get("releases", [])
            if not releases:
                continue
            print(f"\n[Track: {t['track']}]")
            for r in releases:
                print(f"  • Release  : {r.get('name')}")
                print(f"  • Versiones: {r.get('versionCodes')}")
                print(f"  • Estado   : {r.get('status')}")
                if r.get("userFraction"):
                    print(f"  • Despliegue: {r['userFraction'] * 100:.0f}%")
    finally:
        try:
            service.edits().delete(packageName=PACKAGE_NAME, editId=edit["id"]).execute()
        except Exception:
            pass


def _leer_csv_gcs(blob):
    """Descarga y decodifica un CSV de Play Console (gzip o plain, UTF-16/UTF-8)."""
    data = blob.download_as_bytes()
    try:
        data = gzip.decompress(data)
    except Exception:
        pass
    # Play Console exporta UTF-16 LE con BOM (FF FE) o UTF-8 con BOM (EF BB BF)
    for enc in ("utf-16", "utf-8-sig", "utf-8"):
        try:
            return data.decode(enc)
        except (UnicodeDecodeError, LookupError):
            continue
    return data.decode("latin-1")


def _mes_label(year, month):
    return f"{year:04d}-{month:02d}"


def metricas_instalaciones(num_meses=3):
    creds_sa = service_account.Credentials.from_service_account_file(
        CREDENTIALS_FILE,
        scopes=["https://www.googleapis.com/auth/devstorage.read_only"],
    )
    client = storage.Client(credentials=creds_sa)
    bucket = client.bucket(GCS_BUCKET_STATS)

    hoy     = datetime.now(timezone.utc)
    totales = {}   # mes -> {installs, uninstalls, activos_max, updates}

    for i in range(num_meses - 1, -1, -1):
        fecha = hoy - relativedelta(months=i)
        ym    = f"{fecha.year:04d}{fecha.month:02d}"
        label = _mes_label(fecha.year, fecha.month)
        blob_name = f"stats/installs/installs_{PACKAGE_NAME}_{ym}_overview.csv"
        blob = bucket.blob(blob_name)
        if not blob.exists():
            continue
        texto   = _leer_csv_gcs(blob)
        reader  = csv.DictReader(io.StringIO(texto))
        installs   = 0
        uninstalls = 0
        activos_max = 0
        updates    = 0
        for row in reader:
            installs    += int(row.get("Daily Device Installs", 0) or 0)
            uninstalls  += int(row.get("Daily Device Uninstalls", 0) or 0)
            activos_max  = max(activos_max, int(row.get("Active Device Installs", 0) or 0))
            updates     += int(row.get("Update events", 0) or 0)
        totales[label] = dict(
            installs=installs, uninstalls=uninstalls,
            activos_max=activos_max, updates=updates
        )

    print(f"\n=== MÉTRICAS DE INSTALACIONES (últimos {num_meses} meses) ===")
    print(f"{'Mes':<10}  {'Nuevas':>6}  {'Desins':>6}  {'Activos(max)':>12}  {'Updates':>7}")
    print("-" * 50)
    for mes, d in totales.items():
        print(
            f"{mes:<10}  {d['installs']:>6}  {d['uninstalls']:>6}"
            f"  {d['activos_max']:>12}  {d['updates']:>7}"
        )


def mostrar_anomalias():
    creds   = _creds(["https://www.googleapis.com/auth/playdeveloperreporting"])
    service = build("playdeveloperreporting", "v1beta1", credentials=creds)
    try:
        result = service.anomalies().list(parent=f"apps/{PACKAGE_NAME}").execute()
        anomalias = result.get("anomalies", [])
        print(f"\n=== ANOMALÍAS DETECTADAS: {len(anomalias)} ===")
        for a in anomalias:
            print(f"  • {a}")
    except Exception as e:
        print(f"\n[Anomalías] Error: {e}")


def mostrar_frescura_vitals():
    creds   = _creds(["https://www.googleapis.com/auth/playdeveloperreporting"])
    service = build("playdeveloperreporting", "v1beta1", credentials=creds)
    try:
        result = service.vitals().crashrate().get(
            name=f"apps/{PACKAGE_NAME}/crashRateMetricSet"
        ).execute()
        freshnesses = result.get("freshnessInfo", {}).get("freshnesses", [])
        print("\n=== VITALS — FRESCURA DE DATOS ===")
        for f in freshnesses:
            t = f.get("latestEndTime", {})
            print(
                f"  • {f.get('aggregationPeriod'):<8}  último dato: "
                f"{t.get('year')}-{t.get('month', 0):02d}-{t.get('day', 0):02d}"
            )
    except Exception as e:
        print(f"\n[Vitals] Error: {e}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Monitor CoParenting MX — Play Console")
    parser.add_argument("--meses", type=int, default=3, help="Meses hacia atrás para métricas (default: 3)")
    args = parser.parse_args()

    mostrar_tracks()
    metricas_instalaciones(num_meses=args.meses)
    mostrar_anomalias()
    mostrar_frescura_vitals()
