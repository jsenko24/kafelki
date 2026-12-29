#!/usr/bin/env python3
"""Przykładowe dane do obrazków (nic z tego Maca)."""
import json, pathlib, sys, time
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
now = time.time(); apple = now - 978307200  # Swift koduje daty od 2001 roku
day = 86400; start = apple - apple % day
hours = [{"time": apple + 3600 * i, "temp": 6 - i * 0.4, "code": [2, 3, 61, 3, 1][i % 5], "rain": [10, 25, 60, 30, 5][i % 5]} for i in range(1, 8)]
days = [{"time": start + day * i + 3600 * 11, "min": [2, 1, 3, 0, -2][i], "max": [7, 6, 8, 5, 3][i], "code": [2, 61, 3, 71, 0][i], "rain": 20, "uv": 1.2,
         "sunrise": start + day * i + 3600 * 6.75, "sunset": start + day * i + 3600 * 14.5} for i in range(5)]
rates = {k: {"value": v, "previous": v * p} for k, v, p in [("EUR", 4.25, .998), ("USD", 3.92, 1.003), ("GBP", 5.05, .997), ("CHF", 4.55, .999), ("CZK", 0.17, 1.001), ("XAU", 452.3, .995)]}
rates.update({k: {"value": v} for k, v in [("BTC", 201500), ("ETH", 7420), ("SOL", 512.4), ("XRP", 6.21), ("DOGE", 0.71)]})
towns = {n: {"temp": t, "feels": t - 3, "code": 2} for n, t in [("Warszawa", 6), ("Kraków", 5), ("Łódź", 5), ("Wrocław", 7), ("Poznań", 6), ("Zakopane", -2)]}
feed = {"weather": {"city": "Warszawa", "temp": 6, "feels": 3, "humidity": 78, "wind": 14, "windDirection": 270, "pressure": 1016, "code": 2, "isDay": True, "hours": hours, "days": days},
        "air": {"aqi": 28, "pm10": 14, "pm25": 9}, "rates": rates, "towns": towns, "updated": apple}
stats = {"battery": 82, "charging": True, "diskFree": 312e9, "diskTotal": 494e9, "ramUsed": 9.4e9, "ramTotal": 17179869184, "cpu": 0.23, "bootDate": apple - 3 * day,
         "ip": "192.168.0.10", "received": 2.4e6, "sent": 180e3, "thermal": 0, "cores": 10, "system": "Version 15.0", "updated": apple}
for name, data in (("feed", feed), ("system", stats)):
    for k in ("diskFree", "diskTotal", "ramUsed"):
        if k in data: data[k] = int(data[k])
    (out / f"{name}.json").write_text(json.dumps(data))
