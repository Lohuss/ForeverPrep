"""Build and check an installable addon from its TOC and bundled resources."""
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile

root = Path(__file__).resolve().parents[1]
toc = root / "ForeverPrep.toc"
lines = toc.read_text().splitlines()
version = next(line.split(": ", 1)[1] for line in lines if line.startswith("## Version:"))
scripts = [root / line.replace("\\", "/") for line in lines if line.endswith(".lua")]
files = [toc, *scripts, *root.glob("*.md"), root / "README.txt"]
files.extend(file for file in (root / "Media").rglob("*") if file.is_file())
archive = root / ("ForeverPrep-" + version.lstrip("v") + ".zip")
with ZipFile(archive, "w", ZIP_DEFLATED) as output:
    for file in sorted(files):
        output.write(file, "ForeverPrep/" + file.relative_to(root).as_posix())
with ZipFile(archive) as check:
    assert check.testzip() is None
    assert len(check.namelist()) == len(set(check.namelist()))
    for file in files:
        assert check.read("ForeverPrep/" + file.relative_to(root).as_posix()) == file.read_bytes()
    print(archive.name, len(files), "files verified")
