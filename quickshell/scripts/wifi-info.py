#!/usr/bin/env python3
# One JSON line with everything the Wi-Fi page needs (nmcli).
import json
import subprocess


def run(*a):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=4).stdout
    except Exception:
        return ""


def terse(s):
    """split an `nmcli -t` line on unescaped ':'"""
    out, cur, esc = [], "", False
    for ch in s:
        if esc:
            cur += ch
            esc = False
        elif ch == "\\":
            esc = True
        elif ch == ":":
            out.append(cur)
            cur = ""
        else:
            cur += ch
    out.append(cur)
    return out


def dns_mode(dns, ignore):
    if not ignore or not dns:
        return "dhcp"
    s = set(dns)
    if s == {"1.1.1.1", "1.0.0.1"}:
        return "cloudflare"
    if s == {"8.8.8.8", "8.8.4.4"}:
        return "google"
    return "custom"


info = {"radio": False, "connected": False, "conn": "", "iface": "", "ip": "", "gateway": "",
        "rx": 0, "tx": 0, "dnsMode": "dhcp", "known": [], "others": []}

info["radio"] = run("nmcli", "radio", "wifi").strip() == "enabled"

for line in run("nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device").splitlines():
    f = terse(line)
    if len(f) >= 4 and f[1] == "wifi":
        info["iface"] = f[0]
        info["connected"] = f[2] == "connected"
        info["conn"] = f[3] if info["connected"] else ""
        break

iface = info["iface"]
if iface and info["connected"]:
    for line in run("nmcli", "-t", "-f", "IP4.ADDRESS,IP4.GATEWAY", "device", "show", iface).splitlines():
        f = terse(line)
        if len(f) >= 2:
            if f[0].startswith("IP4.ADDRESS") and not info["ip"]:
                info["ip"] = f[1].split("/")[0]
            elif f[0].startswith("IP4.GATEWAY"):
                info["gateway"] = f[1]
    for k, key in (("rx", "rx_bytes"), ("tx", "tx_bytes")):
        try:
            info[k] = int(open("/sys/class/net/%s/statistics/%s" % (iface, key)).read())
        except Exception:
            pass
    vals = run("nmcli", "-g", "ipv4.dns,ipv4.ignore-auto-dns", "connection", "show", info["conn"]).splitlines()
    dns = vals[0].replace(",", " ").split() if vals else []
    ignore = len(vals) > 1 and vals[1].strip() == "yes"
    info["dnsMode"] = dns_mode(dns, ignore)

# visible networks (strongest entry per SSID)
nets = {}
for line in run("nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "no").splitlines():
    f = terse(line)
    if len(f) < 4 or not f[1]:
        continue
    sig = int(f[2]) if f[2].isdigit() else 0
    item = {"ssid": f[1], "signal": sig, "security": f[3], "inUse": f[0] == "*"}
    old = nets.get(f[1])
    if old is None or item["inUse"] or (sig > old["signal"] and not old["inUse"]):
        nets[f[1]] = item

known_names = []
for line in run("nmcli", "-t", "-f", "NAME,TYPE", "connection", "show").splitlines():
    f = terse(line)
    if len(f) >= 2 and f[1] == "802-11-wireless":
        known_names.append(f[0])

for name in known_names:
    n = nets.get(name)
    info["known"].append({
        "name": name,
        "ssid": name,
        "connected": name == info["conn"],
        "inRange": n is not None,
        "signal": n["signal"] if n else 0,
        "security": n["security"] if n else "",
    })
info["known"].sort(key=lambda k: (not k["connected"], not k["inRange"], -k["signal"]))

for ssid, n in nets.items():
    if ssid not in known_names:
        info["others"].append(n)
info["others"].sort(key=lambda n: -n["signal"])

print(json.dumps(info))
