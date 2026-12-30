"""Offline tests for the files users receive. No real accounts or messages."""
from hashlib import sha256
from html.parser import HTMLParser
from pathlib import Path
from tempfile import TemporaryDirectory
import re
import sys
import unittest
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tools.build import build, payload, NAME, SKILL


class Form(HTMLParser):
    def __init__(self):
        super().__init__()
        self.buffer = {}
        self.key = None
        self.ids = set()

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if "src" in attrs or any(k.startswith("on") for k in attrs):
            raise ValueError("Unexpected remote resource or inline handler")
        key = attrs.get("id")
        if key:
            if key in self.ids:
                raise ValueError(key)
            self.ids.add(key)
        if tag in ("textarea", "pre"):
            self.key = key
            self.buffer[key] = ""

    def handle_endtag(self, tag):
        if tag in ("textarea", "pre"):
            self.key = None

    def handle_data(self, data):
        if self.key:
            self.buffer[self.key] += data


class Package(unittest.TestCase):
    def setUp(self):
        self.files = {k: v.decode("utf-8-sig").replace("\r\n", "\n")
                      for k, v in payload().items()}

    def test_offline_page(self):
        form = Form()
        form.feed(self.files["Start.html"])
        self.assertTrue({"upgrade", "extend", "copy", "download"} <= form.ids)
        for key, name in [("recipe", "cloud-setup.md"), ("guide", "00-先看这里.txt"),
                          ("upgradeText", "升级云端规则.txt"), ("extendText", "补充读取权限.txt")]:
            self.assertEqual(form.buffer[key], self.files[name])
        self.assertTrue(self.files["cloud-setup.md"].endswith(self.files[SKILL+"SKILL.md"]))

    def test_rules(self):
        for name in ("cloud-setup.md", "升级云端规则.txt", SKILL+"SKILL.md"):
            for term in ("全部新增消息", "每类新增量", "失效游标", "连续核实", "跨来源", "保留"):
                self.assertIn(term, self.files[name])
        for name, content in self.files.items():
            self.assertNotRegex(content, r"(?:每类|每次|每轮|最多|上限|抽取)[^\n。]{0,12}[15一五]\s*条|小样本|才扩大到", name)
            self.assertNotRegex(content, r"(?i)(?:user_code|device_code|flow_id)=|/oauth/|gh[pousr]_[A-Za-z0-9]{15,}|[a-z0-9_-]+\.feishu\.cn/wiki/|(?:cli|ou|om|oc)_[a-z0-9]{14,}")
        self.assertNotIn("im:message.send_as_user", self.files["补充读取权限.txt"])

    def test_schedule(self):
        line = re.search(r"RRULE:FREQ=DAILY;[^\s]+", self.files["cloud-setup.md"])[0]
        fields = dict(s.split("=") for s in line.split(";")[1:])
        values = lambda k: list(map(int, fields[k].split(",")))
        times = [h * 60 + m for h in values("BYHOUR") for m in values("BYMINUTE")]
        self.assertEqual([times[n-1] for n in values("BYSETPOS")], list(range(540,1081,30)))

    def test_dist(self):
        with TemporaryDirectory() as tmp:
            out = Path(tmp)
            z = build(out)
            first = z.read_bytes()
            self.assertEqual(build(out).read_bytes(), first)
            for line in (out/"SHA256SUMS.txt").read_text().splitlines():
                checksum, asset = line.split("  ")
                self.assertEqual(sha256((out/asset).read_bytes()).hexdigest(), checksum)
            with zipfile.ZipFile(z) as arc:
                self.assertEqual(len(arc.namelist()), 11)
                for name, raw in payload().items():
                    self.assertEqual(arc.read(NAME+"/"+name), raw)
                self.assertTrue(arc.getinfo(NAME+"/Install-macOS.command").external_attr >> 16 & 0o111)
                self.assertEqual(arc.read(NAME+"/Start.html"), (out/"Start.html").read_bytes())


if __name__ == "__main__":
    unittest.main()
