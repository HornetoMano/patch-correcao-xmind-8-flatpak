#!/usr/bin/env python3
"""Reapply the XMind 8 (Flatpak) interface graphics fix.

Bug: on the current Freedesktop runtime (25.08 / GTK2 Adwaita), the
toolbar separators of XMind 8 render as tall WHITE blocks on the dark
toolbar, and the area between the left/right toolbar groups is white
instead of matching the dark chrome (#33393b). Cause: XMind's own
Eclipse CSS theme (org.xmind.cathy, css/default_gtk.css) sets the
window/trim background to a white gradient, while XMind paints its
toolbars dark in code; the separator widgets take the trim/toolbar
background from CSS, so they stayed white.

Fix: append rules to css/default_gtk.css inside the cathy bundle jar
in the extracted app data, giving Shell/MTrimBar/ToolBar the dark
#33393b background (status-bar text switched to white for contrast on
the now-dark trim). The jar's signature files are dropped (Equinox
accepts the unsigned bundle) and the OSGi cache is cleared.

Usage: close XMind, then run:  python3 xmind-ui-fix.py
Idempotent: if the fix is already present it does nothing.
"""
import glob
import os
import shutil
import sys
import zipfile

BASE = os.path.expanduser("~/.var/app/net.xmind.XMind8/data/.app")
JARS = glob.glob(os.path.join(BASE, "plugins", "org.xmind.cathy_*.jar"))
JARS = [j for j in JARS if ".nl_" not in j and ".fonts" not in j]
if not JARS:
    sys.exit("org.xmind.cathy jar not found under " + BASE)
JAR = JARS[0]
BACKUP = os.path.join(os.path.expanduser(
    "~/.var/app/net.xmind.XMind8/data"), "org.xmind.cathy.jar.orig-backup")

ADD = (
    b"\n/* user fix: dark trim/toolbar matching XMind dark toolbars "
    b"(modern GTK2 runtime); status text light on dark trim */\n"
    b"Shell.MTrimmedWindow { background-color:#33393b; }\n"
    b".MTrimmedWindow { background-color:#33393b; }\n"
    b".MTrimBar { background-color:#33393b; }\n"
    b"ToolBar { background-color:#33393b; }\n"
    b"#org-eclipse-ui-trim-status, #org-eclipse-ui-trim-status * "
    b"{ color:#ffffff; }\n"
)

with zipfile.ZipFile(JAR) as zin:
    css = zin.read("css/default_gtk.css")
    if b"user fix: dark trim/toolbar" in css:
        print("already patched:", JAR)
        sys.exit(0)
    if not os.path.exists(BACKUP):
        shutil.copy2(JAR, BACKUP)
        print("backup:", BACKUP)
    entries = [(i, zin.read(i.filename)) for i in zin.infolist()]

tmp = JAR + ".tmp"
with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
    for item, data in entries:
        name = item.filename
        if name.upper().startswith("META-INF/") and name.upper().endswith(
                (".SF", ".DSA", ".RSA", ".EC")):
            continue
        if name == "css/default_gtk.css":
            data = data + ADD
        elif name == "META-INF/MANIFEST.MF":
            data = data.split(b"\n\n", 1)[0] + b"\n"
        zi = zipfile.ZipInfo(name, date_time=item.date_time)
        zi.compress_type = zipfile.ZIP_DEFLATED
        zi.external_attr = item.external_attr
        zout.writestr(zi, data)
shutil.move(tmp, JAR)

cache = os.path.join(BASE, "configuration", "org.eclipse.osgi")
if os.path.isdir(cache):
    shutil.rmtree(cache)
print("patched:", JAR)
print("reopen XMind 8 to see the fixed interface")
