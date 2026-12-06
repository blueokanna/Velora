# Velora

[English documentation](README_EN.md)

<img src="assets/light.png" width="80" height="80" alt="Velora 应用图标">

Velora 是一个基于 Flutter 和 Rust 的阅读器，支持本地书籍、Markdown、漫画和音频，也可通过用户导入的书源搜索并阅读在线小说及漫画。书架保存已导入的内容、阅读进度和书签。

## 应用截图

<table>
  <tr>
    <th>书架 · 初次使用</th>
    <th>书源 · 导入入口</th>
    <th>设置 · AMOLED</th>
  </tr>
  <tr>
    <td><img src="assets/image-1.png" width="240" alt="Velora 书架，显示空书架和导入书籍按钮"></td>
    <td><img src="assets/image-2.png" width="240" alt="Velora 书源页，显示空书源列表和 JSON 导入按钮"></td>
    <td><img src="assets/image-3.png" width="240" alt="Velora 设置页，显示 AMOLED 深色主题"></td>
  </tr>
</table>

以上截图来自仓库中的早期应用版本，展示主要入口和主题效果。

<img src="assets/reader-markdown.png" width="380" alt="Velora Markdown 阅读界面中的傅里叶级数、行内公式与块级积分公式">

Markdown 阅读示例由当前阅读组件渲染，包含行内与块级 TeX 公式。

## 阅读与导入

| 内容 | 格式或来源 | 阅读能力 |
| --- | --- | --- |
| 文本与电子书 | TXT、EPUB、MOBI、AZW3 | 分页、目录、书签与进度恢复。TXT 支持常见编码，EPUB 按 spine 读取正文，MOBI/AZW3 支持可解码的未加密 PalmDOC 内容。 |
| Markdown | `.md`、`.markdown` | GFM 表格、代码块、文档目录、相对路径及 HTTP(S) 图片、TeX 数学排版。 |
| 本地漫画 | CBZ、含图片的 ZIP | JPG、PNG、WebP、GIF 自然排序，逐页解压、缩放与进度恢复。单页解压上限为 64 MiB。 |
| 音频 | MP3、M4A、AAC、OGG、OPUS、WAV、FLAC | 播放、跳转、拖动进度和倍速。编解码支持取决于目标平台的媒体实现。 |
| 在线小说与漫画 | 用户导入的 Legado／阅读书源 JSON | 发现、搜索、详情、目录及章节。漫画章节可包含图片与旁白。 |

在 **书架 → 导入书籍** 中选择文件。Android 支持通过系统文件管理器的「打开方式」交给 Velora，`content://` 文档以流式方式复制到应用私有目录。正文解析在设备上完成。

Markdown 支持行内 `$…$`、`\(…\)`，以及独占一行或由独立起止行围成的 `$$…$$`、`\[…\]`。`flutter_math_fork` 处理分式、根式、矩阵和对齐等 TeX 数学结构，过宽的块级公式可横向滚动。公式解析失败时显示其源码。完整 LaTeX 文档、外部宏包、DRM 及部分 Kindle 压缩格式超出当前支持范围。

界面和默认正文使用系统字体及字形回退。**设置 → 阅读字体** 支持搜索 Google Fonts，以及导入本地 TTF/OTF。Google Fonts 按选择加载和缓存，本地字体单文件上限为 32 MiB，目录最多保存 24 项。已保存的字体暂时不可用时，本次阅读回退到系统字体并保留原选择。

## 在线书源

新安装的书源列表为空。使用 **书源 → 导入 JSON** 添加获得授权的内容来源，可粘贴单项或数组形式的 JSON，也可导入 HTTP(S) 地址。使用公共版权或开放授权内容时，以内容提供方公布的许可及服务条款为准。

- 搜索、发现、详情、目录与正文支持常见 Legado 静态规则，包括 CSS 选择器、部分 XPath、JSON 路径和正则提取。规则可描述 GET/POST、请求头和响应字符编码。
- `bookSourceType` 的 `0`、`1`、`2` 分别对应文本、音频和图片。媒体规则应解析出可直接访问的 HTTP(S) 资源。任意 JavaScript、Java API、登录及站点验证流程超出兼容范围。
- 书源运行时提供超时、取消、有限重试、每源并发限制和熔断。书源导入及 Rust 规则运行时的单次响应上限为 8 MiB。

## 界面与渲染

- 形状和颜色基于 Material Design 3 Expressive 指南。界面采用 `ColorScheme` 的语义角色、圆角形状、按压反馈和本地 Material Symbols Rounded 字形，支持浅色、深色、系统动态色及 AMOLED。 [Material 3 形状规范](https://m3.material.io/styles/shape/overview-principles)
- 导航、界面状态切换和翻页共用动效配置，通过 Flutter 的帧调度与合成路径呈现。翻页从拖拽位置和松手速度接续弹簧运动，复用当前页和目标页的渲染子树，并遵循系统的减少动态效果设置。
- 书架按视口构建网格。Flutter 图片缓存上限为 120 项、32 MiB，漫画按视口尺寸限制解码尺寸，CBZ 导入会直接读取 ZIP 文件目录。TXT 使用编码探测、范围读取和本地分页缓存。缓存上限仅适用于缓存内对象，进程内存仍随文档、解码器和系统实现变化。

## 开发与验证

Android CI 使用 Flutter `3.44.6`、Rust `1.97.0`、Java `17`、Android SDK `36` 和 NDK `28.2.13676358`。编译流程同时锁定 Dart、Rust 与 Cargokit 的依赖。 [Android CI 工作流](.github/workflows/android-release.yml)

```sh
flutter pub get --enforce-lockfile
flutter analyze --fatal-infos lib test integration_test
flutter test test
cargo test --locked --manifest-path rust/Cargo.toml
```

Cargokit 构建工具拥有独立的依赖和分析配置。在 `rust_builder/cargokit/build_tool` 中执行 `dart pub get --enforce-lockfile` 和 `dart analyze --fatal-infos`。

```sh
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
flutter run
flutter build apk --release --split-per-abi
```

修改公开 Rust API 后，运行下列命令并提交 `lib/src/rust/` 和 `rust/src/frb_generated.rs` 的更新。

```sh
cargo install cargo-expand --version 1.0.112 --locked
cargo install flutter_rust_bridge_codegen --version 2.12.0 --locked
flutter_rust_bridge_codegen generate --config-file flutter_rust_bridge.yaml
```

## Android 发布

推送与 `pubspec.yaml` 版本号一致的 `v` 标签即可触发发布，例如 `1.0.0+1` 对应 `v1.0.0`。手动运行工作流时，可填写指向所选提交的现有 `release_tag`。普通分支构建将 APK 保存为 Actions 附件。

正式发布从本次构建的 APK 签名，校验签名证书、APK 签名和 ZIP 对齐，再上传 `armeabi-v7a`、`arm64-v8a`、`x86_64` 三个 APK 及 `SHA256SUMS.txt`。所有附件上传成功后，工作流才公开 Release。已有的公开版本保留原有附件。 [GitHub Releases](https://github.com/blueokanna/Velora/releases)

APK 文件名采用 `velora-<标签>-android-<ABI>.apk`。将三个 APK 与 `SHA256SUMS.txt` 下载到同一目录，用 `sha256sum --check SHA256SUMS.txt` 校验。只下载了适合设备的 APK 时，可用 PowerShell 的 `Get-FileHash -Algorithm SHA256 <APK文件>` 计算摘要，再与清单中的对应条目比较。

在仓库 **Settings → Secrets and variables → Actions** 配置 `ANDROID_KEYSTORE_BASE64`、`ANDROID_KEYSTORE_PASSWORD`、`ANDROID_KEY_ALIAS` 和 `ANDROID_KEY_PASSWORD`。`ANDROID_KEYSTORE_BASE64` 使用 keystore 文件的 Base64 编码。Android 覆盖安装要求发布版本保持签名身份一致。 [Android 应用签名](https://developer.android.com/studio/publish/app-signing)

## 许可证

Velora 采用 GNU Affero General Public License v3.0。书籍、漫画、音频、字体和第三方书源各自受其许可约束。 [项目许可证](LICENSE) · [Material Symbols 许可证](assets/material-symbols-LICENSE.txt)
