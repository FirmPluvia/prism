#!/usr/bin/env bash
set -uo pipefail

REPO_URL="https://github.com/FirmPluvia/prism.git"
REPO_DIR_NAME="prism"

log_info()  { printf "\033[1;34m[INFO]\033[0m %s\n" "$*"; }
log_ok()    { printf "\033[1;32m[OK]\033[0m   %s\n" "$*"; }
log_warn()  { printf "\033[1;33m[WARN]\033[0m %s\n" "$*"; }
log_err()   { printf "\033[1;31m[ERR]\033[0m  %s\n" "$*" >&2; }

pause_on_exit() {
  local code=$?
  if [[ $code -ne 0 ]]; then
    echo ""
    log_err "构建脚本已中止 (退出码: $code)。请查看上方错误信息。"
    if [[ -t 0 ]]; then
      read -rp "按回车键退出..." _
    fi
  fi
}
trap pause_on_exit EXIT

require_cmd() {
  local cmd="$1"
  local hint="$2"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    log_err "未检测到 $cmd。$hint"
    exit 1
  fi
}

echo "=========================================="
echo "   棱镜 (Prism) 本地交互式构建脚本"
echo "=========================================="

# 1. 自动检测基础环境
log_info "正在检测基础构建环境..."
require_cmd git "请先安装 Git: https://git-scm.com/"
require_cmd flutter "请先安装 Flutter SDK (stable): https://docs.flutter.dev/get-started/install"

GIT_VER="$(git --version 2>&1 || true)"
FLUTTER_VER="$(flutter --version 2>/dev/null | head -n 1 || true)"
log_ok "Git: ${GIT_VER}"
log_ok "Flutter: ${FLUTTER_VER:-已检测到 flutter}"

# 2. 拉取最新版源码
if [[ -f "pubspec.yaml" ]] && grep -q '^name: prism$' pubspec.yaml 2>/dev/null; then
  log_info "检测到当前已在 prism 仓库目录，正在拉取最新源码..."
  if [[ -n "$(git status --porcelain)" ]]; then
    log_warn "检测到本地存在未提交的修改，跳过自动 git pull，将使用当前工作区源码。"
  else
    git fetch origin main --tags || exit 1
    git pull --ff-only origin main || exit 1
    log_ok "已更新到最新 main 分支 ($(git rev-parse --short HEAD))"
  fi
else
  if [[ -d "$REPO_DIR_NAME/.git" ]]; then
    log_info "检测到 ./$REPO_DIR_NAME 目录，正在拉取最新源码..."
    cd "$REPO_DIR_NAME" || exit 1
    if [[ -z "$(git status --porcelain)" ]]; then
      git fetch origin main --tags || exit 1
      git pull --ff-only origin main || exit 1
      log_ok "已更新到最新 main 分支 ($(git rev-parse --short HEAD))"
    else
      log_warn "目录 $REPO_DIR_NAME 存在未提交修改，跳过自动 git pull。"
    fi
  else
    log_info "正在克隆最新源码 ($REPO_URL)..."
    git clone "$REPO_URL" "$REPO_DIR_NAME" || exit 1
    cd "$REPO_DIR_NAME" || exit 1
    log_ok "克隆完成 ($(git rev-parse --short HEAD))"
  fi
fi

# 3. 下载依赖
log_info "正在下载 Flutter 依赖 (flutter pub get)..."
flutter pub get || exit 1
log_ok "依赖下载完成"

# 4. 提问构建版本与目标平台
echo ""
echo "请选择要构建的目标平台："
echo "  1) Android APK (arm64-v8a) [默认]"
echo "  2) Windows x64"
echo "  3) macOS"
echo "  4) Linux x64"
echo "  5) Web"
read -rp "输入编号 [1-5] (默认 1): " PLATFORM_CHOICE
PLATFORM_CHOICE="${PLATFORM_CHOICE:-1}"

echo ""
echo "请选择构建模式："
echo "  1) Release (正式发布版) [默认]"
echo "  2) Profile (性能分析版)"
echo "  3) Debug   (调试版)"
read -rp "输入编号 [1-3] (默认 1): " MODE_CHOICE
MODE_CHOICE="${MODE_CHOICE:-1}"

case "$MODE_CHOICE" in
  1) BUILD_MODE="release"; MODE_FLAG="--release" ;;
  2) BUILD_MODE="profile"; MODE_FLAG="--profile" ;;
  3) BUILD_MODE="debug";   MODE_FLAG="--debug" ;;
  *) log_err "无效的构建模式选项: $MODE_CHOICE"; exit 1 ;;
esac

DEFAULT_VERSION="$(grep -E '^version:' pubspec.yaml | awk '{print $2}' | tr -d '\r')"
echo ""
read -rp "请输入自定义版本号 (格式如 1.0.1+2，直接回车使用默认 $DEFAULT_VERSION): " CUSTOM_VERSION

VERSION_ARGS=()
if [[ -n "$CUSTOM_VERSION" ]]; then
  if [[ "$CUSTOM_VERSION" == *"+"* ]]; then
    BUILD_NAME="${CUSTOM_VERSION%%+*}"
    BUILD_NUMBER="${CUSTOM_VERSION##*+}"
    VERSION_ARGS+=(--build-name="$BUILD_NAME" --build-number="$BUILD_NUMBER")
  else
    VERSION_ARGS+=(--build-name="$CUSTOM_VERSION")
  fi
  TAG_VER="$CUSTOM_VERSION"
else
  TAG_VER="$DEFAULT_VERSION"
fi

echo ""
read -rp "是否在构建前运行静态分析与测试 (flutter analyze && flutter test)? [y/N]: " RUN_CHECKS
if [[ "${RUN_CHECKS,,}" == "y" ]]; then
  log_info "正在运行 flutter analyze..."
  flutter analyze || exit 1
  log_info "正在运行 flutter test..."
  flutter test || exit 1
  log_ok "静态分析与测试全部通过"
fi

# 5. 按目标平台检查专项环境并执行构建输出
mkdir -p dist

case "$PLATFORM_CHOICE" in
  1)
    log_info "正在检测 Android 构建环境..."
    require_cmd java "构建 Android APK 需要 JDK 21。"
    if [[ -z "${ANDROID_HOME:-}" && -z "${ANDROID_SDK_ROOT:-}" ]]; then
      log_warn "未检测到 ANDROID_HOME / ANDROID_SDK_ROOT 环境变量，若构建失败请检查 Android SDK 配置。"
    fi
    if [[ -f "android/key.properties" && -f "android/app/release-keystore.jks" ]]; then
      log_ok "检测到正式签名配置 android/key.properties"
    else
      log_warn "未检测到正式签名配置，将自动回退使用 debug 签名。"
    fi

    log_info "开始构建 Android arm64-v8a ($BUILD_MODE)..."
    flutter build apk "$MODE_FLAG" --target-platform android-arm64 --no-pub "${VERSION_ARGS[@]}" || exit 1

    SRC_APK="build/app/outputs/flutter-apk/app-${BUILD_MODE}.apk"
    OUT_DIR="dist/android"
    mkdir -p "$OUT_DIR"
    OUT_FILE="${OUT_DIR}/prism-${TAG_VER}-android-arm64-v8a-${BUILD_MODE}.apk"
    cp "$SRC_APK" "$OUT_FILE" || exit 1
    log_ok "构建成功！输出文件：$(pwd)/$OUT_FILE"
    ls -lh "$OUT_FILE"
    ;;
  2)
    log_info "开始构建 Windows x64 ($BUILD_MODE)..."
    flutter build windows "$MODE_FLAG" --no-pub "${VERSION_ARGS[@]}" || exit 1
    OUT_DIR="dist/windows/prism-${TAG_VER}-windows-${BUILD_MODE}"
    mkdir -p "$OUT_DIR"
    cp -r "build/windows/x64/runner/${BUILD_MODE^}"/* "$OUT_DIR/" 2>/dev/null || \
      cp -r build/windows/x64/runner/* "$OUT_DIR/"
    log_ok "构建成功！输出目录：$(pwd)/$OUT_DIR"
    ;;
  3)
    log_info "开始构建 macOS ($BUILD_MODE)..."
    flutter build macos "$MODE_FLAG" --no-pub "${VERSION_ARGS[@]}" || exit 1
    log_ok "构建成功！产物位于：$(pwd)/build/macos/Build/Products/"
    ;;
  4)
    log_info "开始构建 Linux x64 ($BUILD_MODE)..."
    flutter build linux "$MODE_FLAG" --no-pub "${VERSION_ARGS[@]}" || exit 1
    OUT_DIR="dist/linux/prism-${TAG_VER}-linux-${BUILD_MODE}"
    mkdir -p "$OUT_DIR"
    cp -r build/linux/x64/"$BUILD_MODE"/bundle/* "$OUT_DIR/" || exit 1
    log_ok "构建成功！输出目录：$(pwd)/$OUT_DIR"
    ;;
  5)
    log_info "开始构建 Web ($BUILD_MODE)..."
    flutter build web "$MODE_FLAG" --no-pub "${VERSION_ARGS[@]}" || exit 1
    OUT_DIR="dist/web/prism-${TAG_VER}-web"
    mkdir -p "$OUT_DIR"
    cp -r build/web/* "$OUT_DIR/" || exit 1
    log_ok "构建成功！输出目录：$(pwd)/$OUT_DIR"
    ;;
  *)
    log_err "无效的平台选项: $PLATFORM_CHOICE"
    exit 1
    ;;
esac

if [[ -t 0 ]]; then
  echo ""
  read -rp "全部完成，按回车键退出..." _
fi
