"""将儿童口语提示和校订后的注音写成运行时词表。"""
from pathlib import Path
from pypinyin import lazy_pinyin, Style

root = Path(__file__).resolve().parent.parent
rows = []
for i, line in enumerate((root / "tools/车辆表.txt").read_text().splitlines()):
    name, color, use = line.split("|")
    pinyin = " ".join(lazy_pinyin(name, style=Style.TONE))
    readings = {"起重机":"qǐ zhòng jī", "装载机":"zhuāng zài jī", "房车":"fáng chē",
        "消防车":"xiāo fáng chē", "喷灌车":"pēn guàn chē", "打捆机":"dǎ kǔn jī",
        "垃圾车":"lā jī chē", "脚踏船":"jiǎo tà chuán", "冷藏车":"lěng cáng chē",
        "洒水车":"sǎ shuǐ chē", "电动踏板车":"diàn dòng tà bǎn chē", "卡丁车":"kǎ dīng chē",
        "巡逻摩托":"xún luó mó tuō", "边三轮摩托":"biān sān lún mó tuō"}
    pinyin = readings.get(name,pinyin)
    rows.append(f"{name}|{color}|{use}|{pinyin}")
    print(i,name,pinyin)
assert len(rows)==96
(root / "app/src/main/assets/fleet.txt").write_text("\n".join(rows)+"\n")
