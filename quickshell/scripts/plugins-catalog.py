#!/usr/bin/env python3
"""
Omarchy plugin catalog for the Liqma plugin store.

  plugins-catalog.py cached   print the cached catalog (instant, works offline)
  plugins-catalog.py fetch    download https://plugins.omarchy.org/catalog.json, update the cache, print it

The cache lives in ~/.cache/zephyr/plugins-catalog.json and is written atomically.
If the download fails, the old cache is kept and printed.
"""
import json
import os
import re
import sys
import urllib.request
from datetime import datetime, timezone

URL = "https://plugins.omarchy.org/catalog.json"
BASE = "https://plugins.omarchy.org"
CACHE = os.path.expanduser("~/.cache/zephyr/plugins-catalog.json")

KEEP = [
    "id", "name", "description", "author", "version", "category", "kind",
    "tags", "stars", "repo", "verificationStatus", "previewImage",
    "previewThumbnail", "previewWidth", "previewHeight", "installCommand",
    "listedAt", "addedAt", "initials",
]


def absolute(url):
    if not isinstance(url, str) or not url:
        return ""
    if url.startswith("//"):
        return "https:" + url
    if url.startswith("http://") or url.startswith("https://"):
        return url
    return BASE + "/" + url.lstrip("/")


def repo_url(p):
    """https repo address built from the catalog entry; nothing from installCommand is ever executed"""
    repo = p.get("repo")
    if isinstance(repo, dict):
        repo = repo.get("url") or repo.get("html_url") or ""
    if isinstance(repo, str) and repo:
        if re.fullmatch(r"[\w.-]+/[\w.-]+", repo):
            return "https://github.com/" + repo
        if re.fullmatch(r"https://[\w.~/-]+", repo):
            return repo.rstrip("/").removesuffix(".git")
    m = re.search(r"https://[\w.~/-]+", str(p.get("installCommand", "")))
    return m.group(0).rstrip("/").removesuffix(".git") if m else ""


def slim(p):
    out = {k: p[k] for k in KEEP if k in p}
    out["id"] = str(out.get("id", ""))
    out["name"] = str(out.get("name") or out["id"])
    out["description"] = str(out.get("description") or "")
    out["author"] = str(out.get("author") or "")
    out["category"] = str(out.get("category") or "")
    out["version"] = str(out.get("version") or "")
    out["verificationStatus"] = str(out.get("verificationStatus") or "")
    try:
        out["stars"] = int(float(out.get("stars", 0)))
    except (TypeError, ValueError):
        out["stars"] = 0
    tags = out.get("tags")
    out["tags"] = [str(t) for t in tags][:6] if isinstance(tags, list) else []
    out["previewThumbnail"] = absolute(out.get("previewThumbnail"))
    out["previewImage"] = absolute(out.get("previewImage"))
    out["addedAt"] = str(out.get("addedAt") or out.get("listedAt") or "")
    out["repoUrl"] = repo_url(p)
    out["initials"] = str(out.get("initials") or out["name"][:2].upper())
    return out


def load_cache():
    try:
        with open(CACHE) as f:
            return json.load(f)
    except Exception:
        return {"generatedAt": "", "plugins": []}


def fetch():
    try:
        req = urllib.request.Request(URL, headers={"User-Agent": "Mozilla/5.0 Liqma"})
        with urllib.request.urlopen(req, timeout=20) as r:
            data = json.loads(r.read())
    except Exception as e:
        return None, str(e)
    plugins = data.get("plugins", []) if isinstance(data, dict) else data
    if not plugins:
        return None, "catalog is empty"
    plugins = [slim(p) for p in plugins if isinstance(p, dict) and p.get("id")]
    plugins.sort(key=lambda p: p["stars"], reverse=True)
    return {"generatedAt": datetime.now(timezone.utc).isoformat(), "source": URL, "plugins": plugins}, ""


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "cached"
    payload = None
    err = ""
    if mode == "fetch":
        payload, err = fetch()
        if payload:
            os.makedirs(os.path.dirname(CACHE), exist_ok=True)
            tmp = CACHE + ".tmp"
            with open(tmp, "w") as f:
                json.dump(payload, f, ensure_ascii=False)
            os.replace(tmp, CACHE)          # atomic: nobody reads a half-written file
    if payload is None:
        payload = load_cache()
        if mode == "fetch":
            payload["error"] = err or "download failed"
    print(json.dumps(payload, ensure_ascii=False))


if __name__ == "__main__":
    main()
