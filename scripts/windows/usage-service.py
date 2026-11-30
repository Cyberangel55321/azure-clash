import json
import os
import threading
import time
from datetime import datetime
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import requests

BASE = os.path.dirname(os.path.abspath(__file__))
CONFIG_PATH = os.path.join(BASE, "config.json")
CACHE_PATH = os.path.join(BASE, "cache", "usage.json")
YAML_PATH = os.path.join(BASE, "azure.yaml")
RULE_YAML_PATH = os.path.join(BASE, "azure-rule.yaml")
LOG_PATH = os.path.join(BASE, "logs", "service.log")

with open(CONFIG_PATH, "r", encoding="utf-8") as fh:
    CONFIG = json.load(fh)

CACHE_LOCK = threading.Lock()
LOG_LOCK = threading.Lock()
REFRESH_LOCK = threading.Lock()


def log(message):
    os.makedirs(os.path.dirname(LOG_PATH), exist_ok=True)
    line = datetime.now().strftime("%Y-%m-%d %H:%M:%S") + " " + message
    with LOG_LOCK:
        with open(LOG_PATH, "a", encoding="utf-8") as fh:
            fh.write(line + "\n")


def month_end_epoch():
    now = datetime.now().astimezone()
    if now.month == 12:
        nxt = now.replace(year=now.year + 1, month=1, day=1, hour=0, minute=0, second=0, microsecond=0)
    else:
        nxt = now.replace(month=now.month + 1, day=1, hour=0, minute=0, second=0, microsecond=0)
    return int(nxt.timestamp())


def load_cache():
    with CACHE_LOCK:
        try:
            with open(CACHE_PATH, "r", encoding="utf-8") as fh:
                return json.load(fh)
        except Exception:
            return None


def save_cache(data):
    os.makedirs(os.path.dirname(CACHE_PATH), exist_ok=True)
    temp_path = CACHE_PATH + ".tmp"
    with CACHE_LOCK:
        with open(temp_path, "w", encoding="utf-8") as fh:
            json.dump(data, fh, ensure_ascii=False, indent=2)
        os.replace(temp_path, CACHE_PATH)


def get_token():
    secret = os.environ.get("AZURE_CLIENT_SECRET")
    if not secret:
        raise RuntimeError("AZURE_CLIENT_SECRET is missing")
    body = {
        "client_id": CONFIG["clientId"],
        "client_secret": secret,
        "scope": "https://management.azure.com/.default",
        "grant_type": "client_credentials",
    }
    url = f"https://login.microsoftonline.com/{CONFIG['tenantId']}/oauth2/v2.0/token"
    r = requests.post(url, data=body, timeout=30)
    r.raise_for_status()
    return r.json()["access_token"]


def query_usage():
    query = {
        "type": "Usage",
        "timeframe": "MonthToDate",
        "dataset": {
            "granularity": "None",
            "aggregation": {
                "totalCost": {"name": "Cost", "function": "Sum"},
                "totalQuantity": {"name": "UsageQuantity", "function": "Sum"},
            },
            "grouping": [
                {"type": "Dimension", "name": "MeterCategory"},
                {"type": "Dimension", "name": "MeterSubcategory"},
                {"type": "Dimension", "name": "Meter"},
                {"type": "Dimension", "name": "UnitOfMeasure"},
            ],
        },
    }
    url = (
        f"https://management.azure.com/subscriptions/{CONFIG['subscriptionId']}"
        "/providers/Microsoft.CostManagement/query?api-version=2023-11-01"
    )
    headers = {"Authorization": "Bearer " + get_token()}
    last_error = None
    for attempt in range(3):
        r = requests.post(url, headers=headers, json=query, timeout=45)
        if r.status_code == 429:
            last_error = "429"
            time.sleep(30 * (attempt + 1))
            continue
        r.raise_for_status()
        payload = r.json()
        columns = [c["name"] for c in payload["properties"]["columns"]]
        rows = payload["properties"]["rows"]
        total_bytes = 0.0
        total_cost = 0.0
        matched = 0
        for row in rows:
            item = dict(zip(columns, row))
            meter = str(item.get("Meter") or "")
            sub = str(item.get("MeterSubcategory") or "")
            category = str(item.get("MeterCategory") or "")
            unit = str(item.get("UnitOfMeasure") or "")
            if (
                category == "Bandwidth"
                and "Data Transfer Out" in meter
                and "Inter-Region" not in sub
                and "Intra Continent" not in sub
                and "GB" in unit
            ):
                total_bytes += float(item.get("UsageQuantity") or 0) * 1024**3
                total_cost += float(item.get("Cost") or 0)
                matched += 1
        return {
            "bytes": int(total_bytes),
            "gb": round(total_bytes / 1024**3, 3),
            "cost": round(total_cost, 4),
            "matched_rows": matched,
            "updated": datetime.now().astimezone().isoformat(timespec="seconds"),
            "source": "Azure Cost Management",
        }
    raise RuntimeError("Cost Management rate limited: " + str(last_error))


def refresh_async():
    if not REFRESH_LOCK.acquire(blocking=False):
        return

    def worker():
        try:
            data = query_usage()
            save_cache(data)
            log(f"updated bytes={data['bytes']} gb={data['gb']} rows={data['matched_rows']}")
        except Exception as exc:
            log("background refresh failed: " + str(exc))
        finally:
            REFRESH_LOCK.release()

    threading.Thread(target=worker, daemon=True).start()


def get_usage():
    cache = load_cache()
    now = time.time()
    if cache:
        try:
            updated = datetime.fromisoformat(cache["updated"]).timestamp()
            if now - updated < CONFIG.get("cacheSeconds", 900):
                return cache
        except Exception:
            pass
        # Serve stale data immediately; refresh in the background so Clash
        # does not time out while Cost Management is rate limited.
        refresh_async()
        stale = dict(cache)
        stale["stale"] = True
        stale["refresh_started"] = True
        return stale
    try:
        data = query_usage()
        save_cache(data)
        log(f"updated bytes={data['bytes']} gb={data['gb']} rows={data['matched_rows']}")
        return data
    except Exception as exc:
        log("query failed: " + str(exc))
        if cache:
            cache = dict(cache)
            cache["stale"] = True
            cache["error"] = str(exc)
            return cache
        raise


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path.split("?")[0] not in ("/", "/azure.yaml", "/azure-rule.yaml"):
            self.send_response(404)
            self.end_headers()
            return
        try:
            usage = get_usage()
            yaml_path = RULE_YAML_PATH if self.path.split("?")[0] == "/azure-rule.yaml" else YAML_PATH
            with open(yaml_path, "rb") as fh:
                body = fh.read()
            header = (
                f"upload=0; download={int(usage['bytes'])}; "
                f"total={int(CONFIG['totalBytes'])}; expire={month_end_epoch()}"
            )
            self.send_response(200)
            self.send_header("Content-Type", "text/yaml; charset=utf-8")
            self.send_header("subscription-userinfo", header)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        except Exception as exc:
            log("response failed: " + str(exc))
            self.send_response(500)
            self.end_headers()

    def log_message(self, fmt, *args):
        log(fmt % args)


if __name__ == "__main__":
    port = int(CONFIG.get("port", 18090))
    log(f"service listening on 127.0.0.1:{port}")
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
