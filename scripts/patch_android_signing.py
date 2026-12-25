#!/usr/bin/env python3
"""Patch android/app/build.gradle(.kts) for stable release signing."""
from pathlib import Path

def patch_groovy(path: Path) -> None:
    text = path.read_text()
    if "signingConfigs" in text and "keyAlias" in text:
        print("already patched groovy")
        return

    inject = (
        "def keystoreProperties = new Properties()\n"
        "def keystorePropertiesFile = rootProject.file('key.properties')\n"
        "if (keystorePropertiesFile.exists()) {\n"
        "    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\n"
        "}\n\n"
    )
    if "android {" in text and "keystoreProperties" not in text:
        text = text.replace("android {", inject + "android {", 1)

    signing_block = (
        "    signingConfigs {\n"
        "        release {\n"
        "            keyAlias keystoreProperties['keyAlias']\n"
        "            keyPassword keystoreProperties['keyPassword']\n"
        "            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null\n"
        "            storePassword keystoreProperties['storePassword']\n"
        "        }\n"
        "    }\n"
    )

    if "signingConfigs" not in text:
        # Insert before buildTypes
        if "buildTypes {" in text:
            text = text.replace("buildTypes {", signing_block + "\n    buildTypes {", 1)
        else:
            # Insert near end of android block – rare
            text = text.replace("defaultConfig {", signing_block + "\n    defaultConfig {", 1)

    # Point release buildType to release signing
    text = text.replace(
        "signingConfig = signingConfigs.debug",
        "signingConfig signingConfigs.release",
    )
    text = text.replace(
        "signingConfig signingConfigs.debug",
        "signingConfig signingConfigs.release",
    )

    path.write_text(text)
    print("patched groovy", path)


def patch_kts(path: Path) -> None:
    text = path.read_text()
    if "keystoreProperties" in text:
        print("already patched kts")
        return

    inject = (
        "import java.util.Properties\n"
        "import java.io.FileInputStream\n\n"
        "val keystoreProperties = Properties()\n"
        "val keystorePropertiesFile = rootProject.file(\"key.properties\")\n"
        "if (keystorePropertiesFile.exists()) {\n"
        "    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n"
        "}\n\n"
    )
    if not text.startswith("import java.util.Properties"):
        text = inject + text

    signing_block = (
        "    signingConfigs {\n"
        "        create(\"release\") {\n"
        "            keyAlias = keystoreProperties[\"keyAlias\"] as String\n"
        "            keyPassword = keystoreProperties[\"keyPassword\"] as String\n"
        "            storeFile = keystoreProperties[\"storeFile\"]?.let { file(it as String) }\n"
        "            storePassword = keystoreProperties[\"storePassword\"] as String\n"
        "        }\n"
        "    }\n"
    )

    if "signingConfigs" not in text and "buildTypes" in text:
        text = text.replace("buildTypes {", signing_block + "\n    buildTypes {", 1)

    text = text.replace(
        "signingConfig = signingConfigs.getByName(\"debug\")",
        "signingConfig = signingConfigs.getByName(\"release\")",
    )
    text = text.replace(
        "signingConfig = signingConfigs.debug",
        "signingConfig = signingConfigs.getByName(\"release\")",
    )

    path.write_text(text)
    print("patched kts", path)


def main() -> None:
    groovy = Path("android/app/build.gradle")
    kts = Path("android/app/build.gradle.kts")
    if groovy.exists():
        patch_groovy(groovy)
    elif kts.exists():
        patch_kts(kts)
    else:
        raise SystemExit("no android app build.gradle found")


if __name__ == "__main__":
    main()
