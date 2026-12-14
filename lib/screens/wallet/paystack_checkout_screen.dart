import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PaystackCheckoutScreen extends StatefulWidget {
  final Uri checkoutUri;

  const PaystackCheckoutScreen({super.key, required this.checkoutUri});

  @override
  State<PaystackCheckoutScreen> createState() => _PaystackCheckoutScreenState();
}

class _PaystackCheckoutScreenState extends State<PaystackCheckoutScreen> {
  late final WebViewController _controller;

  bool _isLoading = true;
  int _loadingProgress = 0;
  String? _error;

  static const Color _green = Color(0xFF00C853);

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent('Flutter;Webview')
      ..setBackgroundColor(const Color(0xFFFFFFFF))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _handleNavigation,
          onProgress: (progress) {
            if (!mounted) return;

            setState(() {
              _loadingProgress = progress;
            });
          },
          onPageStarted: (_) {
            if (!mounted) return;

            setState(() {
              _isLoading = true;
              _error = null;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;

            setState(() {
              _isLoading = false;
              _loadingProgress = 100;
            });
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame != true || !mounted) return;

            setState(() {
              _isLoading = false;
              _error =
                  'Unable to load this checkout page. '
                  'Please check your internet connection and try again.';
            });
          },
        ),
      )
      ..loadRequest(widget.checkoutUri);
  }

  NavigationDecision _handleNavigation(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);

    if (uri == null) {
      return NavigationDecision.prevent;
    }

    // Only handle main-frame navigation for external apps.
    if (!request.isMainFrame) {
      return NavigationDecision.navigate;
    }

    final scheme = uri.scheme.toLowerCase();

    final isWebUrl = scheme == 'http' || scheme == 'https';

    // OPay may use HTTPS links that need to open outside the WebView.
    final isOpayLink = _isOpayHost(uri.host);

    // Keep ordinary Paystack checkout, bank and 3DS pages
    // inside the WebView.
    final shouldOpenExternally =
        isOpayLink ||
        (!isWebUrl &&
            scheme != 'about' &&
            scheme != 'data' &&
            scheme != 'javascript' &&
            scheme != 'blob' &&
            scheme != 'file');

    if (shouldOpenExternally) {
      debugPrint(
        'HYELL Checkout: External handoff '
        '${uri.scheme}://${uri.host}',
      );

      unawaited(_openExternalApp(uri));

      return NavigationDecision.prevent;
    }

    return NavigationDecision.navigate;
  }

  bool _isOpayHost(String host) {
    final normalizedHost = host.toLowerCase();

    const opayDomains = ['opay.com', 'opayweb.com'];

    return opayDomains.any(
      (domain) =>
          normalizedHost == domain || normalizedHost.endsWith('.$domain'),
    );
  }

  Future<void> _openExternalApp(Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && mounted) {
        _showExternalAppError();
      }
    } catch (e) {
      debugPrint('HYELL Checkout external launch failed: $e');

      if (mounted) {
        _showExternalAppError();
      }
    }
  }

  void _showExternalAppError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Could not open the payment app. '
          'Please check that it is installed and try again.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _reload() async {
    setState(() {
      _error = null;
      _isLoading = true;
      _loadingProgress = 0;
    });

    await _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Secure checkout',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Return to HYELL',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Reload checkout',
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_isLoading)
              LinearProgressIndicator(
                value: _loadingProgress == 0 ? null : _loadingProgress / 100,
                color: _green,
                backgroundColor: Colors.transparent,
                minHeight: 3,
              ),
            if (_error != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          size: 48,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          onPressed: _reload,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try again'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Expanded(child: WebViewWidget(controller: _controller)),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                border: Border(
                  top: BorderSide(color: Theme.of(context).dividerColor),
                ),
              ),
              child: Column(
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline, size: 15, color: _green),
                      SizedBox(width: 6),
                      Text(
                        'Secure payment powered by Paystack',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Return to HYELL'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
