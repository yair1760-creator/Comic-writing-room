#!/usr/bin/env python3
"""Checks that do not need Xcode: project file, plists, web copy, and page script."""

import json
import plistlib
import re
import shutil
import struct
import subprocess
import sys
from pathlib import Path

APPLE = Path(__file__).resolve().parents[1]
REPO = APPLE.parent
PBX = APPLE / "ComicWritingRoom.xcodeproj" / "project.pbxproj"


def fail(message: str) -> None:
    print("FAIL", message)
    raise SystemExit(1)


def parse_pbx(text: str):
    i = 0
    n = len(text)

    def skip():
        nonlocal i
        while i < n:
            if text.startswith("/*", i):
                end = text.find("*/", i + 2)
                if end < 0:
                    fail("unclosed pbxproj comment")
                i = end + 2
                continue
            if text.startswith("//", i):
                end = text.find("\n", i)
                i = n if end < 0 else end + 1
                continue
            if text[i].isspace():
                i += 1
                continue
            break

    def parse_string():
        nonlocal i
        skip()
        if i >= n:
            fail("unexpected end of pbxproj")
        if text[i] == '"':
            i += 1
            out = []
            while i < n:
                ch = text[i]
                if ch == "\\":
                    out.append(text[i + 1])
                    i += 2
                    continue
                if ch == '"':
                    i += 1
                    return "".join(out)
                out.append(ch)
                i += 1
            fail("unclosed string")
        start = i
        while i < n and text[i] not in "{}(),;= \t\r\n":
            i += 1
        if start == i:
            fail(f"expected value at {text[i:i+20]!r}")
        return text[start:i]

    def parse_value():
        nonlocal i
        skip()
        if text[i] == "{":
            i += 1
            obj = {}
            while True:
                skip()
                if text[i] == "}":
                    i += 1
                    return obj
                key = parse_string()
                skip()
                if text[i] != "=":
                    fail("expected =")
                i += 1
                obj[key] = parse_value()
                skip()
                if text[i] == ";":
                    i += 1
            return obj
        if text[i] == "(":
            i += 1
            items = []
            while True:
                skip()
                if text[i] == ")":
                    i += 1
                    return items
                items.append(parse_value())
                skip()
                if text[i] == ",":
                    i += 1
            return items
        return parse_string()

    value = parse_value()
    skip()
    if i != n:
        fail(f"trailing pbxproj at {text[i:i+40]!r}")
    return value


def main() -> None:
    text = PBX.read_text()
    project = parse_pbx(text)
    objects = project["objects"]
    ids = set(objects)
    if any(len(item) != 24 or not re.fullmatch(r"[0-9A-F]+", item) for item in ids):
        fail("object ids must be 24 hex characters")

    def walk(value):
        if isinstance(value, dict):
            for item in value.values():
                walk(item)
        elif isinstance(value, list):
            for item in value:
                walk(item)
        elif isinstance(value, str) and re.fullmatch(r"[0-9A-F]{24}", value):
            if value not in ids:
                fail(f"missing object {value}")

    walk(objects)
    if "DEVELOPMENT_TEAM" in text:
        fail("development team must stay blank")
    if "com.yairhefetz.comicwritingroom" not in text:
        fail("bundle id missing")
    if "com.apple.developer.icloud" in text or "CloudKit" in text:
        fail("iCloud must not be in the Xcode project")
    script = next(obj for obj in objects.values() if obj.get("isa") == "PBXShellScriptBuildPhase")
    if "sync-web.sh" not in script["shellScript"]:
        fail("sync script is not a build phase")
    if script.get("alwaysOutOfDate") not in ("1", "YES"):
        fail("web copy must run on every build")

    info = plistlib.loads((APPLE / "Config" / "Info.plist").read_bytes())
    if info["CFBundleDisplayName"] != "Comic Writing Room":
        fail("display name")
    if "UILaunchScreen" not in info:
        fail("launch screen missing")
    entitlements = plistlib.loads((APPLE / "Config" / "ComicWritingRoom.mac.entitlements").read_bytes())
    if any("icloud" in key.lower() or "ubiquity" in key.lower() for key in entitlements):
        fail("mac entitlements include iCloud")
    if entitlements.get("com.apple.security.app-sandbox") is not True:
        fail("mac sandbox missing")
    if entitlements.get("com.apple.security.cs.allow-jit") is not True:
        fail("mac web view jit entitlement missing")
    if entitlements.get("com.apple.security.network.client") is not True:
        fail("mac web view needs network.client even for the custom scheme")

    for path in APPLE.rglob("Contents.json"):
        json.loads(path.read_text())
    icon_dir = APPLE / "ComicWritingRoom" / "Assets.xcassets" / "AppIcon.appiconset"
    icon_catalog = json.loads((icon_dir / "Contents.json").read_text())
    referenced = []
    for image in icon_catalog["images"]:
        name = image.get("filename")
        if not name:
            fail("app icon slot has no filename")
        referenced.append(name)
        if not (icon_dir / name).is_file():
            fail(f"app icon slot names a missing file: {name}")
    on_disk = sorted(path.name for path in icon_dir.iterdir() if path.suffix.lower() == ".png")
    if sorted(referenced) != on_disk:
        fail(f"app icon files and slots differ: json={sorted(referenced)} disk={on_disk}")
    if len(referenced) != len(set(referenced)):
        fail("an app icon file is assigned more than once")
    roles = {(image.get("idiom"), image.get("platform"), image.get("size"), image.get("scale")) for image in icon_catalog["images"]}
    if ("universal", "ios", "1024x1024", None) not in roles:
        fail("iOS 1024 icon slot missing")
    if ("mac", None, "1024x1024", "1x") in roles:
        fail("mac 1024@1x is not a real icon slot")
    expected_pixels = {
        "AppIcon-1024.png": (1024, 1024),
        "AppIcon-1024-dark.png": (1024, 1024),
        "AppIcon-1024-tinted.png": (1024, 1024),
        "mac-16@1x.png": (16, 16),
        "mac-16@2x.png": (32, 32),
        "mac-32@1x.png": (32, 32),
        "mac-32@2x.png": (64, 64),
        "mac-128@1x.png": (128, 128),
        "mac-128@2x.png": (256, 256),
        "mac-256@1x.png": (256, 256),
        "mac-256@2x.png": (512, 512),
        "mac-512@1x.png": (512, 512),
        "mac-512@2x.png": (1024, 1024),
    }
    for name, (width, height) in expected_pixels.items():
        data = (icon_dir / name).read_bytes()
        if data[:8] != b"\x89PNG\r\n\x1a\n":
            fail(f"{name} is not a png")
        got = struct.unpack(">II", data[16:24])
        if got != (width, height):
            fail(f"{name} is {got[0]}x{got[1]}, expected {width}x{height}")

    import xml.etree.ElementTree as ET

    scheme = (APPLE / "ComicWritingRoom.xcodeproj" / "xcshareddata" / "xcschemes" / "ComicWritingRoom.xcscheme").read_text()
    root = ET.fromstring(scheme)
    blueprints = {node.attrib.get("BlueprintIdentifier") for node in root.iter("BuildableReference")}
    if "C0FFEE00000000000000000A" not in blueprints or "C0FFEE00000000000000000B" not in blueprints:
        fail("scheme does not name the app and tests")

    for path in (APPLE / "ComicWritingRoom").rglob("*.swift"):
        source = path.read_text()
        if ".nonPersistent()" in source or "WKWebsiteDataStore.nonPersistent" in source:
            fail(f"{path} creates an in-memory web store")
    for path in (APPLE / "ComicWritingRoom" / "Logic").glob("*.swift"):
        source = path.read_text()
        for banned in ("WebKit", "SwiftUI", "CloudKit", "UIKit", "AppKit"):
            if f"import {banned}" in source:
                fail(f"{path.name} imports {banned}")

    subprocess.run(["sh", "-n", str(APPLE / "scripts" / "sync-web.sh")], check=True)
    subprocess.run(["node", str(APPLE / "scripts" / "test-web-bridge.mjs")], check=True, cwd=REPO)
    subprocess.run(["node", str(APPLE / "scripts" / "test-mobile-nav.mjs")], check=True, cwd=REPO)
    subprocess.run([str(APPLE / "scripts" / "sync-web.sh")], check=True, cwd=REPO)
    copied = (APPLE / "build" / "Web" / "index.html").read_text()
    if "comic-writing-room-v1" not in copied or "nativeHost" not in copied:
        fail("copied page is missing the storage key or bridge")
    if not (APPLE / "build" / "Web" / "icons" / "icon-192.png").is_file():
        fail("copied icons missing")

    swift = shutil.which("swift")
    for candidate in (Path("/opt/swift/usr/bin/swift"), Path("/tmp/swift-root/usr/bin/swift")):
        if swift is None and candidate.is_file():
            swift = str(candidate)
    if swift and not shutil.which("xcrun"):
        swiftc = str(Path(swift).with_name("swiftc"))
        if not Path(swiftc).is_file():
            swiftc = shutil.which("swiftc") or swiftc
        logic_files = sorted(str(path) for path in (APPLE / "ComicWritingRoom" / "Logic").glob("*.swift"))
        out = "/tmp/cwr-logic-check"
        subprocess.run(
            [swiftc, "-parse-as-library", "-O", "-o", out, *logic_files, str(APPLE / "scripts" / "LinuxLogicCheck" / "main.swift")],
            check=True,
        )
        subprocess.run([out], check=True)
    elif swift:
        print("xcrun is present; skipping the Linux swiftc check")
    else:
        print("swift toolchain not available; Swift sources were not compiled")

    print("validate.py passed")


if __name__ == "__main__":
    main()
