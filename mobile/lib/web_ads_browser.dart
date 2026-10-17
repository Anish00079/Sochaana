import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

@JS('sochaaNaaAds')
external _WebAdsApi? get _ads;

extension type _WebAdsApi(JSObject _) implements JSObject {
  external bool isEnabled(String placement);
  external void mount(
    web.HTMLElement element,
    String placement,
    JSFunction state,
  );
  external void setActive(web.HTMLElement element, bool active);
  external void unmount(web.HTMLElement element);
}

/// A browser-only HTML placement; native platforms never import its ad SDK.
class WebAdPanel extends StatefulWidget {
  const WebAdPanel({super.key, required this.active, this.placement = 'home'});
  final bool active;
  final String placement;

  @override
  State<WebAdPanel> createState() => _WebAdPanelState();
}

class _WebAdPanelState extends State<WebAdPanel> {
  web.HTMLElement? _element;
  bool _hidden = false;
  late final JSFunction _ready;

  @override
  void initState() {
    super.initState();
    _ready = ((web.Event event) {
      if (mounted) setState(() {});
    }).toJS;
    web.window.addEventListener('sochaanaa-ads-ready', _ready);
  }

  @override
  void didUpdateWidget(WebAdPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final element = _element;
    if (element != null) _ads?.setActive(element, widget.active);
  }

  void _created(Object value) {
    final element = value as web.HTMLElement;
    _element = element;
    _ads?.mount(
      element,
      widget.placement,
      ((JSString status) {
        if (mounted &&
            (status.toDart == 'empty' || status.toDart == 'failed')) {
          _ads?.unmount(element);
          setState(() => _hidden = true);
        }
      }).toJS,
    );
    _ads?.setActive(element, widget.active);
  }

  @override
  void dispose() {
    web.window.removeEventListener('sochaanaa-ads-ready', _ready);
    final element = _element;
    if (element != null) _ads?.unmount(element);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden || !(_ads?.isEnabled(widget.placement) ?? false)) {
      return const SizedBox.shrink();
    }
    return Offstage(
      offstage: !widget.active,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 300) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: SizedBox(
                width: 300,
                height: 312,
                child: HtmlElementView.fromTagName(
                  tagName: 'div',
                  onElementCreated: _created,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
