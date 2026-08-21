import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../core/platform/orientation_policy.dart';
import '../wiring/chime_desk.dart';
import '../wiring/glass_cabinet.dart';
import '../wiring/hush_log.dart';
import '../wiring/line_sense.dart';
import '../wiring/visitor_voice.dart';
import 'unlit_page.dart';

/// Full-screen remote content.
class LanternGlass extends StatefulWidget {
  const LanternGlass({
    super.key,
    required this.address,
    required this.cabinet,
    required this.line,
    required this.chime,
    required this.voice,
    this.coldTap = false,
  });

  final String address;
  final GlassCabinet cabinet;
  final LineSense line;
  final ChimeDesk chime;
  final VisitorVoice voice;

  /// Set only when a notification launched a terminated app.
  final bool coldTap;

  @override
  State<LanternGlass> createState() => _LanternGlassState();
}

class _LanternGlassState extends State<LanternGlass>
    with WidgetsBindingObserver {
  /// Retry ceiling for a redirect loop.
  static const int _loopCeiling = 5;

  /// How long immersive mode is given to settle before the view is mounted on a
  /// cold tap.
  static const Duration _coldSettle = Duration(milliseconds: 310);

  /// Delay after the page reports itself loaded, before the viewport is nudged.
  static const Duration _afterLoad = Duration(milliseconds: 960);

  /// The native frame keeps its pre-rotation width for a while, so the page is
  /// told to reflow several times as it settles.
  static const List<int> _reflowAt = <int>[85, 240, 395, 610, 905];

  late final WebViewController _web;
  StreamSubscription<List<ConnectivityResult>>? _lineWatch;
  Timer? _metricsSettle;

  bool _mountView = false;
  bool _leftForOffline = false;
  bool _coldReloaded = false;
  int _loopRetries = 0;
  String? _lastTop;

  @override
  void initState() {
    super.initState();
    OrientationPolicy.allowAll();
    WidgetsBinding.instance.addObserver(this);

    _web = WebViewController.fromPlatformCreationParams(
      WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      ),
    )
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(widget.voice.voice)
      ..setBackgroundColor(const Color(0xFF000000))
      ..setNavigationDelegate(_delegate());

    final platform = _web.platform;
    if (platform is WebKitWebViewController) {
      platform.setAllowsBackForwardNavigationGestures(true);
    }

    widget.chime.onAddress = _openAddress;
    _watchLine();

    if (widget.coldTap) {
      _settleThenLoad();
    } else {
      _dimChrome();
      _mountView = true;
      _web.loadRequest(Uri.parse(widget.address));
    }
  }

  @override
  void dispose() {
    _metricsSettle?.cancel();
    _lineWatch?.cancel();
    widget.chime.onAddress = null;
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _dimChrome() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  /// Immersive mode only takes effect on the next frame, and a view mounted
  /// before then measures its height against a status bar that is about to
  /// disappear — which is what bakes in a stretched layout. Waiting here keeps
  /// the device in its current orientation; forcing a rotation to provoke the
  /// recalculation makes the link visibly open sideways and then flip.
  Future<void> _settleThenLoad() async {
    _dimChrome();
    await Future<void>.delayed(_coldSettle);
    if (!mounted) return;
    setState(() => _mountView = true);
    await _web.loadRequest(Uri.parse(widget.address));
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    setState(() {});
    _nudgeReflow();
    _metricsSettle?.cancel();
    _metricsSettle = Timer(const Duration(milliseconds: 390), () {
      if (!mounted) return;
      _dressViewport();
      _pinScale();
    });
  }

  void _nudgeReflow() {
    for (final ms in _reflowAt) {
      Future<void>.delayed(Duration(milliseconds: ms), () {
        if (!mounted) return;
        _web.runJavaScript(
          'window.dispatchEvent(new Event("orientationchange"));'
          'window.dispatchEvent(new Event("resize"));'
          'if(window.visualViewport)'
          'window.visualViewport.dispatchEvent(new Event("resize"));',
        );
      });
    }
  }

  void _watchLine() {
    _lineWatch = widget.line.shifts.listen((results) {
      final down = results.every((r) => r == ConnectivityResult.none);
      // An interface that is simply gone needs no probe — resolving while the
      // radio is off blocks long enough for the view to paint its own error.
      if (down) _leaveForOffline();
    });
  }

  NavigationDelegate _delegate() => NavigationDelegate(
    onNavigationRequest: (request) {
      final target = Uri.tryParse(request.url);
      if (target == null) return NavigationDecision.prevent;

      // Gate by scheme only. The host is deliberately not checked: the settings
      // response may point at a different host after release, and a baked-in
      // list would silently drop it.
      const inline = <String>{'http', 'https', 'about', 'data', 'blob'};
      if (inline.contains(target.scheme)) {
        if (request.isMainFrame) _lastTop = request.url;
        return NavigationDecision.navigate;
      }
      if (target.scheme == 'javascript') return NavigationDecision.prevent;

      launchUrl(target, mode: LaunchMode.externalApplication);
      return NavigationDecision.prevent;
    },
    onPageFinished: (_) {
      _loopRetries = 0;
      _dressViewport();
      _pinScale();
      _liftField();
      Future<void>.delayed(_afterLoad, () {
        if (!mounted) return;
        setState(() {});
        _web.runJavaScript(
          'window.dispatchEvent(new Event("resize"));'
          'if(window.visualViewport)'
          'window.visualViewport.dispatchEvent(new Event("resize"));',
        );
        _dressViewport();
        if (widget.coldTap && !_coldReloaded) {
          _coldReloaded = true;
          _web.reload();
        }
      });
    },
    onWebResourceError: (error) {
      // A cancelled navigation is routine — usually a redirect superseding the
      // request we started.
      if (error.errorCode == -999) return;

      // WebKit reports null for the main navigation often enough that treating
      // it as a subframe swallows real failures and leaves a frozen screen.
      final top = error.isForMainFrame ?? true;
      final text = error.description.toLowerCase();
      final looping =
          error.errorCode == -1007 ||
          text.contains('too_many_redirects') ||
          text.contains('too many redirects');

      if (looping && _lastTop != null && _loopRetries < _loopCeiling) {
        _loopRetries++;
        hush(() => '[JL.GLASS] redirect loop, retry $_loopRetries');
        _web.loadRequest(Uri.parse(_lastTop!));
        return;
      }
      if (!top) return;
      _leaveForOfflineAfterProbe();
    },
  );

  void _openAddress(String address) {
    if (!mounted) return;
    _lastTop = address;
    _loopRetries = 0;
    _web.loadRequest(Uri.parse(address));
  }

  Future<void> _leaveForOfflineAfterProbe() async {
    // A load error can be transient, so this path confirms before giving up.
    if (await widget.line.canReach()) return;
    _leaveForOffline();
  }

  void _leaveForOffline() {
    if (_leftForOffline || !mounted) return;
    _leftForOffline = true;
    // The last top-frame URL beats the config URL on re-entry — the user was
    // reading a specific page when the link dropped, and dumping them back on
    // the front door is the exact regression the retry flow is meant to avoid.
    final resume = _lastTop ?? widget.address;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => UnlitPage(
          line: widget.line,
          rebuild: (context) => LanternGlass(
            address: resume,
            cabinet: widget.cabinet,
            line: widget.line,
            chime: widget.chime,
            voice: widget.voice,
          ),
        ),
      ),
    );
  }

  // ── Page adjustments ──────────────────────────────────────────────────────
  //
  // Three of them, each idempotent behind its own flag. Inline playback is
  // handled by the platform parameters above rather than by a fourth script.

  /// Neutralises the inset variables the site may reserve space with, keeps the
  /// document from rubber-banding, and puts a floor under input text size so
  /// focusing a field does not zoom the page.
  ///
  /// It never touches horizontal padding or root margins: zeroing those erases
  /// the gutters the site was designed with and the content ends up flush
  /// against the screen edge.
  void _dressViewport() {
    _web.runJavaScript('''
(function(w,d){
  if(w.__lanternDressed) { w.__lanternDressed(); return; }
  var SHEET='lantern-glass-sheet';
  var css=':root{'
    +'--safe-area-inset-top:0px!important;--safe-area-inset-right:0px!important;'
    +'--safe-area-inset-bottom:0px!important;--safe-area-inset-left:0px!important;'
    +'--sat:0px!important;--sar:0px!important;--sab:0px!important;--sal:0px!important;'
    +'--safe-top:0px!important;--safe-bottom:0px!important;'
    +'--safe-left:0px!important;--safe-right:0px!important;}'
    +'.app-header,.js-safe-top,.has-safe-top{padding-top:0!important;margin-top:0!important;}'
    +'html,body{overscroll-behavior:none!important;overscroll-behavior-y:none!important;'
    +'touch-action:pan-y!important;}'
    +'input,textarea,select{font-size:max(16px,1em)!important;}';
  function keyboardUp(){
    return !!(w.visualViewport && w.visualViewport.height < w.innerHeight*0.75);
  }
  function apply(){
    // Rewriting the viewport tag while the keyboard animates makes WebKit
    // recompute insets mid-flight, which reads as a jump.
    if(keyboardUp()) return;
    var s=d.getElementById(SHEET);
    if(!s){ s=d.createElement('style'); s.id=SHEET; (d.head||d.documentElement).appendChild(s); }
    if(s.textContent!==css) s.textContent=css;
    var m=d.querySelector('meta[name="viewport"]');
    if(m){
      var c=m.getAttribute('content')||'';
      if(c.indexOf('viewport-fit')<0) m.setAttribute('content',c+',viewport-fit=contain');
    }
  }
  w.__lanternDressed=apply;
  apply();
  var push=history.pushState, swap=history.replaceState;
  history.pushState=function(){ push.apply(this,arguments); setTimeout(apply,180); };
  history.replaceState=function(){ swap.apply(this,arguments); setTimeout(apply,180); };
  w.addEventListener('popstate',function(){ setTimeout(apply,180); });
  setInterval(apply,3100);
})(window,document);
''');
  }

  /// Holds the page at its natural scale and removes the grey flash on tap.
  /// Disabling zoom on the controller alone is not enough on this platform.
  void _pinScale() {
    _web.runJavaScript('''
(function(w,d){
  if(w.__lanternPinned) { w.__lanternPinned(); return; }
  var LOCK='width=device-width,initial-scale=1,maximum-scale=1,minimum-scale=1,'
    +'user-scalable=no,viewport-fit=contain';
  function pin(){
    var m=d.querySelector('meta[name="viewport"]');
    if(!m){ m=d.createElement('meta'); m.name='viewport'; (d.head||d.documentElement).appendChild(m); }
    if(m.getAttribute('content')!==LOCK) m.setAttribute('content',LOCK);
    var t=d.getElementById('lantern-tap');
    if(!t){
      t=d.createElement('style'); t.id='lantern-tap';
      t.textContent='*{-webkit-tap-highlight-color:transparent!important;}'
        +':not(input):not(textarea):not([contenteditable]){-webkit-touch-callout:none;}';
      (d.head||d.documentElement).appendChild(t);
    }
  }
  w.__lanternPinned=pin;
  pin();
  ['gesturestart','gesturechange','gestureend'].forEach(function(e){
    d.addEventListener(e,function(ev){ ev.preventDefault(); },{passive:false});
  });
  var last=0;
  d.addEventListener('touchend',function(ev){
    var now=Date.now();
    if(now-last<=320) ev.preventDefault();
    last=now;
  },{passive:false});
  d.addEventListener('touchmove',function(ev){
    if(ev.touches && ev.touches.length>1) ev.preventDefault();
  },{passive:false});
  setTimeout(pin,190);
})(window,document);
''');
  }

  /// Brings a focused field above the keyboard.
  ///
  /// One deferred call with the instant behaviour: an animated scroll runs a
  /// second animator against the keyboard's own and the two fight.
  void _liftField() {
    _web.runJavaScript('''
(function(w,d){
  if(w.__lanternLift) return;
  w.__lanternLift=1;
  d.addEventListener('focusin',function(ev){
    var el=ev.target;
    if(!el || !el.tagName) return;
    var tag=el.tagName.toLowerCase();
    if(tag!=='input' && tag!=='textarea' && !el.isContentEditable) return;
    setTimeout(function(){
      try{ el.scrollIntoView({behavior:'auto',block:'nearest'}); }catch(e){}
    },370);
  },true);
})(window,document);
''');
  }

  Future<bool> _stepBack() async {
    if (await _web.canGoBack()) {
      await _web.goBack();
    }
    // Never pops: on the first page the gesture must do nothing rather than
    // dismiss the content.
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Padded on every side: the top cutout, the side cutout in landscape, and
    // the home indicator all need real clearance.
    final safe = MediaQuery.of(context).viewPadding;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _stepBack();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: _mountView
            ? Padding(
                padding: EdgeInsets.only(
                  top: safe.top,
                  bottom: safe.bottom,
                  left: safe.left,
                  right: safe.right,
                ),
                child: WebViewWidget(controller: _web),
              )
            : const ColoredBox(color: Colors.black),
      ),
    );
  }
}

/// True when the platform can host the remote surface at all.
bool get glassSupported => Platform.isIOS;
