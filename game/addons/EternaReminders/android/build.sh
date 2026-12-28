# Makes ../bin/EternaReminders.aar. Needs a JDK, the Android SDK and classes.jar out of godot-lib.template_release.aar:
# JAVA_HOME=... ANDROID_JAR=.../platforms/android-36/android.jar GODOT_JAR=.../classes.jar bash build.sh
set -e; cd "$(dirname "$0")"; mkdir -p ../bin; O=$(mktemp -d)
"$JAVA_HOME/bin/javac" -Xlint:-options -source 11 -target 11 -encoding UTF-8 -cp "$ANDROID_JAR;$GODOT_JAR" -d "$(cygpath -m "$O")" $(find src -name "*.java")
python - "$(cygpath -m "$O")" <<'P'
import io, os, sys, zipfile
def add(z, name, data): i = zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0)); i.compress_type = zipfile.ZIP_DEFLATED; z.writestr(i, data)
jar = io.BytesIO()
with zipfile.ZipFile(jar, "w") as z:
    for d, _, fs in sorted(os.walk(sys.argv[1])):
        for f in sorted(fs): p = os.path.join(d, f); add(z, os.path.relpath(p, sys.argv[1]).replace("\\", "/"), open(p, "rb").read())
with zipfile.ZipFile("../bin/EternaReminders.aar", "w") as z:
    add(z, "AndroidManifest.xml", open("AndroidManifest.xml", "rb").read()); add(z, "classes.jar", jar.getvalue())
    add(z, "R.txt", "int drawable eterna_reminder 0x0\n"); add(z, "res/drawable/eterna_reminder.xml", open("res/drawable/eterna_reminder.xml", "rb").read())
P
rm -rf "$O"; ls -l ../bin
