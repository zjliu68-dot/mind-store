"""Transcribe the 33 localized DCSE-J items and lookup scores from the source DOCX."""

import json
import zipfile
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[3]
SOURCE = next(ROOT.glob("*/DCSE-J*.docx"))
OUTPUT = Path(__file__).resolve().parents[1] / "data" / "dcsej_full.json"
NS = {"w": "http://schemas.openxmlformats.org/wordprocessingml/2006/main"}
STORIES = [
    ("excursion", "假期出游去哪里", "Ex", 6),
    ("teamwork", "小组合作任务", "T", 6),
    ("moving", "搬到新城市并寻找新朋友", "Ci", 7),
    ("festival", "校园艺术节", "F", 7),
    ("birthday", "他们不肯给我买想要的东西", "Co", 7),
]

with zipfile.ZipFile(SOURCE) as archive:
    xml = ET.fromstring(archive.read("word/document.xml"))
lines = [
    "".join(node.itertext()).strip()
    for node in xml.findall(".//w:body//w:p", NS)
]
lines = [line for line in lines if line]

stories = []
for story_id, title, prefix, count in STORIES:
    items = []
    for number in range(1, count + 1):
        item_id = f"{prefix}{number}"
        positions = [i for i, line in enumerate(lines) if line == item_id]
        assert len(positions) == 2, (item_id, positions)
        question_at, scores_at = positions
        prompt = lines[question_at + 1]
        options = lines[question_at + 2:question_at + 7]
        scores = [float(value) for value in lines[scores_at + 1:scores_at + 6]]
        assert len(options) == len(scores) == 5
        items.append({"id": item_id, "prompt": prompt, "options": options, "scores": scores})
    stories.append({"id": story_id, "title": title, "items": items})

OUTPUT.write_text(json.dumps({"instrument": "DCSE-J", "stories": stories}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print(f"Wrote {sum(len(s['items']) for s in stories)} items to {OUTPUT}")
