#!/usr/bin/env python3
"""
High-concurrency flash sale & deadlock stress test for create_order_with_items RPC.
Tests real HTTP concurrency against live Supabase backend.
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

STORE_ID = "e83d56b1-27d0-4fb4-b05c-41db66ac3c35"

PRODUCT_ID = "a0000000-0000-0000-0000-000000000001"
PROD_A_ID = "a0000000-0000-0000-0000-00000000000a"
PROD_B_ID = "a0000000-0000-0000-0000-00000000000b"

RPC_URL = f"{SUPABASE_URL}/rest/v1/rpc/create_order_with_items"
HEADERS = {
    "apikey": SUPABASE_ANON_KEY,
    "Authorization": f"Bearer {SUPABASE_ANON_KEY}",
    "Content-Type": "application/json",
    "Prefer": "return=representation"
}

def send_order_request(client_idx, items, barrier):
    body = {
        "p_store_id": STORE_ID,
        "p_customer_name": f"Concurrent User {client_idx}",
        "p_customer_phone": f"09{client_idx:08d}",
        "p_customer_email": f"user{client_idx}@test.com",
        "p_delivery_address": "123 Concurrency Ave",
        "p_total_amount": sum(i["product_price"] * i["quantity"] for i in items),
        "p_payment_method": "cod",
        "p_items": items
    }
    data = json.dumps(body).encode("utf-8")
    req = urllib.request.Request(RPC_URL, data=data, headers=HEADERS, method="POST")

    # Synchronize all threads to fire simultaneously
    barrier.wait()
    t0 = time.perf_counter()

    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            elapsed = time.perf_counter() - t0
            resp_body = json.loads(resp.read().decode("utf-8"))
            return {
                "idx": client_idx,
                "status": resp.status,
                "body": resp_body,
                "elapsed": elapsed,
                "error": None
            }
    except urllib.error.HTTPError as e:
        elapsed = time.perf_counter() - t0
        err_msg = e.read().decode("utf-8")
        return {
            "idx": client_idx,
            "status": e.code,
            "body": None,
            "elapsed": elapsed,
            "error": err_msg
        }
    except Exception as e:
        elapsed = time.perf_counter() - t0
        return {
            "idx": client_idx,
            "status": 0,
            "body": None,
            "elapsed": elapsed,
            "error": str(e)
        }

def run_flash_sale_wave2():
    print(f"\n==================================================================")
    print(f"TEST 1b: Subsequent Wave (50 Concurrent Requests on Out-of-Stock Item)")
    print(f"==================================================================")

    items = [{
        "product_id": PRODUCT_ID,
        "product_name": "FLASH_SALE_1_ITEM",
        "product_price": 10000,
        "quantity": 1
    }]

    num_clients = 50
    barrier = threading.Barrier(num_clients)
    results = []

    print(f"[*] Firing 50 threads at sold-out item (Fast-fail test)...")
    t0 = time.perf_counter()
    with ThreadPoolExecutor(max_workers=num_clients) as executor:
        futures = [
            executor.submit(send_order_request, i + 100, items, barrier)
            for i in range(num_clients)
        ]
        for f in as_completed(futures):
            results.append(f.result())
    elapsed = time.perf_counter() - t0

    successes = [r for r in results if r["status"] == 200]
    rejections = [r for r in results if r["status"] == 400]

    print(f"[+] Total elapsed: {elapsed:.2f}s")
    print(f"[+] Successes: {len(successes)} (Must be 0)")
    print(f"[+] Instant Rejections: {len(rejections)} (Must be 50)")

    assert len(successes) == 0, f"Expected 0 successes on sold out item, got {len(successes)}"
    assert len(rejections) == 50, f"Expected 50 rejections, got {len(rejections)}"
    print(f">>> TEST 1b RESULT: PASSED! Fail-fast handled all 50 requests in {elapsed:.2f}s with 0 oversold.")

def run_cross_order_deadlock_test():
    print(f"\n==================================================================")
    print(f"TEST 2: Cross-Ordering Deadlock Stress Test")
    print(f"20 Concurrent Transactions: 10 buying [A, B] and 10 buying [B, A]")
    print(f"==================================================================")

    order_ab_items = [
        {"product_id": PROD_A_ID, "product_name": "Product A", "product_price": 5000, "quantity": 1},
        {"product_id": PROD_B_ID, "product_name": "Product B", "product_price": 7000, "quantity": 1}
    ]
    order_ba_items = [
        {"product_id": PROD_B_ID, "product_name": "Product B", "product_price": 7000, "quantity": 1},
        {"product_id": PROD_A_ID, "product_name": "Product A", "product_price": 5000, "quantity": 1}
    ]

    num_clients = 20
    barrier = threading.Barrier(num_clients)
    results = []

    print(f"[*] Firing 20 opposing multi-item order threads simultaneously...")
    t0 = time.perf_counter()
    with ThreadPoolExecutor(max_workers=num_clients) as executor:
        futures = []
        for i in range(num_clients):
            items = order_ab_items if (i % 2 == 0) else order_ba_items
            futures.append(executor.submit(send_order_request, i + 200, items, barrier))
        for f in as_completed(futures):
            results.append(f.result())
    elapsed = time.perf_counter() - t0

    deadlocks = [r for r in results if "deadlock" in (r["error"] or "").lower()]
    successes = [r for r in results if r["status"] == 200]
    errors = [r for r in results if r["status"] != 200]

    print(f"[+] Total elapsed: {elapsed:.2f}s")
    print(f"[+] Successes: {len(successes)} / {num_clients}")
    print(f"[+] Deadlocks Detected: {len(deadlocks)} (Must be 0)")

    if errors:
        for e in errors[:3]:
            print(f"    [Sample Error]: {e['status']} - {e['error']}")

    assert len(deadlocks) == 0, f"FAIL: Deadlock detected in multi-item orders!"
    assert len(successes) == num_clients, f"Expected {num_clients} successes, got {len(successes)}"
    print(f">>> TEST 2 RESULT: PASSED! 0 deadlocks across all opposing transactions.")

if __name__ == "__main__":
    run_flash_sale_wave2()
