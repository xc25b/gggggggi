#!/data/data/com.termux/files/usr/bin/bash
# ============================================================================
# termux_build.sh
# سكريبت واحد يجهّز بيئة البناء داخل Termux بالكامل، يسحب مشروع الأذكار
# من GitHub، ثم يبنيه إلى ملف APK يعمل على أندرويد 7 حتى 14 (كل الأجهزة).
#
# الاستخدام:
#   termux-setup-storage        (مرة واحدة، لمنح Termux إذن التخزين)
#   pkg install -y git
#   git clone <رابط-سكريبت-البناء أو انسخ هذا الملف يدويًا>
#   chmod +x termux_build.sh
#   ./termux_build.sh https://github.com/USERNAME/REPO.git
#
# الناتج: ملف APK جاهز داخل ~/storage/downloads/azkar-app.apk
# ============================================================================

set -e

REPO_URL="${1:?يجب تمرير رابط مستودع GitHub كوسيط: ./termux_build.sh https://github.com/USER/REPO.git}"
PROJECT_DIR="$HOME/azkar-build"
SDK_DIR="$HOME/android-sdk"
GRADLE_VERSION="8.7"
GRADLE_DIR="$HOME/gradle-$GRADLE_VERSION"
CMDLINE_TOOLS_URL="https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip"
GRADLE_URL="https://services.gradle.org/distributions/gradle-$GRADLE_VERSION-bin.zip"

echo "=============================================="
echo "  1/6  تحديث الحزم وتثبيت المتطلبات الأساسية"
echo "=============================================="
pkg update -y
pkg install -y wget unzip git openjdk-17 aapt

echo "=============================================="
echo "  2/6  تحميل وإعداد Android SDK (أدوات سطر الأوامر)"
echo "=============================================="
mkdir -p "$SDK_DIR/cmdline-tools"
if [ ! -d "$SDK_DIR/cmdline-tools/latest" ]; then
    cd "$HOME"
    wget -q --show-progress -O cmdline-tools.zip "$CMDLINE_TOOLS_URL"
    unzip -q cmdline-tools.zip -d "$SDK_DIR/cmdline-tools"
    mv "$SDK_DIR/cmdline-tools/cmdline-tools" "$SDK_DIR/cmdline-tools/latest"
    rm cmdline-tools.zip
fi

export ANDROID_HOME="$SDK_DIR"
export ANDROID_SDK_ROOT="$SDK_DIR"
export PATH="$SDK_DIR/cmdline-tools/latest/bin:$SDK_DIR/platform-tools:$PATH"

echo "=============================================="
echo "  3/6  قبول التراخيص وتثبيت مكونات SDK اللازمة"
echo "=============================================="
yes | sdkmanager --sdk_root="$SDK_DIR" --licenses > /dev/null 2>&1 || true
sdkmanager --sdk_root="$SDK_DIR" \
    "platform-tools" \
    "platforms;android-34" \
    "build-tools;34.0.0"

echo "=============================================="
echo "  4/6  تحميل Gradle $GRADLE_VERSION (بدون الاعتماد على gradlew)"
echo "=============================================="
if [ ! -d "$GRADLE_DIR" ]; then
    cd "$HOME"
    wget -q --show-progress -O gradle.zip "$GRADLE_URL"
    unzip -q gradle.zip
    rm gradle.zip
fi
export PATH="$GRADLE_DIR/bin:$PATH"

echo "=============================================="
echo "  5/6  استنساخ المشروع من GitHub"
echo "=============================================="
rm -rf "$PROJECT_DIR"
git clone "$REPO_URL" "$PROJECT_DIR"
cd "$PROJECT_DIR"

# التأكد من ملف local.properties يشير لمسار الـ SDK داخل Termux
cat > local.properties << EOF
sdk.dir=$SDK_DIR
EOF

echo "=============================================="
echo "  6/6  بناء الـ APK (نسخة Debug تعمل مباشرة)"
echo "=============================================="
gradle assembleDebug --no-daemon -Dorg.gradle.jvmargs="-Xmx1536m"

APK_PATH=$(find "$PROJECT_DIR" -name "*-debug.apk" | head -n 1)

if [ -z "$APK_PATH" ]; then
    echo "❌ لم يتم العثور على ملف APK، راجع رسائل الخطأ أعلاه."
    exit 1
fi

mkdir -p "$HOME/storage/downloads" 2>/dev/null || true
if [ -d "$HOME/storage/downloads" ]; then
    cp "$APK_PATH" "$HOME/storage/downloads/azkar-app.apk"
    echo ""
    echo "✅ تم البناء بنجاح!"
    echo "📱 الملف موجود في: مجلد التنزيلات (Downloads) باسم azkar-app.apk"
    echo "   ثبّته مباشرة من تطبيق إدارة الملفات في هاتفك."
else
    echo ""
    echo "✅ تم البناء بنجاح!"
    echo "📱 الملف موجود في: $APK_PATH"
    echo "   شغّل الأمر التالي أولاً إذا لم يظهر مجلد storage:"
    echo "   termux-setup-storage"
fi
