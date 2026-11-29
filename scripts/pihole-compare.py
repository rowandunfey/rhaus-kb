#!/usr/bin/env python3
"""Compare the primary Pi-hole (.48) with the backup (.49): lists, domains, groups, clients and DNS settings.
Prints SAME/DIFF per item and exits 1 if anything but the blocked-domain count differs. Read-only apart from login/logout."""
import sys
import json,urllib.request
S={l.split('=',1)[0]:l.split('=',1)[1].strip().strip('"') for l in open('/opt/rhaus/secrets.env') if '=' in l and not l.startswith('#')}
def snap(ip,pw):
    B=f"http://{ip}/api"
    def req(u,d=None,m=None,h={}):
        r=urllib.request.Request(B+u,data=json.dumps(d).encode() if d else None,method=m,headers={"Content-Type":"application/json",**h})
        return json.load(urllib.request.urlopen(r,timeout=30))
    h={"sid":req("/auth",{"password":pw})["session"]["sid"]}
    c=req("/config",h=h)["config"]; d=c["dns"]
    out={"lists":sorted((l["address"],l["enabled"],tuple(l["groups"])) for l in req("/lists",h=h)["lists"]),
         "domains":sorted((x["domain"],x["type"],x["kind"]) for x in req("/domains",h=h)["domains"]),
         "groups":sorted(g["name"] for g in req("/groups",h=h)["groups"]),
         "clients":sorted(x["client"] for x in req("/clients",h=h)["clients"]),
         "upstreams":d["upstreams"],"hosts":d["hosts"],"cnames":d["cnameRecords"],"listen":d["listeningMode"],
         "interface":d["interface"],"dhcp":c["dhcp"]["active"],"blocking":d["blocking"]["active"],
         "replyhost":d["reply"]["host"]}
    g=req("/stats/summary",h=h)["gravity"]; out["gravity_domains"]=g["domains_being_blocked"]
    urllib.request.urlopen(urllib.request.Request(B+"/auth",method="DELETE",headers=h))
    return out
a=snap("192.168.4.48",S["HOMEPAGE_VAR_PIHOLE_APP_PASSWORD"]); b=snap("192.168.4.49",S["HOMEPAGE_VAR_PIHOLE_BACKUP_PASSWORD"])
bad=[k for k in a if k!="gravity_domains" and a[k]!=b[k]]
for k in a: print(("SAME " if a[k]==b[k] else "DIFF ")+k, "" if a[k]==b[k] else f"primary={a[k]} backup={b[k]}", (len(a[k]) if isinstance(a[k],list) else a[k]) if a[k]==b[k] else "")
sys.exit(1 if bad else 0)
