import 'package:dice_coin/helpers/ad_helper.dart';
import 'package:dice_coin/pages/coin_3d.dart';
import 'package:dice_coin/pages/dice_3d.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Required for plugins to initialize before runApp
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize AdMob on supported mobile platforms
  if (AdHelper.isSupported) {
    MobileAds.instance.initialize();
  }

  runApp(const MaterialApp(home: AnimatedButtonsScreen()));
}

class AnimatedButtonsScreen extends StatefulWidget {
  const AnimatedButtonsScreen({super.key});

  @override
  State<AnimatedButtonsScreen> createState() => _AnimatedButtonsScreenState();
}

class _AnimatedButtonsScreenState extends State<AnimatedButtonsScreen> {
  // 0 = Both half, 1 = Button 1 full, 2 = Button 2 full
  int _expandedIndex = 0;
  final GlobalKey _diceKey = GlobalKey();
  final GlobalKey _coinKey = GlobalKey();
  final double _separatorHeight = 1;

  // --- AD VARIABLES ---
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    if (!AdHelper.isSupported) return;
    _bannerAd = BannerAd(
      adUnitId: AdHelper.bannerAdUnitId,
      request: const AdRequest(),
      size: AdSize.banner, // Standard 320x50 banner
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          debugPrint('BannerAd failed to load: $err');
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose(); // Prevent memory leaks
    super.dispose();
  }

  void _toggleExpand(int index) {
    setState(() {
      // If clicking the already expanded button, reset to half-half
      if (_expandedIndex != 0) {
        _expandedIndex = 0;
      } else {
        _expandedIndex = (_expandedIndex == index) ? 0 : index;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.sizeOf(context).height;
    final EdgeInsets screenPadding = MediaQuery.paddingOf(context);
    // Dynamically calculate the ad height to subtract from the safe area
    final double adHeight = _isAdLoaded ? _bannerAd!.size.height.toDouble() : 0;

    final double safeHeight = screenHeight -
        screenPadding.top -
        screenPadding.bottom -
        _separatorHeight -
        adHeight; // Subtract ad height so buttons fit perfectly
    final double expandedViewportHeight =
        (safeHeight + _separatorHeight) * 0.9;

    // Duration for the expansion/contraction
    const Duration animDuration = Duration(milliseconds: 250);

    Widget dice = RealPhysicsDiceScreen(
      showButton: _expandedIndex == 2,
      isExpanded: _expandedIndex == 1,
      viewportHeight: expandedViewportHeight,
      key: _diceKey,
    );

    Widget coin = Coin3DScreen(
      showButton: _expandedIndex == 1,
      isExpanded: _expandedIndex == 2,
      viewportHeight: expandedViewportHeight,
      key: _coinKey,
    );

    return SafeArea(
      child: Scaffold(
        body: Column(
          children: [
            // Button 1
            AnimatedContainer(
              duration: animDuration,
              curve: Curves.easeInOut,
              height: _getHeight(1, safeHeight),
              color: Colors.black,
              clipBehavior: Clip.hardEdge,
              child: InkWell(
                onTap: () => _toggleExpand(1),
                child: IgnorePointer(
                  ignoring: _expandedIndex != 1,
                  child: dice,
                ),
              ),
            ),
            AnimatedContainer(
              duration: animDuration,
              curve: Curves.easeInOut,
              width: double.infinity,
              height: _expandedIndex == 0 ? _separatorHeight : 0,
              color: Colors.white12,
            ),
            AnimatedContainer(
              duration: animDuration,
              curve: Curves.easeInOut,
              height: _getHeight(2, safeHeight),
              color: Colors.black,
              clipBehavior: Clip.hardEdge,
              child: InkWell(
                onTap: () => _toggleExpand(2),
                child: IgnorePointer(
                  ignoring: _expandedIndex != 2,
                  child: coin,
                ),
              ),
            ),
            if (_isAdLoaded && _bannerAd != null)
              Container(
                width: double.infinity, // Forces container to stretch full width
                height: _bannerAd!.size.height.toDouble(), // Matches ad height
                color: Colors.black, // Makes the leftover space black
                alignment: Alignment.center, // Centers the 320px ad in the middle
                child: SizedBox(
                  width: _bannerAd!.size.width.toDouble(),
                  height: _bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                ),
              ),
          ],
        ),
      ),
    );
  }

  double _getHeight(int buttonIndex, double totalHeight) {
    if (_expandedIndex == 0) {
      return totalHeight / 2; // Default: Half screen each
    } else if (_expandedIndex == buttonIndex) {
      return (totalHeight + _separatorHeight) * (0.9); // Fill entire screen
    } else {
      return (totalHeight + _separatorHeight) * (0.1); // Contract to nothing
    }
  }
}
