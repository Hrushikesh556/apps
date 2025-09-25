import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:micro_habit_tracker/services/admob_service.dart';

class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({super.key});

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget> {
  NativeAd? _nativeAd;
  bool _nativeAdIsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadNativeAd();
  }

  void _loadNativeAd() {
    _nativeAd = NativeAd(
      adUnitId: AdMobService.nativeAdUnitId,
      factoryId: 'listTile', // This needs to be defined in Android/iOS
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (Ad ad) {
          setState(() {
            _nativeAdIsLoaded = true;
          });
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          ad.dispose();
          setState(() {
            _nativeAdIsLoaded = false;
          });
          print('Native ad failed to load: $error');
        },
        onAdClicked: (Ad ad) => print('Native ad clicked.'),
        onAdImpression: (Ad ad) => print('Native ad impression.'),
        onAdClosed: (Ad ad) => print('Native ad closed.'),
        onAdOpened: (Ad ad) => print('Native ad opened.'),
      ),
    );
    _nativeAd!.load();
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_nativeAdIsLoaded && _nativeAd != null) {
      return Container(
        alignment: Alignment.center,
        height: 70.0, // Adjust height as needed for your native ad format
        child: AdWidget(ad: _nativeAd!),
      );
    } else {
      return const SizedBox.shrink(); // Or a placeholder
    }
  }
}
