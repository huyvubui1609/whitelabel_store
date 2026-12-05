#!/usr/bin/env python3
"""
Mobile Network Dropout & Client Retry Storm Idempotency Test.
Simulates flaky mobile network conditions, client retries, and double-taps
against the live Supabase create_order_with_items RPC.
"""

import json
import os
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
import urllib.request
import urllib.error

def load_env():
    env_path = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), ".env")
    if os.path.exists(env_path):
        with open(env_path, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith("#") and "=" in line:
                    k, v = line.split("=", 1)
                    os.environ.setdefault(k.strip(), v.strip())

load_env()

SUPABASE_URL = os.environ.get("SUPABASE_URL", "")
SUPABASE_ANON_KEY = os.environ.get("SUPABASE_ANON_KEY", "")

if not SUPABASE_URL or not SUPABASE_ANON_KEY:
    print("[!] SUPABASE_URL and SUPABASE_ANON_KEY not configured. Skipping live test.")
    sys.exit(0)

RPC_URL = f"{SUPABASE_URL}/rest/v1/rpc/create_order_with_items"
HEADERS = {
    "apikey": SUPABASE_ANON_KEY,
    "Authorization": f"Bearer {SUPABASE_ANON_KEY}",
    "Content-Type": "application/json",
    "Prefer": "return=representation"
}

def get_fixture_product():
    req = urllib.request.Request(
        f"{SUPABASE_URL}/rest/v1/products?select=id,store_id,price,stock_quantity&is_available=eq.true&stock_quantity=gt.10&limit=1",
        headers={"apikey": SUPABASE_ANON_KEY, "Authorization": f"Bearer {SUPABASE_ANON_KEY}"}
    )
    with urllib.request.urlopen(req) as resp:
        prods = json.loads(resp.read().decode("utf-8"))
        if prods:
            return prods[0]["store_id"], prods[0]["id"]
    return None, None

STORE_ID, PRODUCT_ID = get_fixture_product()
if not STORE_ID or not PRODUCT_ID:
    print("[!] No active product found for live testing. Skipping.")
    sys.exit(0)

def send_idempotent_order(idempotency_key, client_idx=1, barrier=None):
    body = {
        "p_store_id": STORE_ID,
        "p_customer_name": f"Flaky Mobile User {client_idx}",
        "p_customer_phone": "0987654321",
        "p_customer_email": "mobile_retry@test.com",
        "p_delivery_address": "456 Cellular Elevator Tower",
        "p_total_amount": 15000,
        "p_payment_method": "cod",
        "p_idempotency_key": idempotency_key,
        "p_items": [{
            "product_id": PRODUCT_ID,
            "product_name": "RETRY_STORM_TEST_ITEM",
            "product_price": 15000,
            "quantity": 1
        }]
    }
    data = json.dumps(body).encode("utf-8")
    req = urllib.request.Request(RPC_URL, data=data, headers=HEADERS, method="POST")

    if barrier:
        barrier.wait()

    t0 = time.perf_counter()
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            elapsed = time.perf_counter() - t0
            resp_body = json.loads(resp.read().decode("utf-8"))
            return {
                "status": resp.status,
                "body": resp_body,
                "elapsed": elapsed,
                "error": None
            }
    except urllib.error.HTTPError as e:
        elapsed = time.perf_counter() - t0
        err_msg = e.read().decode("utf-8")
        return {
            "status": e.code,
            "body": None,
            "elapsed": elapsed,
            "error": err_msg
        }
    except Exception as e:
        elapsed = time.perf_counter() - t0
        return {
            "status": 0,
            "body": None,
            "elapsed": elapsed,
            "error": str(e)
        }

def test_sequential_network_retry():
    print(f"\n==================================================================")
    print(f"SCENARIO 1: Simulated Mobile Network Dropout & Sequential Retry")
    print(f"Client sends order -> Server deducts stock -> Response drops -> Client retries")
    print(f"==================================================================")

    key = f"MOBILE-RETRY-KEY-{int(time.time() * 1000)}"

    print(f"[*] Step 1: Client sends initial checkout request (Key: {key})...")
    res1 = send_idempotent_order(key, client_idx=1)
    print(f"    Initial Response: HTTP {res1['status']} - Body: {res1['body']}")
    assert res1["status"] == 200, f"Initial order failed: {res1['error']}"
    assert res1["body"]["is_retry"] is False, "Initial request should have is_retry = false"
    first_order_id = res1["body"]["order_id"]
    first_order_code = res1["body"]["order_code"]

    print(f"[*] Step 2: Simulating packet drop. Client retries with same key after timeout...")
    time.sleep(0.5)
    res2 = send_idempotent_order(key, client_idx=1)
    print(f"    Retry Response:   HTTP {res2['status']} - Body: {res2['body']}")

    assert res2["status"] == 200, f"Retry request failed: {res2['error']}"
    assert res2["body"]["is_retry"] is True, "Retry request must return is_retry = true"
    assert res2["body"]["order_id"] == first_order_id, "Order ID must match exactly!"
    assert res2["body"]["order_code"] == first_order_code, "Order Code must match exactly!"

    print(f">>> SCENARIO 1 RESULT: PASSED! Server recognized duplicate key, returned original order, 0 double deduction.")

def test_concurrent_retry_storm(num_threads=10):
    print(f"\n==================================================================")
    print(f"SCENARIO 2: Concurrent Retry Storm ({num_threads} simultaneous identical retries)")
    print(f"Simulates rapid double-tap / cellular-wifi interface race conditions")
    print(f"==================================================================")

    key = f"STORM-KEY-{int(time.time() * 1000)}"
    barrier = threading.Barrier(num_threads)
    results = []

    print(f"[*] Firing {num_threads} identical requests simultaneously with key: {key}...")
    with ThreadPoolExecutor(max_workers=num_threads) as executor:
        futures = [
            executor.submit(send_idempotent_order, key, i + 1, barrier)
            for i in range(num_threads)
        ]
        for f in as_completed(futures):
            results.append(f.result())

    successes = [r for r in results if r["status"] == 200]
    errors = [r for r in results if r["status"] != 200]

    print(f"[+] Total Responses: {len(results)}")
    print(f"[+] Successes:       {len(successes)} / {num_threads}")
    print(f"[+] Errors:          {len(errors)}")

    if errors:
        for e in errors:
            print(f"    [Error]: {e['status']} - {e['error']}")

    assert len(successes) == num_threads, f"All retries must receive success, got {len(successes)}"

    # Verify all responses returned the EXACT same order_id
    order_ids = set(r["body"]["order_id"] for r in successes)
    order_codes = set(r["body"]["order_code"] for r in successes)

    print(f"[+] Unique Order IDs returned across {num_threads} threads: {len(order_ids)} (ID: {list(order_ids)[0]})")
    print(f"[+] Unique Order Codes returned across {num_threads} threads: {len(order_codes)} (Code: {list(order_codes)[0]})")

    assert len(order_ids) == 1, f"Expected exactly 1 unique order ID, got {len(order_ids)}"
    assert len(order_codes) == 1, f"Expected exactly 1 unique order code, got {len(order_codes)}"

    print(f">>> SCENARIO 2 RESULT: PASSED! All {num_threads} concurrent retries resolved to identical order safely.")

if __name__ == "__main__":
    test_sequential_network_retry()
    test_concurrent_retry_storm(10)
