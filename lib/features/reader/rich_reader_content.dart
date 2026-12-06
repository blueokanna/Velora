import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:just_audio/just_audio.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:url_launcher/url_launcher.dart';

import '../../theme/app_theme.dart';
import '../../theme/material_symbols.dart';

const mediaChapterPrefix = 'velora-media-v1:';

class MediaChapterContent {
  final List<String> images;
  final String? audioUrl;
  final String text;

  const MediaChapterContent({
    this.images = const [],
    this.audioUrl,
    this.text = '',
  });

  bool get hasImages => images.isNotEmpty;
  bool get hasAudio => audioUrl != null && audioUrl!.trim().isNotEmpty;

  static MediaChapterContent? decode(String value) {
    if (!value.startsWith(mediaChapterPrefix)) return null;
    try {
      final json = jsonDecode(value.substring(mediaChapterPrefix.length));
      if (json is! Map<String, dynamic>) return null;
      return MediaChapterContent(
        images: (json['images'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .where((url) => url.trim().isNotEmpty)
            .toList(growable: false),
        audioUrl: json['audio'] as String?,
        text: json['text'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}

class MarkdownReaderContent extends StatelessWidget {
  final String data;
  final TextStyle textStyle;
  final String documentPath;
  final EdgeInsets padding;

  const MarkdownReaderContent({
    super.key,
    required this.data,
    required this.textStyle,
    required this.documentPath,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final heading = textStyle.copyWith(
      height: 1.3,
      fontWeight: FontWeight.w700,
    );
    return SelectionArea(
      child: SingleChildScrollView(
        padding: padding,
        child: MarkdownBody(
          data: data,
          selectable: false,
          extensionSet: md.ExtensionSet.gitHubFlavored,
          blockSyntaxes: const [_LatexBlockSyntax()],
          inlineSyntaxes: [_LatexInlineSyntax()],
          builders: {
            'latex-inline': _LatexBuilder(textStyle, block: false),
            'latex-block': _LatexBuilder(textStyle, block: true),
          },
          styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
            p: textStyle,
            h1: heading.copyWith(fontSize: (textStyle.fontSize ?? 18) * 1.65),
            h2: heading.copyWith(fontSize: (textStyle.fontSize ?? 18) * 1.4),
            h3: heading.copyWith(fontSize: (textStyle.fontSize ?? 18) * 1.2),
            blockquote: textStyle.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            code: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
              color: theme.colorScheme.onSurfaceVariant,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
            codeblockDecoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer,
              borderRadius: M3Shape.small,
            ),
          ),
          imageBuilder: (uri, title, alt) => _MarkdownImage(
            source: _resolveMarkdownImage(uri, documentPath),
            semanticLabel: alt,
          ),
          onTapLink: (_, href, _) async {
            final uri = href == null ? null : Uri.tryParse(href);
            if (uri != null &&
                (uri.scheme == 'http' || uri.scheme == 'https')) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            }
          },
        ),
      ),
    );
  }
}

class ComicReaderContent extends StatelessWidget {
  final List<String> images;
  final String? audioUrl;
  final String? localAudioPath;
  final EdgeInsets padding;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final String? chapterLabel;

  const ComicReaderContent({
    super.key,
    required this.images,
    this.audioUrl,
    this.localAudioPath,
    required this.padding,
    this.onPrevious,
    this.onNext,
    this.chapterLabel,
  });

  @override
  Widget build(BuildContext context) {
    final hasAudio =
        (audioUrl?.isNotEmpty ?? false) ||
        (localAudioPath?.isNotEmpty ?? false);
    return Column(
      children: [
        if (images.isNotEmpty)
          Expanded(
            child: ListView.builder(
              padding: padding,
              scrollCacheExtent: const ScrollCacheExtent.viewport(0.5),
              itemCount: images.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: _ReaderImage(source: images[index]),
                ),
              ),
            ),
          )
        else
          const Spacer(),
        if (hasAudio)
          AudioReaderControls(
            key: ValueKey((audioUrl, localAudioPath)),
            url: audioUrl,
            localPath: localAudioPath,
          ),
        Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: SafeArea(
            top: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: '上一章 / Previous',
                  onPressed: onPrevious,
                  icon: const Icon(Symbols.arrow_back_rounded),
                ),
                SizedBox(
                  width: 104,
                  child: Text(
                    chapterLabel ?? '',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: '下一章 / Next',
                  onPressed: onNext,
                  icon: const Icon(Symbols.arrow_forward_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class AudioReaderControls extends StatefulWidget {
  final String? url;
  final String? localPath;

  const AudioReaderControls({super.key, this.url, this.localPath});

  @override
  State<AudioReaderControls> createState() => _AudioReaderControlsState();
}

class _AudioReaderControlsState extends State<AudioReaderControls> {
  late final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerException>? _errors;
  int _loadVersion = 0;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _errors = _player.errorStream.listen((error) {
      if (mounted) setState(() => _error = error);
    });
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant AudioReaderControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url ||
        oldWidget.localPath != widget.localPath) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final request = ++_loadVersion;
    final url = widget.url;
    final path = widget.localPath;
    try {
      setState(() => _error = null);
      await _player.stop();
      if (!mounted || request != _loadVersion) return;
      if (widget.localPath?.isNotEmpty ?? false) {
        await _player.setFilePath(path!);
      } else if (widget.url?.isNotEmpty ?? false) {
        final uri = Uri.tryParse(url!);
        if (uri == null ||
            uri.host.isEmpty ||
            (uri.scheme != 'http' && uri.scheme != 'https')) {
          throw const FormatException('无效的在线音频地址');
        }
        await _player.setUrl(uri.toString());
      }
    } catch (error) {
      if (mounted && request == _loadVersion) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    unawaited(_errors?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (_error != null) {
      return Material(
        color: colors.errorContainer,
        child: ListTile(
          leading: Icon(Symbols.error_rounded, color: colors.onErrorContainer),
          title: Text(
            '音频加载失败',
            style: TextStyle(color: colors.onErrorContainer),
          ),
          trailing: IconButton(
            tooltip: '重试',
            onPressed: _load,
            icon: const Icon(Symbols.refresh_rounded),
          ),
        ),
      );
    }
    return Material(
      color: colors.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StreamBuilder<Duration?>(
                stream: _player.durationStream,
                builder: (context, durationSnapshot) => StreamBuilder<Duration>(
                  stream: _player.positionStream,
                  builder: (context, positionSnapshot) {
                    final duration = durationSnapshot.data ?? Duration.zero;
                    final position = positionSnapshot.data ?? Duration.zero;
                    final maximum = duration.inMilliseconds
                        .toDouble()
                        .clamp(1, double.infinity)
                        .toDouble();
                    return Row(
                      children: [
                        Text(_durationLabel(position)),
                        Expanded(
                          child: Slider(
                            min: 0,
                            max: maximum,
                            value: position.inMilliseconds
                                .toDouble()
                                .clamp(0, maximum)
                                .toDouble(),
                            onChanged: duration == Duration.zero
                                ? null
                                : (value) => _player.seek(
                                    Duration(milliseconds: value.round()),
                                  ),
                          ),
                        ),
                        Text(_durationLabel(duration)),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: '后退 10 秒',
                    onPressed: () => _seekBy(const Duration(seconds: -10)),
                    icon: const Icon(Symbols.replay_10_rounded),
                  ),
                  StreamBuilder<PlayerState>(
                    stream: _player.playerStateStream,
                    builder: (context, snapshot) {
                      final state = snapshot.data;
                      final loading =
                          state?.processingState == ProcessingState.loading ||
                          state?.processingState == ProcessingState.buffering;
                      if (loading) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox.square(
                            dimension: 32,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          ),
                        );
                      }
                      final playing = state?.playing ?? false;
                      return IconButton.filled(
                        tooltip: playing ? '暂停' : '播放',
                        iconSize: 30,
                        onPressed: playing ? _player.pause : _player.play,
                        icon: Icon(
                          playing
                              ? Symbols.pause_rounded
                              : Symbols.play_arrow_rounded,
                          fill: 1,
                        ),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: '前进 10 秒',
                    onPressed: () => _seekBy(const Duration(seconds: 10)),
                    icon: const Icon(Symbols.forward_10_rounded),
                  ),
                  PopupMenuButton<double>(
                    tooltip: '播放速度',
                    initialValue: _player.speed,
                    onSelected: _player.setSpeed,
                    itemBuilder: (context) => [
                      for (final speed in const [0.75, 1.0, 1.25, 1.5, 2.0])
                        PopupMenuItem(value: speed, child: Text('${speed}x')),
                    ],
                    icon: const Icon(Symbols.speed_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _seekBy(Duration delta) async {
    final duration = _player.duration ?? Duration.zero;
    final target = _player.position + delta;
    await _player.seek(
      Duration(
        milliseconds: target.inMilliseconds.clamp(0, duration.inMilliseconds),
      ),
    );
  }

  String _durationLabel(Duration value) {
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (value.inHours > 0) return '${value.inHours}:$minutes:$seconds';
    return '$minutes:$seconds';
  }
}

class _LatexInlineSyntax extends md.InlineSyntax {
  _LatexInlineSyntax()
    : super(
        r'(?<!\$)\$(?![\s$])((?:\\[^\r\n]|[^\\$\r\n])+?)(?<!\s)\$(?![\d$])'
        r'|\\\(((?:\\[^\r\n]|[^\\\r\n])*?)\\\)',
      );

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(
      md.Element.text('latex-inline', (match[1] ?? match[2]!).trim()),
    );
    return true;
  }
}

class _LatexBlockSyntax extends md.BlockSyntax {
  const _LatexBlockSyntax();

  static final _opening = RegExp(r'^ {0,3}(\$\$|\\\[)(.*)$');
  static final _blockBoundary = RegExp(
    r'^ {0,3}(?:`{3,}|~{3,}|#{1,6}(?:\s|$))',
  );

  @override
  RegExp get pattern => _opening;

  @override
  bool canParse(md.BlockParser parser) => _closingLine(parser) != null;

  int? _closingLine(md.BlockParser parser) {
    final opening = pattern.firstMatch(parser.current.content);
    if (opening == null) return null;
    final close = opening[1] == r'$$' ? r'$$' : r'\]';
    final firstLine = opening[2]!.trimRight();
    if (firstLine.endsWith(close) && firstLine.length > close.length) return 0;
    if (firstLine.isNotEmpty) return null;
    var length = 0;
    for (var index = 1; index <= 256; index++) {
      final line = parser.peek(index)?.content;
      if (line == null || _blockBoundary.hasMatch(line)) return null;
      if (line.trim() == close) return index;
      length += line.length;
      if (length > 16384) return null;
    }
    return null;
  }

  @override
  md.Node parse(md.BlockParser parser) {
    final closingLine = _closingLine(parser)!;
    final body = pattern.firstMatch(parser.current.content)![2]!.trimRight();
    parser.advance();
    if (closingLine == 0) {
      return md.Element.text(
        'latex-block',
        body.substring(0, body.length - 2).trim(),
      );
    }
    final lines = <String>[];
    for (var index = 1; index < closingLine; index++) {
      lines.add(parser.current.content);
      parser.advance();
    }
    parser.advance();
    return md.Element.text('latex-block', lines.join('\n').trim());
  }
}

class _LatexBuilder extends MarkdownElementBuilder {
  final TextStyle textStyle;
  final bool block;

  _LatexBuilder(this.textStyle, {required this.block});

  @override
  bool isBlockElement() => block;

  @override
  Widget visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    if (element.textContent.length > 16384) {
      return Text(element.textContent, style: textStyle);
    }
    final math = Math.tex(
      element.textContent,
      mathStyle: block ? MathStyle.display : MathStyle.text,
      textStyle: textStyle,
      onErrorFallback: (error) => SelectableText(
        element.textContent,
        style: textStyle.copyWith(color: Theme.of(context).colorScheme.error),
      ),
    );
    if (!block) return math;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: math,
    );
  }
}

class _MarkdownImage extends StatelessWidget {
  final String? source;
  final String? semanticLabel;

  const _MarkdownImage({required this.source, this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: ClipRRect(
        borderRadius: M3Shape.small,
        child: _ReaderImage(source: source, allowLocalFile: true),
      ),
    );
  }
}

class _ReaderImage extends StatefulWidget {
  final String? source;
  final bool allowLocalFile;

  const _ReaderImage({required this.source, this.allowLocalFile = false});

  @override
  State<_ReaderImage> createState() => _ReaderImageState();
}

class _ReaderImageState extends State<_ReaderImage> {
  ImageProvider? _image;
  ResizeImage? _resized;

  @override
  void initState() {
    super.initState();
    _image = _provider();
  }

  @override
  void didUpdateWidget(covariant _ReaderImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source ||
        oldWidget.allowLocalFile != widget.allowLocalFile) {
      _releaseImage();
      _image = _provider();
    }
  }

  @override
  void dispose() {
    _releaseImage();
    super.dispose();
  }

  void _releaseImage() {
    if (_image is MemoryImage) unawaited(_resized?.evict());
    _resized = null;
  }

  ImageProvider? _provider() {
    final source = widget.source;
    if (source == null || source.isEmpty) return null;
    if (source.startsWith('data:image/')) {
      final comma = source.indexOf(',');
      const maxBase64Chars = ((64 * 1024 * 1024 + 2) ~/ 3) * 4;
      if (comma < 0 ||
          comma > 100 ||
          source.length - comma - 1 > maxBase64Chars ||
          !source.substring(0, comma).endsWith(';base64')) {
        return null;
      }
      try {
        return MemoryImage(base64.decoder.convert(source, comma + 1));
      } on FormatException {
        return null;
      }
    }
    final uri = Uri.tryParse(source);
    if (uri == null) return null;
    if ((uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty) {
      return NetworkImage(uri.toString());
    }
    if (widget.allowLocalFile && uri.scheme == 'file') {
      return FileImage(File.fromUri(uri));
    }
    return null;
  }

  static const _error = AspectRatio(
    aspectRatio: 0.72,
    child: Center(child: Icon(Symbols.broken_image_rounded, size: 44)),
  );

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return _error;
    final density = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final logicalWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final pixelWidth = (logicalWidth * density).ceil().clamp(1, 1536);
        if (_resized?.width != pixelWidth) {
          _releaseImage();
          _resized = ResizeImage(
            image,
            width: pixelWidth,
            height: 4096,
            policy: ResizeImagePolicy.fit,
          );
        }
        return Image(
          image: _resized!,
          width: logicalWidth,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          frameBuilder: (context, child, frame, synchronous) =>
              frame != null || synchronous
              ? child
              : AspectRatio(
                  aspectRatio: 0.72,
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                  ),
                ),
          errorBuilder: (context, error, stackTrace) => _error,
        );
      },
    );
  }
}

String? _resolveMarkdownImage(Uri uri, String documentPath) {
  if (uri.scheme == 'http' || uri.scheme == 'https' || uri.scheme == 'data') {
    return uri.toString();
  }
  if (documentPath.isEmpty ||
      uri.hasScheme ||
      uri.hasAuthority ||
      uri.path.startsWith('/') ||
      uri.pathSegments.any(
        (segment) =>
            segment == '..' || segment.contains('/') || segment.contains('\\'),
      )) {
    return null;
  }
  return File(
    documentPath,
  ).absolute.uri.resolveUri(Uri(pathSegments: uri.pathSegments)).toString();
}
