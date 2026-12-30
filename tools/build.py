"""Create the two-platform distribution using only the Python standard library."""
from hashlib import sha256
from html import escape
from pathlib import Path
import re
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
VERSION = (ROOT / "VERSION").read_text(encoding="utf-8").strip()
if not re.fullmatch(r"\d+\.\d+\.\d+", VERSION):
    raise ValueError("Invalid VERSION")
NAME = "feishu-to-dida365-" + VERSION
SKILL = "skills/feishu-dida-weekly/"


def read(name):
    path = ROOT / name
    if ROOT not in path.resolve().parents:
        raise ValueError(name)
    return path.read_text(encoding="utf-8-sig").strip() + "\n"


def section(text, heading):
    start = text.index("\n## " + heading + "\n") + 1
    end = text.index("\n## ", start)
    return text[start:end].strip() + "\n"


def payload():
    skill = read(SKILL + "SKILL.md")
    guide = read("docs/新手指南.txt")
    if "版本 " + VERSION not in guide or "周报 · " + VERSION not in skill:
        raise ValueError("Update the guide and skill version together")
    setup = ("请在我自己的 Codex 云端会话启动安装向导。先做不接触个人数据的能力检查和计划查重，"
             "在我确认后逐步配置。若已经装过，优先复用原来的会话和任务。不能使用分享人的身份或授权。"
             "无法用云端运行时请告诉我缺少什么。全程用中文。\n\n" + skill)
    extend = ("请在我原来的 Codex 云端会话只补飞书读取权限，让我选择所需项目。"
              "不改变计划和业务数据，不发消息。\n\n" + section(skill, "可选　补充三项读取权限"))
    upgrade = ("请仅升级当前用户在原云端会话中已有的飞书转滴答增量检查任务，"
               "移除旧版的抽样、消息总量和新增数量限制。只改这部分处理逻辑。"
               "如果找不到原任务或有多个候选，先停下让我选择。"
               "保留原时段、来源、身份、清单、去重、提醒和写入授权，保留未完成时间段和原进度。"
               "本次不读业务消息、不写入待办、不新建计划、不改周报或其他设置。"
               "更新后回查实际保存的规则、原会话与下一次执行时间。下次运行后再确认是否读完。\n\n"
               + section(skill, "增量处理规则"))
    page = read("templates/Start.html")
    for k, value in dict(GUIDE=guide, RECIPE=setup, EXTEND=extend,
                         UPGRADE=upgrade, VERSION=VERSION).items():
        token = "@@" + k + "@@"
        if page.count(token) != 1:
            raise ValueError(token)
        page = page.replace(token, escape(value, quote=False))
    if "@@" in page or len(setup.encode("utf-16-le")) > 48000:
        raise ValueError("Invalid template or oversized launcher prompt")
    files = {
        "00-先看这里.txt": guide, "Start.html": page, "升级云端规则.txt": upgrade,
        "补充读取权限.txt": extend, "cloud-setup.md": setup, "LICENSE": read("LICENSE"),
        "Install-Windows.cmd": read("install/windows/Install-Windows.cmd"),
        "install.ps1": read("install/windows/install.ps1"),
        "Install-macOS.command": read("install/macos/Install-macOS.command"),
        SKILL + "SKILL.md": skill,
        SKILL + "agents/openai.yaml": read(SKILL + "agents/openai.yaml"),
    }
    result = {}
    for name, text in files.items():
        if name.endswith((".cmd", ".ps1", ".txt")):
            text = text.replace("\n", "\r\n")
        enc = "utf-8-sig" if name.endswith((".ps1", ".txt")) else "utf-8"
        result[name] = text.encode(enc)
    return result


def build(output):
    files = payload()
    output.mkdir(parents=True, exist_ok=True)
    archive = output / (NAME + ".zip")
    with ZipFile(archive, "w") as package:
        for name, data in sorted(files.items()):
            info = ZipInfo(NAME + "/" + name, date_time=(2026, 1, 1, 0, 0, 0))
            info.create_system = 3
            mode = 0o100755 if name.endswith((".cmd", ".command")) else 0o100644
            info.external_attr = mode << 16
            package.writestr(info, data, compress_type=ZIP_DEFLATED, compresslevel=9)
    with ZipFile(archive) as package:
        assert package.testzip() is None
        for name, data in files.items():
            assert package.read(NAME + "/" + name) == data
    (output / "Start.html").write_bytes(files["Start.html"])
    with (output / "SHA256SUMS.txt").open("w", encoding="ascii", newline="\n") as sums:
        for path in (archive, output / "Start.html"):
            sums.write(sha256(path.read_bytes()).hexdigest() + "  " + path.name + "\n")
    return archive


if __name__ == "__main__":
    print(build(ROOT / "dist"))
