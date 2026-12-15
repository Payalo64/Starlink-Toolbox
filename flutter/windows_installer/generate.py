"""Generate WiX source from a complete Windows build."""
import argparse
import hashlib
import re
import uuid
from pathlib import Path
import xml.etree.ElementTree as ET

NS = "http://wixtoolset.org/schemas/v4/wxs"
UPGRADE = uuid.UUID("960fe1b2-3849-4ed7-9903-8c6125c705ea")
ET.register_namespace("", NS)

def element(parent, name, **attrs):
    return ET.SubElement(parent, f"{{{NS}}}{name}", attrs)

def identifier(prefix, relative):
    return prefix + hashlib.sha256(relative.casefold().encode()).hexdigest()[:32]

def generate(bundle, output, version):
    bundle = Path(bundle).resolve(strict=True)
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise ValueError("MSI version must have three numeric parts")
    major, minor, build = map(int, version.split("."))
    if major > 255 or minor > 255 or build > 65535:
        raise ValueError("MSI version out of range")
    for needed in ("starlink_toolbox.exe", "flutter_windows.dll", "data/flutter_assets"):
        if not (bundle / needed).exists():
            raise ValueError("Incomplete bundle: " + needed)
    output = Path(output).resolve()
    if output.is_relative_to(bundle):
        raise ValueError("Output must be outside bundle")
    wix = ET.Element(f"{{{NS}}}Wix")
    package = element(wix, "Package", Name="STARLINK TOOLBOX",
        Manufacturer="Payalnik Tech", Version=version, Language="1033",
        Scope="perMachine", UpgradeCode=str(UPGRADE), InstallerVersion="500")
    element(package, "MajorUpgrade", Schedule="afterInstallInitialize",
        DowngradeErrorMessage="A newer STARLINK TOOLBOX is already installed.")
    element(package, "MediaTemplate", EmbedCab="yes")
    programs = element(package, "StandardDirectory", Id="ProgramFiles64Folder")
    vendor = element(programs, "Directory", Id="VendorFolder", Name="PayalnikTech")
    install = element(vendor, "Directory", Id="INSTALLFOLDER", Name="StarlinkToolbox")
    dirs = {".": install}
    components = []
    seen = set()
    for source in sorted(bundle.rglob("*")):
        if source.is_symlink():
            raise ValueError("Symlink in bundle")
        if not source.is_file():
            continue
        rel = source.relative_to(bundle).as_posix()
        if rel.casefold() in seen:
            raise ValueError("Duplicate: " + rel)
        seen.add(rel.casefold())
        current = "."
        for part in source.relative_to(bundle).parent.parts:
            child = part if current == "." else current + "/" + part
            if child not in dirs:
                dirs[child] = element(dirs[current], "Directory",
                    Id=identifier("d", child), Name=part)
            current = child
        cid = identifier("c", rel)
        fid = "ToolboxExe" if rel == "starlink_toolbox.exe" else identifier("f", rel)
        comp = element(dirs[current], "Component", Id=cid,
            Guid=str(uuid.uuid5(UPGRADE, "file:" + rel.casefold())), Bitness="always64")
        element(comp, "File", Id=fid, Source=str(source), KeyPath="yes")
        components.append(cid)
    for folder, cid in (("ProgramMenuFolder", "StartMenuShortcut"), ("DesktopFolder", "DesktopShortcut")):
        directory = element(package, "StandardDirectory", Id=folder)
        comp = element(directory, "Component", Id=cid,
            Guid=str(uuid.uuid5(UPGRADE, cid)), Bitness="always64")
        element(comp, "Shortcut", Id=cid+"Link", Name="STARLINK TOOLBOX",
            Target="[#ToolboxExe]", WorkingDirectory="INSTALLFOLDER")
        element(comp, "RegistryValue", Root="HKLM",
            Key=r"Software\PayalnikTech\StarlinkToolbox", Name=cid,
            Type="integer", Value="1", KeyPath="yes")
        components.append(cid)
    feature = element(package, "Feature", Id="Complete", Title="STARLINK TOOLBOX", Level="1")
    for cid in components:
        element(feature, "ComponentRef", Id=cid)
    output.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(wix, space="  ")
    ET.ElementTree(wix).write(output, encoding="utf-8", xml_declaration=True)

if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("bundle")
    p.add_argument("output")
    p.add_argument("--version", required=True)
    args = p.parse_args()
    generate(args.bundle, args.output, args.version)
