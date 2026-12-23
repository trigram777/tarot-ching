{{flutter_js}}
{{flutter_build_config}}

// Nothing is fetched from anyone else: CanvasKit is served from here (built with
// --no-web-resources-cdn), and the text's fonts are bundled. A character none of them has would
// send Flutter to Google's fonts for a fallback; it looks here instead, finds nothing, and
// shows an empty box.
_flutter.loader.load({
  config: { fontFallbackBaseUrl: "no-font-fallback/" },
});
