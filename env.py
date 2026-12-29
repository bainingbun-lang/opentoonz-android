import sys
from pathlib import Path
sys.path.insert(0, str(Path.home() / "fca-v3"))
from fca.engine import native, recipes

ROOT = Path.home() / "fca-deps/opentoonz"
SYSROOT = Path.home() / "fca-deps/ndk/sysroot"
libraries = native.bionic_libraries(ROOT / "bionic", SYSROOT)
(ROOT / "android.toolchain.cmake").write_text(
    f'set(FCA_API {native.API})\nset(FCA_SYSROOT "{SYSROOT}")\nset(FCA_LIBRARIES "{libraries}")\n'
    f'set(FCA_PREFIXES "{ROOT / "prefix"}")\ninclude("{native.TOOLCHAIN}")\n')
for name in sys.argv[1:]:
    print(name, recipes.build(name, SYSROOT, native.Configuration), flush=True)
