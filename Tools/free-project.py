#!/usr/bin/env python3
"""Rewrite a staged Mobile Dive project.yml for free personal-team signing.

The paid project keeps the packet-tunnel extension and its Network Extension
entitlement. A free Apple ID cannot provision that entitlement, so this rewrite
drops the bundled route and the matching frameworks. The Swift flag still comes
from Config/FreeSigning.xcconfig.
"""
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text()

# Drop the packet-tunnel entitlement from the app. Keep the other capabilities.
old = "        com.apple.developer.networking.networkextension: [packet-tunnel-provider]\n"
if old not in text:
    raise SystemExit("paid project.yml no longer lists the packet-tunnel entitlement")
text = text.replace(old, "", 1)

# Stop embedding the route extension.
dep = "      - target: MobileDiveRoute\n        embed: true\n"
if dep not in text:
    raise SystemExit("paid project.yml no longer embeds MobileDiveRoute")
text = text.replace(dep, "", 1)

# NetworkExtension stays linked: RecoveryTunnel still compiles the paid types
# behind the flag, and the free path never calls them.

# Remove the MobileDiveRoute target block. It sits between MobileDive and DiveControls.
start = text.find("  MobileDiveRoute:\n")
end = text.find("  DiveControls:\n")
if start < 0 or end < 0 or end <= start:
    raise SystemExit("could not find the MobileDiveRoute target to remove")
text = text[:start] + text[end:]

path.write_text(text)
