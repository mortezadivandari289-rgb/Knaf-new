#!/usr/bin/env python3
import re
from pathlib import Path

GROOVY = Path("android/app/build.gradle")
KTS = Path("android/app/build.gradle.kts")


def patch_groovy(text: str) -> str:
    if "storeFile keystoreProperties" in text:
        print("already patched")
        return text

    # Load key.properties at top of file (after plugins block if present)
    props = (
        "\ndef keystoreProperties = new Properties()\n"
        "def keystorePropertiesFile = rootProject.file('key.properties')\n"
        "if (keystorePropertiesFile.exists()) {\n"
        "    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\n"
        "}\n\n"
    )

    # Insert props just before android {
    text = text.replace("android {", props + "android {", 1)

    signing = (
        "    signingConfigs {\n"
        "        release {\n"
        "            keyAlias keystoreProperties['keyAlias']\n"
        "            keyPassword keystoreProperties['keyPassword']\n"
        "            storeFile file(keystoreProperties['storeFile'])\n"
        "            storePassword keystoreProperties['storePassword']\n"
        "        }\n"
        "    }\n"
    )

    # Insert signingConfigs right after android {
    text = text.replace(
        props + "android {",
        props + "android {\n" + signing,
        1,
    )

    # Force release buildType to use release signing
    text = re.sub(
        r"signingConfig\s*=?\s*signingConfigs\.debug",
        "signingConfig signingConfigs.release",
        text,
    )

    return text


def patch_kts(text: str) -> str:
    if "storeFile = file" in text and "keyAlias" in text:
        print("already patched kts")
        return text

    header = (
        "import java.util.Properties\n"
        "import java.io.FileInputStream\n\n"
        "val keystoreProperties = Properties()\n"
        "val keystorePropertiesFile = rootProject.file(\"key.properties\")\n"
        "if (keystorePropertiesFile.exists()) {\n"
        "    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n"
        "}\n\n"
    )
    if "val keystoreProperties" not in text:
        text = header + text

    signing = (
        "    signingConfigs {\n"
        "        create(\"release\") {\n"
        "            keyAlias = keystoreProperties[\"keyAlias\"] as String\n"
        "            keyPassword = keystoreProperties[\"keyPassword\"] as String\n"
        "            storeFile = file(keystoreProperties[\"storeFile\"] as String)\n"
        "            storePassword = keystoreProperties[\"storePassword\"] as String\n"
        "        }\n"
        "    }\n"
    )
    if "signingConfigs" not in text:
        text = text.replace("android {", "android {\n" + signing, 1)

    text = text.replace(
        'signingConfig = signingConfigs.getByName("debug")',
        'signingConfig = signingConfigs.getByName("release")',
    )
    text = re.sub(
        r"signingConfig\s*=\s*signingConfigs\.debug",
        'signingConfig = signingConfigs.getByName("release")',
        text,
    )
    return text


def main() -> None:
    if GROOVY.exists():
        original = GROOVY.read_text()
        patched = patch_groovy(original)
        GROOVY.write_text(patched)
        print("=== patched build.gradle ===")
        print(patched)
    elif KTS.exists():
        original = KTS.read_text()
        patched = patch_kts(original)
        KTS.write_text(patched)
        print("=== patched build.gradle.kts ===")
        print(patched)
    else:
        raise SystemExit("no gradle file")


if __name__ == "__main__":
    main()
