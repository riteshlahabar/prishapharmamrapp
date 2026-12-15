// Custom bootstrap. Flutter generates this file when it is absent; because it
// is present, `flutter build web` substitutes the two templates below and
// ships the rest verbatim.
//
// It exists for two reasons neither of which the default bootstrap covers:
// mounting the canvas into #app (so the safe-area insets in index.html apply
// to it) and taking the splash down on the first painted frame.

{{flutter_js}}
{{flutter_build_config}}

(function () {
  var splash = document.getElementById('splash');
  var note = splash && splash.querySelector('.note');
  var done = false;

  function dismiss() {
    if (done || !splash) return;
    done = true;
    splash.classList.add('gone');
    // Removed only after the fade, or the node would vanish mid-transition.
    // 400ms against a .35s transition, with the margin deliberate.
    setTimeout(function () {
      if (splash.parentNode) splash.parentNode.removeChild(splash);
    }, 400);
  }

  // Flutter fires this on the window once it has rasterised a frame. Waiting
  // for it — rather than for runApp() to resolve — is what guarantees the
  // splash is covering real pixels when it lifts, with no white gap between.
  window.addEventListener('flutter-first-frame', dismiss);

  // A rep on a weak connection between clinics gets a stalled download and,
  // without this, an animated bar forever. Say so instead: the bar keeps
  // sweeping, because the download may still complete, but the caption stops
  // claiming that all is well.
  setTimeout(function () {
    if (!done && note) {
      note.textContent = 'Still loading — check your internet connection.';
    }
  }, 20000);

  _flutter.loader.load({
    config: {
      // Keeps the canvas inside the insets #app defines. Without a
      // hostElement the loader appends to <body> and ignores them.
      hostElement: document.getElementById('app'),
    },
  });
})();
