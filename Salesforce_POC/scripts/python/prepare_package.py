import argparse
import os
import xml.etree.ElementTree as ET


TYPE_MAP = [
    ("classes", "ApexClass", ".cls"),
    ("triggers", "ApexTrigger", ".trigger"),
    ("pages", "ApexPage", ".page"),
    ("components", "ApexComponent", ".component"),
    ("staticresources", "StaticResource", ""),
    ("objects", "CustomObject", ".object"),
    ("lwc", "LightningComponentBundle", ""),
    ("aura", "AuraDefinitionBundle", ""),
    ("permissionsets", "PermissionSet", ".permissionset"),
    ("flows", "Flow", ".flow"),
]


def metadata_type(path):
    normalized = path.replace("\\", "/")
    if "/main/default/" not in normalized:
        return None
    relative = normalized.split("/main/default/", 1)[1]
    for directory, metadata_name, extension in TYPE_MAP:
        prefix = directory + "/"
        if relative.startswith(prefix):
            member = relative[len(prefix):]
            if extension:
                member = member[:-len(extension)] if member.endswith(extension) else member
            else:
                member = member.split("/", 1)[0]
            return metadata_name, member
    return None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--changed-files", required=True)
    parser.add_argument("--output", required=True)
    args = parser.parse_args()

    members = {}
    with open(args.changed_files, "r", encoding="utf-8") as source:
        for line in source:
            mapped = metadata_type(line.strip())
            if mapped:
                metadata_name, member = mapped
                members.setdefault(metadata_name, set()).add(member)

    ET.register_namespace("", "http://soap.sforce.com/2006/04/metadata")
    package = ET.Element("Package", {"xmlns": "http://soap.sforce.com/2006/04/metadata"})
    for metadata_name in sorted(members):
        package_type = ET.SubElement(package, "types")
        for member in sorted(members[metadata_name]):
            ET.SubElement(package_type, "members").text = member
        ET.SubElement(package_type, "name").text = metadata_name
    ET.SubElement(package, "version").text = "68.0"
    os.makedirs(os.path.dirname(os.path.abspath(args.output)), exist_ok=True)
    ET.ElementTree(package).write(args.output, encoding="UTF-8", xml_declaration=True)


if __name__ == "__main__":
    main()
