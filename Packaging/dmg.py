"""Settings read by dmgbuild. Only needed on the Mac creating a release."""
from pathlib import Path

app = Path(defines["app"])
files = [str(app)]
symlinks = {"Applications": "/Applications"}
icon = str(app / "Contents" / "Resources" / "AppIcon.icns")
background = str(app.parent / "Install.png")
window_rect = ((160, 160), (620, 360))
icon_locations = {app.name: (145, 188), "Applications": (475, 188)}
# Let Finder use its default extension display. SetFile would add FinderInfo
# to the signed bundle and can break strict signature verification on copy.
icon_size = 108
text_size = 13
format = "UDZO"
