from pathlib import Path
import re

manifest = Path("android/app/src/main/AndroidManifest.xml")
text = manifest.read_text(encoding="utf-8")
permission = '    <uses-permission android:name="android.permission.USE_BIOMETRIC"/>\n'
if "android.permission.USE_BIOMETRIC" not in text:
    text = text.replace("<application", permission + "    <application", 1)
manifest.write_text(text, encoding="utf-8")

activities = list(Path("android/app/src/main/kotlin").rglob("MainActivity.kt"))
if activities:
    activity = activities[0]
    source = activity.read_text(encoding="utf-8")
    source = source.replace("FlutterActivity", "FlutterFragmentActivity")

    if "import io.flutter.embedding.engine.FlutterEngine" not in source:
        source = source.replace(
            "import io.flutter.embedding.android.FlutterFragmentActivity",
            "import io.flutter.embedding.android.FlutterFragmentActivity\n"
            "import io.flutter.embedding.engine.FlutterEngine\n"
            "import io.flutter.plugin.common.MethodChannel",
        )

    exit_handler = """
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "knaf/app_exit")
            .setMethodCallHandler { call, result ->
                if (call.method == "exitApp") {
                    result.success(true)
                    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.LOLLIPOP) {
                        finishAndRemoveTask()
                    } else {
                        finish()
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
"""
    if "knaf/app_exit" not in source:
        source = re.sub(
            r"class MainActivity\\s*:\\s*FlutterFragmentActivity\\s*\\(\\s*\\)\\s*(?:\\{\\s*\\})?",
            "class MainActivity : FlutterFragmentActivity() {\\n" + exit_handler + "\\n}",
            source,
            count=1,
        )
    activity.write_text(source, encoding="utf-8")

for gradle in (Path("android/app/build.gradle"), Path("android/app/build.gradle.kts")):
    if gradle.exists():
        source = gradle.read_text(encoding="utf-8")
        source = source.replace("minSdk = flutter.minSdkVersion", "minSdk = 23")
        source = source.replace("minSdkVersion flutter.minSdkVersion", "minSdkVersion 23")
        gradle.write_text(source, encoding="utf-8")
