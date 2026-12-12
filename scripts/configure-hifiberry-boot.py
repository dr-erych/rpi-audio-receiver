import os
import re
import sys
import tempfile
from pathlib import Path


def configure_boot(config_path, card):
    with config_path.open(newline="") as source:
        original = source.read()
    newline = "\r\n" if "\r\n" in original else "\n"
    updated = newline.join(boot_lines(original.splitlines(), card)) + newline
    if updated == original:
        return

    with tempfile.NamedTemporaryFile(mode="w", dir=config_path.parent, delete=False) as output:
        temporary = Path(output.name)
        try:
            output.write(updated)
            output.flush()
            os.chmod(temporary, config_path.stat().st_mode & 0o777)
            os.replace(temporary, config_path)
        finally:
            temporary.unlink(missing_ok=True)


def boot_lines(lines, card):
    section = "[all]"
    for line in lines:
        directive, marker, comment = line.partition("#")
        setting = directive.strip()
        if setting.startswith("[") and setting.endswith("]"):
            section = setting
        if setting.startswith("dtoverlay=hifiberry-"):
            if marker:
                yield "#" + comment
            continue
        if setting.startswith("dtparam="):
            params = setting.removeprefix("dtparam=").split(",")
            if "audio=on" in params:
                setting = "dtparam=" + ",".join("audio=off" if p == "audio=on" else p for p in params)
        elif re.fullmatch(r"dtoverlay=vc4-kms-v3d(?:,.*)?", setting):
            overlay, *params = setting.split(",")
            setting = ",".join([overlay, *(p for p in params if p != "noaudio"), "noaudio"])
        if setting != directive.strip():
            line = directive.replace(directive.strip(), setting, 1) + marker + comment
        yield line

    if section != "[all]":
        yield "[all]"
    yield f"dtoverlay=hifiberry-{card}"


if __name__ == "__main__":
    configure_boot(Path(sys.argv[1]), sys.argv[2])
