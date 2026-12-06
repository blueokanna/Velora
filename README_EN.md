# Velora

[简体中文文档](README.md)

<img src="assets/light.png" width="80" height="80" alt="Velora app icon">

Velora is a Flutter and Rust reader for local books, Markdown, comics, and audio. It can also search and open online novels and comics through user-imported sources. The library stores imported titles, reading progress, and bookmarks.

## Screenshots

<table>
  <tr>
    <th>Bookshelf · First launch</th>
    <th>Sources · Import</th>
    <th>Settings · AMOLED</th>
  </tr>
  <tr>
    <td><img src="assets/image-1.png" width="240" alt="Velora's empty bookshelf with the book import action"></td>
    <td><img src="assets/image-2.png" width="240" alt="Velora's empty source list with the JSON import action"></td>
    <td><img src="assets/image-3.png" width="240" alt="Velora settings with the AMOLED dark theme"></td>
  </tr>
</table>

These repository screenshots show the main entry points and theme in an earlier version of the application.

<img src="assets/reader-markdown.png" width="380" alt="Fourier series in Velora’s Markdown reader, with inline math and display equations">

The current Markdown reading surface renders this example with inline and display TeX math.

## Reading and import

| Content | Format or source | Reader support |
| --- | --- | --- |
| Text and ebooks | TXT, EPUB, MOBI, AZW3 | Pagination, contents, bookmarks, and position restore. TXT supports common encodings. EPUB follows the spine. MOBI and AZW3 support decodable, unencrypted PalmDOC content. |
| Markdown | `.md`, `.markdown` | GFM tables, code blocks, document contents, relative and HTTP(S) images, and TeX math. |
| Local comics | CBZ, image ZIP | Naturally sorted JPG, PNG, WebP, and GIF pages, with on-demand extraction, zoom, and position restore. Each page has a 64 MiB extraction limit. |
| Audio | MP3, M4A, AAC, OGG, OPUS, WAV, FLAC | Playback, seeking, scrubbing, and speed controls. Codec availability depends on the media implementation for the target platform. |
| Online novels and comics | User-imported Legado/Yuedu source JSON | Discovery, search, details, contents, and chapters. Comic chapters can contain images and narration. |

Open **Bookshelf → Import book** and select a file. On Android, Velora also appears as an option in the system file manager. Files received as `content://` documents are streamed into private app storage. Content parsing takes place on the device.

Markdown supports `$…$` and `\(…\)` for inline math. Use `$$…$$` or `\[…\]` on their own line or with opening and closing delimiters on separate lines for display math. `flutter_math_fork` renders structures such as fractions, radicals, matrices, and alignment. Wide display equations scroll horizontally. An invalid expression falls back to its source text. Full LaTeX documents, external packages, DRM, and some Kindle compression formats are outside the current coverage.

The interface and default reader text use system fonts and glyph fallback. Open **Settings → Reader font** to search Google Fonts or import a local TTF or OTF file. Google Fonts are loaded and cached on selection. The local catalog accepts up to 24 fonts, with a 32 MiB limit per file. If a saved font is temporarily unavailable, the reader uses the system font for the session and retains the saved choice.

## Online sources

New installations start with an empty source list. Use **Sources → Import JSON** to add a source you are authorized to access. Paste a source object, an array, or an HTTP(S) address. For public-domain or openly licensed content, refer to the provider’s published license and terms of service.

- Search, discovery, details, contents, and chapter extraction support common static Legado rules, including CSS selectors, a subset of XPath, JSON paths, and regular expressions. Request descriptors can specify GET or POST, headers, and response character encodings.
- `bookSourceType` values `0`, `1`, and `2` correspond to text, audio, and images. Media rules must resolve directly accessible HTTP(S) resources. Arbitrary JavaScript, Java APIs, sign-in flows, and browser challenges are outside the compatibility scope.
- Source requests support timeouts, cancellation, bounded retries, per-source concurrency limits, and circuit breakers. Source imports and the Rust rule runtime cap individual responses at 8 MiB.

## Interface and rendering

- The visual system follows Material Design 3 Expressive guidance. It uses semantic `ColorScheme` roles, rounded shapes, pressed states, and bundled Material Symbols Rounded glyphs, with light, dark, system dynamic color, and AMOLED options. [Material 3 shape guidance](https://m3.material.io/styles/shape/overview-principles)
- Navigation, interface transitions, and page turns share motion settings and run through Flutter’s frame scheduler and compositor. Page turns continue from the drag position and release velocity using a spring, retain the current and destination page subtrees, and respect the system’s reduced-motion setting.
- The bookshelf builds its grid on demand. Flutter’s image cache is limited to 120 entries and 32 MiB. Comic decoding is constrained by the viewport, and CBZ import opens the ZIP directory directly from the file. TXT uses encoding detection, range reads, and an on-device pagination cache. Cache limits apply to cached objects. Process memory also depends on documents, decoders, and the operating system.

## Development and verification

Android CI uses Flutter `3.44.6`, Rust `1.97.0`, Java `17`, Android SDK `36`, and NDK `28.2.13676358`. The build uses locked dependency resolutions for Dart, Rust, and Cargokit. [Android CI workflow](.github/workflows/android-release.yml)

```sh
flutter pub get --enforce-lockfile
flutter analyze --fatal-infos lib test integration_test
flutter test test
cargo test --locked --manifest-path rust/Cargo.toml
```

The Cargokit build tool has its own dependencies and analyzer configuration. Run `dart pub get --enforce-lockfile` and `dart analyze --fatal-infos` from `rust_builder/cargokit/build_tool`.

```sh
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
flutter run
flutter build apk --release --split-per-abi
```

After changing the public Rust API, regenerate the bindings and commit the updates in `lib/src/rust/` and `rust/src/frb_generated.rs`.

```sh
cargo install cargo-expand --version 1.0.112 --locked
cargo install flutter_rust_bridge_codegen --version 2.12.0 --locked
flutter_rust_bridge_codegen generate --config-file flutter_rust_bridge.yaml
```

## Android releases

Push a `v`-prefixed tag that matches the version in `pubspec.yaml`. For example, `1.0.0+1` uses `v1.0.0`. A manual run can also publish by specifying an existing `release_tag` that points to the selected commit. Regular branch builds store APKs as Actions artifacts.

The release job signs the APKs built by the same run and verifies their certificate, APK signature, and ZIP alignment. It uploads the `armeabi-v7a`, `arm64-v8a`, and `x86_64` APKs and `SHA256SUMS.txt` before making the release public. Existing published assets are retained. [GitHub Releases](https://github.com/blueokanna/Velora/releases)

The APK filenames follow `velora-<tag>-android-<ABI>.apk`. To verify all three, download them alongside `SHA256SUMS.txt` and run `sha256sum --check SHA256SUMS.txt` in that directory. To verify an individual APK in PowerShell, run `Get-FileHash -Algorithm SHA256 <APK-file>` and compare the result with the matching entry.

In the repository’s **Settings → Secrets and variables → Actions**, configure `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD`. Use the Base64 encoding of the keystore file for `ANDROID_KEYSTORE_BASE64`. Android app updates require a consistent signing identity across releases. [Android app signing](https://developer.android.com/studio/publish/app-signing)

## License

Velora is distributed under the GNU Affero General Public License v3.0. Books, comics, audio, fonts, and third-party source configurations remain subject to their respective licenses. [Project license](LICENSE) · [Material Symbols license](assets/material-symbols-LICENSE.txt)
