#!/usr/bin/env python3
# Calamares job-модуль NwLinux: применяет выбор пользователя (инструменты + тема по умолчанию) к установленной системе.
import os
import libcalamares

ALL_TOOLS = ["nwnet", "nwgame", "nwapp", "nwiso", "nwsandbox", "nwupdate", "nwclean", "nwbackup", "nwinfo", "nwpac"]
DEFAULT_THEME = "furry"


def pretty_name():
    return "NwLinux: настраиваю тему и инструменты"


def _selected(key):
    value = libcalamares.globalstorage.value(key)
    if not value:
        return []
    if isinstance(value, str):
        return [v.strip() for v in value.split(",") if v.strip()]
    return list(value)


def run():
    root = libcalamares.globalstorage.value("rootMountPoint")

    os.makedirs(os.path.join(root, "etc/nw"), exist_ok=True)
    with open(os.path.join(root, "etc/nw/theme"), "w") as f:
        f.write(DEFAULT_THEME + "\n")

    # Live-привилегии не должны попасть в установленную систему
    for path in ("etc/sudoers.d/nw-live", "etc/sddm.conf.d/20-nw-live.conf",
                 "etc/polkit-1/rules.d/49-nw-live.rules", "etc/xdg/kscreenlockerrc",
                 "etc/xdg/kscreenlockerrc.live"):
        full = os.path.join(root, path)
        if os.path.lexists(full):
            os.remove(full)

    chosen = _selected("packagechooser_tools")
    # Если пользователь ничего не отметил - оставляем всё, чтобы не удалить лишнее по ошибке
    if chosen:
        for tool in ALL_TOOLS:
            if tool not in chosen:
                # сами программы остаются в /usr/lib/nw/tools (их можно скачать обратно), убираем только ссылку
                full = os.path.join(root, f"usr/local/bin/{tool}")
                if os.path.lexists(full):
                    os.remove(full)
    with open(os.path.join(root, "etc/nw/tools"), "w") as f:
        f.write("\n".join(chosen or ALL_TOOLS) + "\n")
    return None
