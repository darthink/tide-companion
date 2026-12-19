"""Runs the addon against a stand-in WoW API.  Needs: pip install lupa
Usage: python run.py"""
from pathlib import Path
from lupa.lua51 import LuaRuntime

root = Path(__file__).resolve().parent.parent
files = [line.strip().replace("\\", "/") for line in (root / "TideCompanion.toc").read_text().splitlines()
         if line.strip() and not line.startswith("#")]


def load(saved="nil"):
    lua = LuaRuntime()
    lua.execute((root / "tests" / "wowmock.lua").read_text())
    lua.execute("TideCompanionDB = " + saved)
    loader = lua.eval("function(src, name, ns) assert(loadstring(src, name))('TideCompanion', ns) end")
    ns = lua.table()
    lua.globals().TideNS = ns
    for name in files:
        loader((root / name).read_text(), name, ns)
    lua.execute("fire('ADDON_LOADED', 'TideCompanion'); fire('PLAYER_ENTERING_WORLD', true, false)")
    return lua


for spec in sorted((root / "tests").glob("spec_*.lua")):
    saved = "nil"
    if spec.stem == "spec_upgrade":
        saved = """{announce=true, total={catches=5,items=5,started=1,casts=9,escaped=1},
          recent={{link="|Hitem:6289|h[Snapper]|h", count=2}, {count=1}}}"""
    if spec.stem == "spec_upgrade_02":
        saved = """{scope="total", trackerPosition={"TOP","TOP",1,2},
          total={catches=7,items=7,started=1,species={[6289]=7}},
          info={[6289]={link="|Hitem:6289|h[Snapper]|h", first=1}}, recent={}}"""
    if spec.stem == "spec_upgrade_v2":
        saved = """{version=2, total={catches=4}, info={[6289]={link="|Hitem:6289|h[Snapper]|h"}},
          zones={Durotar={["Razor Hill"]={casts=9,catches=4,escaped=1,notHooked=0,species={[6289]=4}}}}}"""
    if spec.stem == "spec_robust":
        saved = """{version=3, total={catches=1}, info={[6289]={link="|Hitem:6289|h[Snapper]|h"}},
          zones={Durotar={["Razor Hill"]={catches=3}}},
          sessions={{started=1, species={[6289]=2}}, {started=2}},
          _backup={total={catches=1}}, _backupAt=-700000}"""
    if spec.stem == "spec_upgrade_failed":
        saved = """{total={catches=5}, recent=true}"""
    load(saved).execute(spec.read_text())
    print("passed", spec.stem)
