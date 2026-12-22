import 'dart:async';
import 'dart:collection';
import 'dart:io' show Platform, Directory;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:movie_explorer/theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:window_manager/window_manager.dart';
import 'package:movie_explorer/main.dart';
import 'package:movie_explorer/appUI/services/watch_history_service.dart';
import 'package:movie_explorer/appUI/services/tmdb_service.dart';
import 'package:movie_explorer/appUI/home/movie_details.dart';
import 'package:movie_explorer/reusable/responsive.dart';

const bool kEnableCleanupScript = true;

class ServerOption {
  final String name;
  final String movieUrl;
  final String tvUrl;
  final String style;

  const ServerOption({
    required this.name,
    required this.movieUrl,
    required this.tvUrl,
    this.style = 'path',
  });
}

final List<ServerOption> kServerOptions = [
  const ServerOption(
    name: 'Server 1 (VidSrc Fast)',
    movieUrl: 'https://vidsrc.to/embed/movie',
    tvUrl: 'https://vidsrc.to/embed/tv',
    style: 'path',
  ),
  const ServerOption(
    name: 'Server 2 (VidLink HD - Ad Free)',
    movieUrl: 'https://vidlink.pro/movie',
    tvUrl: 'https://vidlink.pro/tv',
    style: 'vidlink',
  ),
  const ServerOption(
    name: 'Server 3 (VidSrc.me)',
    movieUrl: 'https://vidsrc.me/embed/movie',
    tvUrl: 'https://vidsrc.me/embed/tv',
    style: 'path',
  ),
  const ServerOption(
    name: 'Server 4 (AutoEmbed CC)',
    movieUrl: 'https://player.autoembed.cc/embed/movie',
    tvUrl: 'https://player.autoembed.cc/embed/tv',
    style: 'path',
  ),
  const ServerOption(
    name: 'Server 5 (Embed.su)',
    movieUrl: 'https://embed.su/embed/movie',
    tvUrl: 'https://embed.su/embed/tv',
    style: 'path',
  ),
  const ServerOption(
    name: 'Server 6 (VidSrc VIP)',
    movieUrl: 'https://vidsrc.vip/embed/movie',
    tvUrl: 'https://vidsrc.vip/embed/tv',
    style: 'path',
  ),
];

const List<String> kAdNetworkKeywords = [
  "adsterra", "monetag", "alwingulla", "propeller", "exoclick",
  "juicyads", "hilltopads", "syndication", "doubleclick", "popunder",
  "popads", "popcash", "highrevenuegate", "profitcpm", "onclickads",
  "clickadilla", "trafficjunky", "zedo", "outbrain", "taboola",
  "bet365", "1xbet", "casino", "adcash", "browserpro", "opera",
  "adservice", "adsystem", "leadback", "clicktrack", "pop-up",
  "redirect", "promo-", "track-", "geo.opera", "whos.amung.us",
  "addthis", "histats", "statcounter", "adnium", "adbuffs",
  "admafia", "adversal", "bidvertiser", "infolinks", "popmyads",
  "revenuehits", "shorte.st", "skimlinks", "sovrn", "yllix",
  "chitika", "cpmstar", "flyout", "vnative", "adity", "m25.5",
  "adform", "adroll", "smartadserver", "yieldmo", "rubiconproject",
  "pubmatic", "openx", "indexexchange", "criteo", "amazon-adsystem",
  "betting", "gambling", "poker", "slots", "dating", "adult",
  "disruptive", "fizzymedia", "creativeminds", "desu.sh", "asg.vidsrc",
  "clickaround", "directrev", "ad-delivery", "fastclick", "gamez",
  "betway", "1win", "melbet", "mostbet", "pin-up", "parimatch", "stake",
  "bc.game", "interlinecustomroofingllc", "roofingllc", "roofing", "interline",
  "adtraffic", "adhouse", "adtrue", "revenue", "onclick", "pushnotif",
  "smartpush", "adsco", "adstarget", "freebet", "jackpot",
];

const List<String> kAdUrlPaths = [
  "/popup", "/popunder", "/ads/", "/ad/", "/clk", "/out/",
  "/promo", "/click", "/redirect", "/direct/", "/link/", "/pop/",
];

const List<String> kAllowedDomains = [
  "vidsrc", "vsembed", "2embed", "autoembed", "vidplay",
  "megacloud", "vizcloud", "rabbitstream", "cloudnest",
  "cloudorchestranova", "orchestranova", "shadowland",
  "movie-api", "mcloud", "filemoon", "streamtape", "embed.su", "embedsu",
  "vidlink", "superstream", "google.com", "gstatic.com", "cloudflare",
  "hcaptcha", "recaptcha", "smashystream", "vidsrc.cc", "vidsrc.icu",
  "vidsrc.me", "vidsrc.net", "vidsrc.xyz", "vidsrcme", "vidsrc-embed",
  "cloudnestra", "vidsrc.to", "vidsrc.pm", "vidsrc.in", "vidsrc.stream",
  "rcstream", "vid2src", "vidsrc.pro", "vidbinge", "vidsrc2.to", "vidsrc.vip",
  "vid2v1", "vidsrc.io", "vidsrc.dev", "autoembed.cc", "autoembed.co",
  "multiembed.mov", "2embed.cc", "2embed.skin", "napi.vidsrc.stream",
  "10015.io", "jsdelivr.net", "cdnjs.cloudflare.com", "unpkg.com",
];

class MoviePlayerScreen extends StatefulWidget {
  final int tmdbId;
  final String title;
  final String? seriesName;
  final bool isTv;
  final int season;
  final int episode;
  final String? posterPath;
  final String? backdropPath;
  final num? voteAverage;

  const MoviePlayerScreen({
    required this.tmdbId,
    required this.title,
    this.seriesName,
    this.isTv = false,
    this.season = 1,
    this.episode = 1,
    this.posterPath,
    this.backdropPath,
    this.voteAverage,
    super.key,
  });

  @override
  State<MoviePlayerScreen> createState() => _MoviePlayerScreenState();
}

class _MoviePlayerScreenState extends State<MoviePlayerScreen> with WindowListener {
  InAppWebViewController? _winController;
  WebViewEnvironment? _webViewEnvironment;

  final FocusNode _playerFocusNode = FocusNode(debugLabel: 'PlayerFocus');
  final FocusNode _playButtonFocusNode = FocusNode(debugLabel: 'PlayButtonFocus');
  final FocusNode _backFocusNode = FocusNode(debugLabel: 'BackFocus');
  final FocusNode _seasonFocusNode = FocusNode(debugLabel: 'SeasonFocus');
  final FocusNode _episodeFocusNode = FocusNode(debugLabel: 'EpisodeFocus');
  final FocusNode _serverFocusNode = FocusNode(debugLabel: 'ServerFocus');
  final FocusNode _infoFocusNode = FocusNode(debugLabel: 'InfoFocus');

  bool _hasLoadedOnce = false;
  bool _showControls = true;
  Timer? _hideTimer;
  Timer? _mobileSafetyTimer;

  int _selectedServerIndex = 0;
  bool isLoading = true;
  double loadingProgress = 0;
  late String _playerUrl;

  List _seasons = [];
  List _episodes = [];
  late int _currentSeason;
  late int _currentEpisode;
  bool _isLoadingTVData = false;
  String? _tvName;

  bool get _isWindows => !kIsWeb && Platform.isWindows;
  bool get _isLinux => !kIsWeb && Platform.isLinux;

  String get _userAgent {
    if (!kIsWeb && Platform.isIOS) {
      return "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1";
    }
    return "Mozilla/5.0 (Linux; Android 13; SM-S901B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Mobile Safari/537.36";
  }

  static const String _cleanupScript = r"""
    (function() {
      if (window.__cleanupInstalled) return;
      window.__cleanupInstalled = true;

      // Listen for app play/pause & seek commands in ALL frames (including cross-origin embed iframes)!
      window.addEventListener('message', function(event) {
        if (!event.data) return;
        var data = event.data;
        if (data.type === 'APP_TOGGLE_PLAY' || data === 'APP_TOGGLE_PLAY') {
          var handled = false;
          try {
            var vids = document.querySelectorAll('video');
            if (vids && vids.length > 0) {
              for (var i = 0; i < vids.length; i++) {
                if (vids[i].paused) {
                  vids[i].play().catch(function(){});
                } else {
                  vids[i].pause();
                }
              }
              handled = true;
            }
          } catch(e) {}

          if (!handled) {
            try {
              var selectors = [
                '.jw-display-icon', '.vjs-big-play-button', '.plyr__control--overlaid',
                '#player', '.player', '#vidsrc-player', '.vidsrc-player', 'button.play',
                '.play-btn', 'div[class*="play"]', 'div[id*="play"]', 'a[class*="play"]',
                '.play_button', '.play-icon', 'video', 'canvas', 'svg'
              ];
              for (var s = 0; s < selectors.length; s++) {
                var el = document.querySelector(selectors[s]);
                if (el && (el.offsetWidth > 0 || el.offsetHeight > 0)) {
                  el.click();
                  try {
                    var evt = new MouseEvent('click', { bubbles: true, cancelable: true, view: window });
                    el.dispatchEvent(evt);
                  } catch(ex) {}
                  handled = true;
                  break;
                }
              }
            } catch(e) {}
          }

          if (!handled) {
            try {
              var cx = window.innerWidth / 2;
              var cy = window.innerHeight / 2;
              var centerEl = document.elementFromPoint(cx, cy);
              if (centerEl) {
                centerEl.click();
                try {
                  var evt2 = new MouseEvent('click', { bubbles: true, cancelable: true, view: window });
                  centerEl.dispatchEvent(evt2);
                } catch(ex) {}
              }
            } catch(e) {}
          }
        } else if (data.type === 'APP_SEEK') {
          var delta = data.delta || 0;
          try {
            var vids = document.querySelectorAll('video');
            for (var i = 0; i < vids.length; i++) {
              vids[i].currentTime = Math.max(0, vids[i].currentTime + delta);
            }
          } catch(e) {}
        }
      });

      // 0. Fake window object for popups
      function createDummyWindow() {
        return {
          closed: false,
          focus: function() {},
          blur: function() {},
          close: function() { this.closed = true; },
          postMessage: function() {},
          location: {
            href: 'about:blank',
            replace: function() {},
            assign: function() {},
            reload: function() {}
          },
          document: {
            write: function() {},
            writeln: function() {},
            open: function() {},
            close: function() {}
          }
        };
      }

      function lockWindowOpen(targetObj) {
        if (!targetObj) return;
        try {
          var dummyFn = function() { return createDummyWindow(); };
          Object.defineProperty(targetObj, 'open', {
            get: function() { return dummyFn; },
            set: function() {},
            configurable: true
          });
        } catch(e) {
          try { targetObj.open = function() { return createDummyWindow(); }; } catch(ex) {}
        }
      }

      function disablePopups() {
        try {
          lockWindowOpen(window);
          if (window.self !== window.top) {
            try { lockWindowOpen(window.top); } catch(e) {}
          }
          if (window.parent) {
            try { lockWindowOpen(window.parent); } catch(e) {}
          }
          window.alert = function() {};
          window.confirm = function() { return true; };
          window.prompt = function() { return null; };
        } catch(e) {}
      }

      disablePopups();

      // Override setAttribute to strip target="_blank"
      try {
        var origSetAttr = HTMLAnchorElement.prototype.setAttribute;
        HTMLAnchorElement.prototype.setAttribute = function(name, val) {
          if (name && typeof name === 'string' && name.toLowerCase() === 'target' && val === '_blank') {
            return origSetAttr.call(this, name, '_self');
          }
          return origSetAttr.apply(this, arguments);
        };
      } catch(e) {}

      // Hide common ad containers & popups with CSS safely
      function injectAdBlockStyles() {
        try {
          if (document.getElementById('app-loader-override-style')) return;
          var style = document.createElement('style');
          style.id = 'app-loader-override-style';
          style.innerHTML = `
            html, body, #app, #root, #player, .player, #jwplayer, .jwplayer, .video-js, #vidsrc-player, .vidsrc-player, #embed-player, .plyr {
              width: 100% !important;
              height: 100% !important;
              margin: 0 !important;
              padding: 0 !important;
              overflow: hidden !important;
              background-color: #000 !important;
              box-sizing: border-box !important;
            }

            video, .vjs-tech, .jw-video, .plyr__video-wrapper {
              width: 100% !important;
              height: 100% !important;
              max-width: 100% !important;
              max-height: 100% !important;
              object-fit: contain !important;
            }

            .adsbygoogle,
            iframe[src*="doubleclick"], iframe[src*="adsterra"], iframe[src*="monetag"],
            #pop, .popunder, .popup, #popup, div[class*="popunder"], div[class*="popup"],
            div[class*="fake-call"], div[class*="pop-call"], div[class*="elina"],
            div[class*="missed-call"], div[class*="avatar-popup"], div[class*="toast-call"],
            [id*="fake-call"], [id*="pop-call"], [id*="elina"],
            a[target="_blank"] {
              display: none !important;
              visibility: hidden !important;
              opacity: 0 !important;
              pointer-events: none !important;
            }
          `;
          (document.head || document.documentElement).appendChild(style);
        } catch(e) {}
      }

      injectAdBlockStyles();
      setInterval(disablePopups, 2000);
    })();
  """;

  @override
  void initState() {
    super.initState();
    _currentSeason = widget.season;
    _currentEpisode = widget.episode;
    _tvName = widget.seriesName;

    if (!_isLinux) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }

    _updatePlayerUrl();
    _recordWatch();

    if (widget.isTv) {
      _fetchTVData();
    }

    if (_isWindows) {
      _initWindowsWebview();
    } else if (_isLinux) {
      isLoading = false;
    }

    _startHideTimer();
  }

  @override
  void dispose() {
    _playerFocusNode.dispose();
    _playButtonFocusNode.dispose();
    _backFocusNode.dispose();
    _seasonFocusNode.dispose();
    _episodeFocusNode.dispose();
    _serverFocusNode.dispose();
    _infoFocusNode.dispose();
    _hideTimer?.cancel();
    _mobileSafetyTimer?.cancel();
    resetPreferredOrientations();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  bool _isSelectKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.gameButtonA ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.mediaPlay ||
        key.keyId == 0x00200000017 ||
        key.keyId == 0x001000000a1;
  }

  bool _isUpKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.arrowUp || key.keyId == 0x00200000013;
  }

  bool _isDownKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.arrowDown || key.keyId == 0x00200000014;
  }

  bool _isLeftKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.mediaRewind ||
        key.keyId == 0x00200000015;
  }

  bool _isRightKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.mediaFastForward ||
        key.keyId == 0x00200000016;
  }

  bool _isBackKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.backspace ||
        key.keyId == 0x00200000004;
  }

  void _updatePlayerUrl() {
    final server = kServerOptions[_selectedServerIndex];
    String url;

    if (server.style == 'query') {
      url = widget.isTv
          ? "${server.tvUrl}?tmdb=${widget.tmdbId}&season=$_currentSeason&episode=$_currentEpisode"
          : "${server.movieUrl}?tmdb=${widget.tmdbId}";
    } else if (server.style == 'vidlink') {
      url = widget.isTv
          ? "${server.tvUrl}/${widget.tmdbId}/$_currentSeason/$_currentEpisode?primaryColor=E8894D"
          : "${server.movieUrl}/${widget.tmdbId}?primaryColor=E8894D";
    } else {
      url = widget.isTv
          ? "${server.tvUrl}/${widget.tmdbId}/$_currentSeason/$_currentEpisode"
          : "${server.movieUrl}/${widget.tmdbId}";
    }

    setState(() {
      _playerUrl = url;
    });
  }

  void _loadPlayerUrl() {
    _winController?.loadUrl(urlRequest: URLRequest(url: WebUri(_playerUrl)));
  }

  void _changeServer(int index) {
    if (index == _selectedServerIndex) return;
    setState(() {
      _selectedServerIndex = index;
      isLoading = true;
      _hasLoadedOnce = false;
    });
    _updatePlayerUrl();
    _loadPlayerUrl();
  }

  void _recordWatch() {
    String displayTitle = widget.isTv ? (_tvName ?? widget.title.split(' - ')[0]) : widget.title;
    WatchHistoryService.recordWatch(
      {
        'id': widget.tmdbId,
        'title': displayTitle,
        'name': displayTitle,
        'poster_path': widget.posterPath,
        'backdrop_path': widget.backdropPath,
        'vote_average': widget.voteAverage,
      },
      isTv: widget.isTv,
      season: widget.isTv ? _currentSeason : null,
      episode: widget.isTv ? _currentEpisode : null,
    );
  }

  Future<void> _fetchTVData() async {
    setState(() => _isLoadingTVData = true);
    try {
      final details = await TMDBService.getTVDetails(widget.tmdbId);
      if (mounted) {
        setState(() {
          _tvName = details['name'];
          _seasons = details['seasons'] as List? ?? [];
        });
        await _fetchEpisodesForSeason(_currentSeason);
      }
    } catch (e) {
      debugPrint("Error fetching TV details: $e");
    } finally {
      if (mounted) setState(() => _isLoadingTVData = false);
    }
  }

  Future<void> _fetchEpisodesForSeason(int seasonNumber) async {
    try {
      final episodes = await TMDBService.getTVSeasonEpisodes(widget.tmdbId, seasonNumber);
      if (mounted) {
        setState(() {
          _episodes = episodes;
        });
      }
    } catch (e) {
      debugPrint("Error fetching episodes: $e");
    }
  }

  void _changeEpisode(int? newEpisode) {
    if (newEpisode == null || newEpisode == _currentEpisode) return;
    setState(() {
      _currentEpisode = newEpisode;
      isLoading = true;
      _hasLoadedOnce = false;
    });
    _updatePlayerUrl();
    _recordWatch();
    _loadPlayerUrl();
  }

  void _changeSeason(int? newSeason) async {
    if (newSeason == null || newSeason == _currentSeason) return;
    setState(() {
      _currentSeason = newSeason;
      _currentEpisode = 1;
      isLoading = true;
      _hasLoadedOnce = false;
      _episodes = [];
      _isLoadingTVData = true;
    });
    await _fetchEpisodesForSeason(newSeason);
    if (mounted) setState(() => _isLoadingTVData = false);
    _updatePlayerUrl();
    _recordWatch();
    _loadPlayerUrl();
  }

  Future<void> _initWindowsWebview() async {
    if (!Platform.isWindows) return;

    if (globalWebViewEnvironment != null) {
      _webViewEnvironment = globalWebViewEnvironment;
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    } else {
      try {
        final String? localAppData = Platform.environment['LOCALAPPDATA'];
        final String userDataFolder = localAppData != null
            ? "$localAppData\\MovieExplorer\\webview_data"
            : "${Directory.systemTemp.path}\\MovieExplorer\\webview_data";

        await Directory(userDataFolder).create(recursive: true);

        _webViewEnvironment = await WebViewEnvironment.create(
          settings: WebViewEnvironmentSettings(
            userDataFolder: userDataFolder,
            additionalBrowserArguments: kWebViewBrowserArgs,
          ),
        );

        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      } catch (e) {
        debugPrint("Error initializing WebView2 environment: $e");
        if (mounted) {
          setState(() {
            isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _openInBrowser() async {
    final uri = Uri.parse(_playerUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _togglePlayPause() {
    const js = """
      (function() {
        function broadcast(w) {
          try {
            w.postMessage({type: 'APP_TOGGLE_PLAY'}, '*');
          } catch(e) {}
          try {
            if (w.frames) {
              for (var i = 0; i < w.frames.length; i++) {
                broadcast(w.frames[i]);
              }
            }
          } catch(e) {}
        }
        broadcast(window);
      })();
    """;
    _winController?.evaluateJavascript(source: js);
    _startHideTimer();
  }

  void _seek(int seconds) {
    final js = """
      (function(delta) {
        function broadcast(w) {
          try {
            w.postMessage({type: 'APP_SEEK', delta: delta}, '*');
          } catch(e) {}
          try {
            if (w.frames) {
              for (var i = 0; i < w.frames.length; i++) {
                broadcast(w.frames[i]);
              }
            }
          } catch(e) {}
        }
        broadcast(window);
      })($seconds);
    """;
    _winController?.evaluateJavascript(source: js);
    _startHideTimer();
  }

  bool _looksLikeAd(String url) {
    final lower = url.toLowerCase();
    if (kAdNetworkKeywords.any((word) => lower.contains(word))) return true;
    if (kAdUrlPaths.any((path) => lower.contains(path))) return true;
    return false;
  }

  bool _shouldAllowUrl(String url, {required bool isMainFrame}) {
    final lower = url.toLowerCase();
    if (_looksLikeAd(lower)) return false;

    if (lower.startsWith("about:blank") ||
        lower.startsWith("data:") ||
        lower.startsWith("blob:") ||
        lower.startsWith("javascript:")) {
      return true;
    }

    final uri = Uri.tryParse(lower);
    if (uri != null && uri.hasScheme && uri.scheme != 'http' && uri.scheme != 'https') {
      return false;
    }

    if (!isMainFrame) {
      return true;
    }

    final playerHost = Uri.tryParse(_playerUrl)?.host.toLowerCase();
    final requestUri = Uri.tryParse(lower);
    final requestHost = requestUri?.host.toLowerCase() ?? "";

    final isAllowedDomain = kAllowedDomains.any((domain) => requestHost.contains(domain)) ||
        (playerHost != null && playerHost.isNotEmpty && requestHost.contains(playerHost));

    if (isAllowedDomain || lower == _playerUrl.toLowerCase()) {
      return true;
    }

    return false;
  }

  Future<WebResourceResponse?> _interceptRequest(
      InAppWebViewController controller,
      WebResourceRequest request,
      ) async {
    final url = request.url.toString().toLowerCase();

    // Block ad requests FIRST
    if (_looksLikeAd(url)) {
      return WebResourceResponse(
        contentType: 'text/javascript',
        data: Uint8List(0),
      );
    }

    return null;
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showControls = false);
    });
  }

  void _showInfo() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MovieDetailsScreen(
          movie: {
            'id': widget.tmdbId,
            'name': _tvName ?? widget.title.split(' - ')[0],
            'poster_path': widget.posterPath,
            'backdrop_path': widget.backdropPath,
            'vote_average': widget.voteAverage,
          },
        ),
      ),
    );
  }

  void _showSeasonPicker() {
    if (_seasons.isEmpty) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Select Season",
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _seasons.length,
                  itemBuilder: (context, index) {
                    final season = _seasons[index];
                    final seasonNum = season['season_number'] as int? ?? (index + 1);
                    final isSelected = seasonNum == _currentSeason;
                    final seasonName = season['name'] as String? ?? "Season $seasonNum";
                    return _FocusableListTile(
                      autofocus: isSelected || index == 0,
                      isSelected: isSelected,
                      title: seasonName,
                      onTap: () {
                        Navigator.pop(context);
                        _changeSeason(seasonNum);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEpisodePicker() {
    if (_episodes.isEmpty) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Season $_currentSeason - Select Episode",
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _episodes.length,
                  itemBuilder: (context, index) {
                    final ep = _episodes[index];
                    final epNum = ep['episode_number'] as int? ?? (index + 1);
                    final isSelected = epNum == _currentEpisode;
                    final epName = ep['name'] as String? ?? "Episode $epNum";
                    return _FocusableListTile(
                      autofocus: isSelected || index == 0,
                      isSelected: isSelected,
                      title: "E$epNum: $epName",
                      onTap: () {
                        Navigator.pop(context);
                        _changeEpisode(epNum);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showServerPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(kServerOptions.length, (index) {
              final server = kServerOptions[index];
              final isSelected = _selectedServerIndex == index;
              return _FocusableListTile(
                autofocus: isSelected || index == 0,
                isSelected: isSelected,
                title: server.name,
                onTap: () {
                  Navigator.pop(context);
                  _changeServer(index);
                },
              );
            }),
          ),
        );
      },
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(strokeWidth: 3, color: AppColors.accent),
            SizedBox(height: 16),
            Text("Loading stream...", style: TextStyle(color: Colors.white54, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildInAppWebView() {
    return InAppWebView(
      key: ValueKey(_playerUrl),
      webViewEnvironment: _webViewEnvironment,
      initialUrlRequest: URLRequest(url: WebUri(_playerUrl)),
      initialUserScripts: UnmodifiableListView(
        kEnableCleanupScript
            ? [
                UserScript(
                  source: _cleanupScript,
                  injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                  forMainFrameOnly: false,
                ),
                UserScript(
                  source: _cleanupScript,
                  injectionTime: UserScriptInjectionTime.AT_DOCUMENT_END,
                  forMainFrameOnly: false,
                ),
              ]
            : <UserScript>[],
      ),
      initialSettings: InAppWebViewSettings(
        userAgent: _userAgent,
        preferredContentMode: UserPreferredContentMode.MOBILE,
        useShouldOverrideUrlLoading: true,
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        javaScriptEnabled: true,
        javaScriptCanOpenWindowsAutomatically: false,
        supportMultipleWindows: false,
        domStorageEnabled: true,
        databaseEnabled: true,
        thirdPartyCookiesEnabled: true,
        mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
        useWideViewPort: true,
        loadWithOverviewMode: true,
        verticalScrollBarEnabled: false,
        horizontalScrollBarEnabled: false,
        transparentBackground: true,
      ),
      onWebViewCreated: (controller) => _winController = controller,
      onProgressChanged: (controller, progress) {
        if (!mounted) return;
        setState(() {
          loadingProgress = progress / 100;
          if (progress > 35) {
            isLoading = false;
            _hasLoadedOnce = true;
          }
        });
      },
      onLoadStop: (controller, url) {
        if (!mounted) return;
        setState(() {
          isLoading = false;
          _hasLoadedOnce = true;
        });
      },
      shouldInterceptRequest: _isWindows ? null : _interceptRequest,
      onCreateWindow: (controller, createWindowAction) async {
        return false;
      },
      onJsAlert: (controller, jsAlertRequest) async {
        return JsAlertResponse(handledByClient: true);
      },
      onJsConfirm: (controller, jsConfirmRequest) async {
        return JsConfirmResponse(handledByClient: true);
      },
      onJsPrompt: (controller, jsPromptRequest) async {
        return JsPromptResponse(handledByClient: true);
      },
      shouldOverrideUrlLoading: (controller, navigationAction) async {
        final uri = navigationAction.request.url;
        if (uri == null) return NavigationActionPolicy.CANCEL;
        return _shouldAllowUrl(uri.toString(), isMainFrame: navigationAction.isForMainFrame)
            ? NavigationActionPolicy.ALLOW
            : NavigationActionPolicy.CANCEL;
      },
    );
  }

  Widget _buildCenterPlayButton() {
    return Focus(
      focusNode: _playButtonFocusNode,
      autofocus: true,
      onFocusChange: (_) => setState(() {}),
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          final key = event.logicalKey;
          if (!_showControls) {
            setState(() => _showControls = true);
            _startHideTimer();
            return KeyEventResult.handled;
          }
          _startHideTimer();

          if (_isSelectKey(key)) {
            _togglePlayPause();
            return KeyEventResult.handled;
          } else if (_isUpKey(key)) {
            _backFocusNode.requestFocus();
            return KeyEventResult.handled;
          } else if (_isDownKey(key)) {
            _playerFocusNode.requestFocus();
            return KeyEventResult.handled;
          } else if (_isLeftKey(key)) {
            _seek(-10);
            return KeyEventResult.handled;
          } else if (_isRightKey(key)) {
            _seek(10);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: _togglePlayPause,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _playButtonFocusNode.hasFocus
                ? AppColors.accent
                : Colors.black.withValues(alpha: 0.6),
            shape: BoxShape.circle,
            border: Border.all(
              color: _playButtonFocusNode.hasFocus ? Colors.white : Colors.white70,
              width: _playButtonFocusNode.hasFocus ? 3 : 2,
            ),
            boxShadow: _playButtonFocusNode.hasFocus
                ? [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.8),
                      blurRadius: 15,
                      spreadRadius: 3,
                    )
                  ]
                : [],
          ),
          child: const Icon(
            Icons.play_arrow_rounded,
            color: Colors.white,
            size: 48,
          ),
        ),
      ),
    );
  }

  Widget _buildOverlayControls() {
    final bool hasSeasons = widget.isTv && _seasons.isNotEmpty;
    final bool hasEpisodes = widget.isTv && _episodes.isNotEmpty;

    final FocusNode firstAfterBack = hasSeasons
        ? _seasonFocusNode
        : (hasEpisodes ? _episodeFocusNode : _serverFocusNode);

    final FocusNode prevBeforeServer = hasEpisodes
        ? _episodeFocusNode
        : (hasSeasons ? _seasonFocusNode : _backFocusNode);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 300),
      opacity: _showControls ? 1.0 : 0.0,
      child: IgnorePointer(
        ignoring: !_showControls,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildFocusIconButton(
                  focusNode: _backFocusNode,
                  icon: Icons.arrow_back,
                  tooltip: "Back",
                  nextNode: firstAfterBack,
                  prevNode: null,
                  onPressed: () {
                    resetPreferredOrientations();
                    Navigator.pop(context);
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.isTv
                        ? "${_tvName ?? widget.title} · S$_currentSeason E$_currentEpisode"
                        : widget.title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (hasSeasons) ...[
                  const SizedBox(width: 8),
                  _buildFocusChipButton(
                    focusNode: _seasonFocusNode,
                    label: _isLoadingTVData ? "S..." : "S$_currentSeason",
                    icon: Icons.keyboard_arrow_down,
                    prevNode: _backFocusNode,
                    nextNode: hasEpisodes ? _episodeFocusNode : _serverFocusNode,
                    onPressed: _isLoadingTVData ? () {} : _showSeasonPicker,
                  ),
                ],
                if (hasEpisodes) ...[
                  const SizedBox(width: 8),
                  _buildFocusChipButton(
                    focusNode: _episodeFocusNode,
                    label: _isLoadingTVData ? "E..." : "E$_currentEpisode",
                    icon: Icons.keyboard_arrow_down,
                    prevNode: hasSeasons ? _seasonFocusNode : _backFocusNode,
                    nextNode: _serverFocusNode,
                    onPressed: _isLoadingTVData ? () {} : _showEpisodePicker,
                  ),
                ],
                const SizedBox(width: 8),
                _buildFocusIconButton(
                  focusNode: _serverFocusNode,
                  icon: Icons.dns_outlined,
                  tooltip: "Change Server",
                  prevNode: prevBeforeServer,
                  nextNode: _infoFocusNode,
                  onPressed: _showServerPicker,
                ),
                const SizedBox(width: 8),
                _buildFocusIconButton(
                  focusNode: _infoFocusNode,
                  icon: Icons.info_outline,
                  tooltip: "Details",
                  prevNode: _serverFocusNode,
                  nextNode: null,
                  onPressed: _showInfo,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFocusIconButton({
    required FocusNode focusNode,
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    FocusNode? prevNode,
    FocusNode? nextNode,
  }) {
    return Focus(
      focusNode: focusNode,
      onFocusChange: (_) => setState(() {}),
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          final key = event.logicalKey;
          if (_isDownKey(key)) {
            _playButtonFocusNode.requestFocus();
            return KeyEventResult.handled;
          } else if (_isRightKey(key) && nextNode != null) {
            nextNode.requestFocus();
            return KeyEventResult.handled;
          } else if (_isLeftKey(key) && prevNode != null) {
            prevNode.requestFocus();
            return KeyEventResult.handled;
          } else if (_isSelectKey(key)) {
            onPressed();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: focusNode.hasFocus ? AppColors.accent : Colors.black54,
          shape: BoxShape.circle,
          border: Border.all(
            color: focusNode.hasFocus ? Colors.white : Colors.white24,
            width: focusNode.hasFocus ? 2.5 : 1,
          ),
          boxShadow: focusNode.hasFocus
              ? [BoxShadow(color: AppColors.accent.withValues(alpha: 0.6), blurRadius: 10, spreadRadius: 2)]
              : [],
        ),
        child: IconButton(
          icon: Icon(icon, color: Colors.white, size: 24),
          tooltip: tooltip,
          onPressed: onPressed,
        ),
      ),
    );
  }

  Widget _buildFocusChipButton({
    required FocusNode focusNode,
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    FocusNode? prevNode,
    FocusNode? nextNode,
  }) {
    return Focus(
      focusNode: focusNode,
      onFocusChange: (_) => setState(() {}),
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          final key = event.logicalKey;
          if (_isDownKey(key)) {
            _playButtonFocusNode.requestFocus();
            return KeyEventResult.handled;
          } else if (_isRightKey(key) && nextNode != null) {
            nextNode.requestFocus();
            return KeyEventResult.handled;
          } else if (_isLeftKey(key) && prevNode != null) {
            prevNode.requestFocus();
            return KeyEventResult.handled;
          } else if (_isSelectKey(key)) {
            onPressed();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: focusNode.hasFocus ? AppColors.accent : Colors.black54,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: focusNode.hasFocus ? Colors.white : Colors.white24,
              width: focusNode.hasFocus ? 2.5 : 1,
            ),
            boxShadow: focusNode.hasFocus
                ? [BoxShadow(color: AppColors.accent.withValues(alpha: 0.6), blurRadius: 10, spreadRadius: 2)]
                : [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(width: 4),
              Icon(icon, color: Colors.white70, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLinux) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(widget.title),
        ),
        body: Center(
          child: ElevatedButton.icon(
            onPressed: _openInBrowser,
            icon: const Icon(Icons.open_in_new),
            label: const Text("Watch in browser"),
          ),
        ),
      );
    }

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (!_showControls) {
            setState(() => _showControls = true);
          }
          _startHideTimer();

          final key = event.logicalKey;
          if (_isBackKey(key)) {
            if (mounted) {
              resetPreferredOrientations();
              Navigator.pop(context);
            }
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Focus(
              focusNode: _playerFocusNode,
              onKeyEvent: (node, event) {
                if (event is KeyDownEvent) {
                  final key = event.logicalKey;
                  if (!_showControls) {
                    setState(() => _showControls = true);
                  }
                  _startHideTimer();

                  if (_isSelectKey(key)) {
                    _togglePlayPause();
                    return KeyEventResult.handled;
                  } else if (_isLeftKey(key)) {
                    _seek(-10);
                    return KeyEventResult.handled;
                  } else if (_isRightKey(key)) {
                    _seek(10);
                    return KeyEventResult.handled;
                  } else if (_isUpKey(key)) {
                    _playButtonFocusNode.requestFocus();
                    return KeyEventResult.handled;
                  } else if (_isDownKey(key)) {
                    setState(() => _showControls = true);
                    return KeyEventResult.handled;
                  }
                }
                return KeyEventResult.ignored;
              },
              child: Listener(
                onPointerDown: (_) {
                  if (!_showControls) {
                    setState(() => _showControls = true);
                  }
                  _startHideTimer();
                },
                child: _buildInAppWebView(),
              ),
            ),
            if (isLoading && !_hasLoadedOnce) _buildLoadingOverlay(),
            if (_showControls && !isLoading)
              Center(
                child: _buildCenterPlayButton(),
              ),
            _buildOverlayControls(),
          ],
        ),
      ),
    );
  }
}

class _FocusableListTile extends StatefulWidget {
  final bool autofocus;
  final bool isSelected;
  final String title;
  final VoidCallback onTap;

  const _FocusableListTile({
    required this.autofocus,
    required this.isSelected,
    required this.title,
    required this.onTap,
  });

  @override
  State<_FocusableListTile> createState() => _FocusableListTileState();
}

class _FocusableListTileState extends State<_FocusableListTile> {
  bool _hasFocus = false;

  bool _isSelectKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.gameButtonA ||
        key == LogicalKeyboardKey.space ||
        key.keyId == 0x00200000017 ||
        key.keyId == 0x001000000a1;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: widget.autofocus,
      onFocusChange: (focused) => setState(() => _hasFocus = focused),
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          final key = event.logicalKey;
          if (_isSelectKey(key)) {
            widget.onTap();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: _hasFocus ? AppColors.accent : (widget.isSelected ? AppColors.surface : Colors.transparent),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: _hasFocus ? Colors.white : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: ListTile(
          title: Text(
            widget.title,
            style: TextStyle(
              color: Colors.white,
              fontWeight: widget.isSelected || _hasFocus ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          onTap: widget.onTap,
        ),
      ),
    );
  }
}
