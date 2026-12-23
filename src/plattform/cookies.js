// Cookie-Hinweise automatisch annehmen (Einstellungen, Reiter „Internet“; ab Werk aus). Claude, 23.12.2026
// Läuft in jedem Rahmen der Seite, aber getrennt von ihrem eigenen Code. Klickt höchstens dreimal, nur in den ersten 20 Sekunden und nur:
//   1. auf die Zustimmen-Knöpfe bekannter Cookie-Dienste oder
//   2. auf einen Knopf mit genau passendem Text, wenn drumherum ein Fenster steht, in dem es um Cookies oder Einwilligung geht.
// Nie: etwas mit Abo, Kauf, Bestellung oder Anmeldung, nie in einem Formular mit Kennwort, Mail oder Telefon.
(function () {
  "use strict";
  var ende = Date.now() + 20000, klicks = 0, uhr = 0, erledigt = [];

  var BEKANNT = [
    "#onetrust-accept-btn-handler",                                   // OneTrust
    "#CybotCookiebotDialogBodyLevelButtonLevelOptinAllowAll", "#CybotCookiebotDialogBodyButtonAccept",
    "#didomi-notice-agree-button",
    "[data-testid='uc-accept-all-button']", "#uc-btn-accept-banner", "#accept.uc-accept-button",   // Usercentrics
    ".cmpboxbtnyes", "#cmpwelcomebtnyes a", "#cmpbntyestxt",          // consentmanager
    ".qc-cmp2-summary-buttons button[mode='primary']",
    ".cmplz-accept", ".cky-btn-accept", ".cc-allow", ".cc-accept-all", "#cookie_action_close_header",
    "[data-borlabs-cookie-accept-all]", "[data-cookie-accept-all]", ".brlbs-btn-accept-all",
    ".osano-cm-accept-all", "#truste-consent-button", ".iubenda-cs-accept-btn", ".klaro .cm-btn-success", "#sp-cc-accept",
    ".fc-cta-consent", "button#L2AGLb"                                // Google
  ];
  var TEXT = new RegExp("^(" + [
    "(alle|alles|allen|allem|sämtliche|sämtlichen)( cookies)? (akzeptieren|annehmen|zulassen|erlauben|zustimmen|einwilligen)",
    "(cookies |ich )?(akzeptieren|annehmen|zulassen|erlauben|zustimmen|einwilligen|akzeptiere)",
    "ich stimme zu", "(ich bin )?einverstanden", "verstanden", "geht klar", "ok(ay)?", "ja,? (gerne|gern|zustimmen|einverstanden)",
    "(accept|allow|agree to)( all)?( cookies)?", "accept all & (continue|close)", "(i )?agree", "i accept", "got it", "yes,? i agree"
  ].join("|") + ")( (und|&|and) (weiter|schließen|fortfahren|weiterlesen|continue|close|proceed))?$", "i");
  var THEMA = /cookie|einwilligung|consent/i;
  var NIE = /\babo|kauf|bestell|kostenpflicht|bezahl|zahlungs|registrier|anmeld|einlogg|newsletter|agb|subscri|purchase|\bbuy\b|\bpay\b|\border\b|sign (in|up)|log ?in/i;
  var KASTEN = /cookie|consent|cmp|gdpr|dsgvo|privacy|datenschutz/i;

  function text(e) {
    var t = (e.innerText || e.value || e.getAttribute("aria-label") || e.title || "");
    return t.replace(/[\s\u00a0]+/g, " ").replace(/^[^\wäöü]+|[^\wäöüß]+$/gi, "");
  }
  function sichtbar(e) {
    var r = e.getBoundingClientRect(), s = getComputedStyle(e);
    return r.width > 8 && r.height > 8 && s.visibility !== "hidden" && s.display !== "none" && !e.disabled;
  }
  function eltern(e) { return e.parentElement || (e.getRootNode && e.getRootNode().host) || null; }
  function heikel(e) { return !!(e.querySelector && e.querySelector("input[type=password], input[type=email], input[type=tel]")); }

  // Steht der Knopf in einem Fenster, in dem es um Cookies geht?
  function imHinweis(e) {
    var k = e, n, s, t, fenster;
    for (n = 0; k && n < 14; n++, k = eltern(k)) {
      if (k === document.body || k === document.documentElement) { break; }
      if (heikel(k)) { return false; }
      s = getComputedStyle(k);
      fenster = s.position === "fixed" || s.position === "sticky" || k.tagName === "DIALOG" || /dialog/.test(k.getAttribute("role") || "") ||
        KASTEN.test(k.id + " " + (typeof k.className === "string" ? k.className : ""));
      if (fenster) {
        t = k.innerText || (k.shadowRoot && k.shadowRoot.textContent) || "";
        if (t.length < 30000 && THEMA.test(t)) { return true; }
      }
    }
    // Eigene Hinweisseite (consent.…) oder ein Rahmen, der nur aus dem Hinweis besteht
    if ((window !== window.top || /^consent\./.test(location.hostname)) && document.body && !heikel(document.body)) {
      t = document.body.innerText || "";
      return t.length < 30000 && THEMA.test(t);
    }
    return false;
  }
  function wurzeln() {                                                // Dokument und offene Schattenbäume
    var alle = [document], i, j, l;
    for (i = 0; i < alle.length && alle.length < 40; i++) {
      l = alle[i].querySelectorAll("*");
      for (j = 0; j < l.length && j < 12000; j++) { if (l[j].shadowRoot) { alle.push(l[j].shadowRoot); } }
    }
    return alle;
  }
  function finden() {
    var w = wurzeln(), i, j, l, e, t;
    for (i = 0; i < w.length; i++) {
      l = w[i].querySelectorAll(BEKANNT.join(","));
      for (j = 0; j < l.length; j++) { if (erledigt.indexOf(l[j]) < 0 && sichtbar(l[j]) && !NIE.test(text(l[j]))) { return l[j]; } }
    }
    for (i = 0; i < w.length; i++) {
      l = w[i].querySelectorAll("button, [role=button], a, input[type=button], input[type=submit]");
      for (j = 0; j < l.length && j < 3000; j++) {
        e = l[j]; if (erledigt.indexOf(e) >= 0) { continue; }
        t = text(e); if (t.length < 2 || t.length > 45 || !TEXT.test(t) || NIE.test(t)) { continue; }
        if (sichtbar(e) && imHinweis(e)) { return e; }
      }
    }
    return null;
  }
  function runde() {
    var e = null;
    if (Date.now() > ende || klicks >= 3) { clearInterval(uhr); return; }
    try { e = finden(); } catch (f) { e = null; }
    if (e) { klicks++; erledigt.push(e); ende = Math.min(ende, Date.now() + 5000); e.click(); }
  }
  uhr = setInterval(runde, 400); runde();
})();
