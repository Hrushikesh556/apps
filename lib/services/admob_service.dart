import 'dart:async';
import 'dart:io';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdMobService {
  static bool _isInitialized = false;

  // Test Ad Unit IDs - Replace with your actual Ad Unit IDs from AdMob console
  static String get bannerAdUnitId => Platform.isAndroid
      ? 'ca-app-pub-8820381177364574/8552919922' // Test banner ID for Android
      : 'ca-app-pub-3940256099942544/2934735716'; // Test banner ID for iOS

  static String get interstitialAdUnitId => Platform.isAndroid
      ? 'ca-app-pub-8820381177364574/3516215664' // Test interstitial ID for Android
      : 'ca-app-pub-3940256099942544/4411468910'; // Test interstitial ID for iOS

  static String get nativeAdUnitId => Platform.isAndroid
      ? 'ca-app-pub-8820381177364574/9446504662' // Test native ID for Android
      : 'ca-app-pub-3940256099942544/3986624511'; // Test native ID for iOS

  static Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await MobileAds.instance.initialize().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          print('AdMob initialization timed out');
          throw TimeoutException('AdMob initialization timed out', const Duration(seconds: 10));
        },
      );
      _isInitialized = true;
    } catch (e) {
      print('AdMob initialization failed: $e');
      _isInitialized = false;
      rethrow;
    }
  }

  static InterstitialAd? _interstitialAd;
  static int _numInterstitialLoadAttempts = 0;
  static const int maxFailedLoadAttempts = 3;

  static void createInterstitialAd() {
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _interstitialAd = ad;
          _numInterstitialLoadAttempts = 0;
        },
        onAdFailedToLoad: (LoadAdError error) {
          _numInterstitialLoadAttempts++;
          _interstitialAd = null;
          if (_numInterstitialLoadAttempts <= maxFailedLoadAttempts) {
            createInterstitialAd();
          }
        },
      ),
    );
  }

  static void showInterstitialAd() {
    if (_interstitialAd == null) {
      return;
    }
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (InterstitialAd ad) {
        ad.dispose();
        createInterstitialAd();
      },
      onAdFailedToShowFullScreenContent: (InterstitialAd ad, AdError error) {
        ad.dispose();
        createInterstitialAd();
      },
    );
    _interstitialAd!.show();
    _interstitialAd = null;
  }

  static NativeAd? _nativeAd;
  static bool _nativeAdIsLoaded = false;

  static NativeAd get nativeAd => _nativeAd!;
  static bool get nativeAdIsLoaded => _nativeAdIsLoaded;

  static void createNativeAd() {
    _nativeAd = NativeAd(
      adUnitId: nativeAdUnitId,
      factoryId: 'listTile', // This needs to be defined in Android/iOS
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (Ad ad) {
          _nativeAdIsLoaded = true;
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          _nativeAdIsLoaded = false;
          ad.dispose();
        },
        onAdClicked: (Ad ad) {},
        onAdClosed: (Ad ad) {
          print('Native ad closed.');
        },
        onAdOpened: (Ad ad) {
          print('Native ad opened.');
        },
        onAdImpression: (Ad ad) {
          print('Native ad impression.');
        },
      ),
    );
    _nativeAd!.load();
  }

  static BannerAd createBannerAd() {
    BannerAd bannerAd = BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) {
          print('Banner ad loaded.');
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          print('Banner ad failed to load: $error');
          ad.dispose();
        },
        onAdOpened: (Ad ad) {
          print('Banner ad opened.');
        },
        onAdClosed: (Ad ad) {
          print('Banner ad closed.');
        },
      ),
    );
    bannerAd.load();
    return bannerAd;
  }

  static void disposeNativeAd() {
    _nativeAd?.dispose();
    _nativeAdIsLoaded = false;
  }
}
