/*
 * ShadowHealth JS shim (native iOS wrapper only).
 * The Shadow Fitness web build does not bundle @capacitor/core, so this tiny file
 * (injected into www/index.html by `npm run sync-web`) exposes the native plugin as:
 *   window.Capacitor.Plugins.ShadowHealth
 *   window.ShadowHealth                      (same object)
 * and polyfills window.Capacitor.registerPlugin(name) if it is missing.
 * In Safari / the home-screen web app this file is never loaded, so nothing here runs.
 * See INTERFACE.md for the method contract.
 */
(function () {
  var cap = window.Capacitor;
  if (!cap || typeof cap.nativePromise !== "function") return; // not inside the native shell
  var METHODS = ["isAvailable", "requestAuthorization", "getSleep", "getSteps", "getActiveEnergy", "getRestingEnergy", "getDailySummary"];
  function makeProxy(name, methods) {
    var obj = {};
    (methods || []).forEach(function (m) {
      obj[m] = function (opts) { return cap.nativePromise(name, m, opts || {}); };
    });
    // Unknown methods still route to native (forward compatible).
    return typeof Proxy === "function"
      ? new Proxy(obj, { get: function (t, p) { if (p in t || typeof p !== "string" || p === "then") return t[p]; return function (o) { return cap.nativePromise(name, p, o || {}); }; } })
      : obj;
  }
  cap.Plugins = cap.Plugins || {};
  var sh = makeProxy("ShadowHealth", METHODS);
  cap.Plugins.ShadowHealth = sh;
  window.ShadowHealth = sh;
  if (typeof cap.registerPlugin !== "function") {
    cap.registerPlugin = function (name) {
      if (!cap.Plugins[name]) cap.Plugins[name] = makeProxy(name, []);
      return cap.Plugins[name];
    };
  }
  window.SHADOW_NATIVE = { platform: "ios", plugin: "ShadowHealth", shimVersion: 1 };
  try { window.dispatchEvent(new Event("shadowhealth:ready")); } catch (e) {}
})();
