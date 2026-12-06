import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Google AdMob banner ads (Android and iOS only; nothing on web).
///
/// Android uses Hisaab's own AdMob app (AndroidManifest.xml) and banner unit
/// in release builds; debug builds show Google's "Test Ad" banner. iOS still
/// uses Google's test ids until an iOS app is added in AdMob.
class Ads {
  // Hisaab's real banner unit. Debug builds use Google's test unit instead so
  // your own taps never count as invalid clicks.
  static const _androidBanner = 'ca-app-pub-3577606735220194/9106654543';
  static const _androidTestBanner = 'ca-app-pub-3940256099942544/9214589741';
  static const _iosBanner = 'ca-app-pub-3940256099942544/2435281174';

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get bannerUnitId =>
      defaultTargetPlatform == TargetPlatform.iOS
          ? _iosBanner
          : (kReleaseMode ? _androidBanner : _androidTestBanner);

  /// Call once at startup. Does not block the app if it fails.
  static Future<void> init() async {
    if (!supported) return;
    try {
      await MobileAds.instance.initialize();
    } catch (e) {
      debugPrint('AdMob init failed: $e');
    }
  }
}

/// An adaptive banner that fills the screen width. Takes no space until an
/// ad has loaded, and collapses again if loading fails (e.g. offline).
class BannerAdBox extends StatefulWidget {
  const BannerAdBox({super.key, this.padBottom = false});

  /// Add the system navigation-bar inset below the ad (when it is the
  /// last thing on screen).
  final bool padBottom;

  @override
  State<BannerAdBox> createState() => _BannerAdBoxState();
}

class _BannerAdBoxState extends State<BannerAdBox> {
  BannerAd? _ad;
  bool _loaded = false;
  int? _width;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final width = MediaQuery.sizeOf(context).width.truncate();
    if (Ads.supported && width != _width) {
      _width = width;
      _load(width);
    }
  }

  Future<void> _load(int width) async {
    final size =
        await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
    if (!mounted || size == null) return;
    await _ad?.dispose();
    _loaded = false;
    _ad = BannerAd(
      adUnitId: Ads.bannerUnitId,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner failed: $error');
          ad.dispose();
          if (mounted) {
            setState(() {
              _ad = null;
              _loaded = false;
            });
          }
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return SafeArea(
      bottom: widget.padBottom,
      top: false,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
