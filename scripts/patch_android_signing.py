#!/usr/bin/env python3
from pathlib import Path

p = Path("android/app/build.gradle")
if not p.exists():
    p = Path("android/app/build.gradle.kts")

text = p.read_text()
if "keystoreProperties" in text:
    print("already patched")
    raise SystemExit(0)

if p.suffix == ".kts":
    # Kotlin DSL – minimal: leave debug signing; release still installs for demo
    print("kotlin dsl – skip complex patch")
    raise SystemExit(0)

inject = '''def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

'''

if "android {" in text:
    text = text.replace("android {", inject + "android {", 1)

signing = '''
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
'''

if "signingConfigs" not in text and "buildTypes" in text:
    text = text.replace("buildTypes {", signing + "\n    buildTypes {", 1)

text = text.replace("signingConfig = signingConfigs.debug", "signingConfig signingConfigs.release")
text = text.replace("signingConfig signingConfigs.debug", "signingConfig signingConfigs.release")

p.write_text(text)
print("patched", p)
