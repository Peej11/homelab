import json
import os
import sys

import requests

GI = 1024**3
MI = 1024**2
ID_WIDTH = 34
TOP = 10


def num(v):
    return v if isinstance(v, (int, float)) else None


def mem(v):
    if v is None:
        return "unset"
    if v >= GI:
        return f"{round(v / GI, 1):g}Gi"
    return f"{round(v / MI)}Mi"


def cpu(v):
    if v is None:
        return "unset"
    if v >= 1:
        return f"{round(v, 2):g}"
    return f"{round(v * 1000)}m"


def trunc(s, n):
    return s if len(s) <= n else s[: n - 1] + "…"


def top(scans, res):
    rows = []
    for scan in scans:
        obj = scan["object"]
        cur = num(obj["allocations"]["requests"].get(res))
        rec = num((scan["recommended"]["requests"].get(res) or {}).get("value"))
        if rec is None:
            continue
        rows.append(
            {
                "id": f'{obj["namespace"]}/{obj["name"]}/{obj["container"]}',
                "cur": cur,
                "rec": rec,
                "delta": rec - (cur or 0),
            }
        )
    rows.sort(key=lambda r: abs(r["delta"]), reverse=True)
    return rows[:TOP]


def table(scans, res, fmt):
    rows = top(scans, res)
    if not rows:
        return "nothing to report"
    return "\n".join(
        f'{trunc(r["id"], ID_WIDTH):<{ID_WIDTH}}'
        f'{fmt(r["cur"]):>7} -> {fmt(r["rec"]):>7}  '
        f'{"-" if r["delta"] < 0 else "+"}{fmt(abs(r["delta"]))}'
        for r in rows
    )


def block(title, scans, res, fmt, color):
    return {"title": title, "color": color, "description": f"```\n{table(scans, res, fmt)}\n```"}


def post(payload):
    resp = requests.post(os.environ["DISCORD_WEBHOOK"], json=payload, timeout=30)
    resp.raise_for_status()


def main():
    if sys.argv[1] == "--failed":
        post({"username": "KRR", "content": "❌ **Weekly resource report failed**: krr exited with an error, check the job logs."})
        return

    with open(sys.argv[1]) as f:
        result = json.load(f)
    scans = result["scans"]
    post(
        {
            "username": "KRR",
            "content": (
                f"**Weekly resource report**: {len(scans)} containers scanned, score {result['score']}/100. "
                "Current request -> recommended (CPU p95, memory peak +15%, last 14 days)."
            ),
            "embeds": [
                block("Memory: top 10 request gaps", scans, "memory", mem, 3447003),
                block("CPU: top 10 request gaps", scans, "cpu", cpu, 15105570),
            ],
        }
    )


if __name__ == "__main__":
    main()
