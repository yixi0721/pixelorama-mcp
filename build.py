from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
root = Path(__file__).parent
with ZipFile(root/'PixeloramaMCP.zip','w',ZIP_DEFLATED) as z:
    for file in (root/'src/Extensions/PixeloramaMCP').iterdir():
        if file.suffix in {'.gd','.tscn','.json'}:
            z.write(file, file.relative_to(root))
