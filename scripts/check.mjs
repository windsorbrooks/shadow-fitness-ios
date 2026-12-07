// Sanity checks for the iOS project (runs on any OS, no Xcode needed).
import fs from "node:fs";
const must = [
  ["ios/App/App/ShadowHealthPlugin.swift", /jsName = "ShadowHealth"/],
  ["ios/App/App/ShadowBridgeViewController.swift", /registerPluginInstance\(ShadowHealthPlugin\(\)\)/],
  ["ios/App/App/CapacitorView.swift", /ShadowBridgeViewController\(\)/],
  ["ios/App/App/App.entitlements", /com\.apple\.developer\.healthkit<\/key>/],
  ["ios/App/App/Info.plist", /NSHealthShareUsageDescription/],
  ["ios/App/App.xcodeproj/project.pbxproj", /CODE_SIGN_ENTITLEMENTS = App\/App\.entitlements/],
  ["ios/App/App.xcodeproj/project.pbxproj", /ShadowHealthPlugin\.swift in Sources/],
  ["www/index.html", /shadow-health\.js/],
  ["ios/App/App/public/index.html", /shadow-health\.js/],
];
let bad = 0;
for (const [f, re] of must) {
  const ok = fs.existsSync(f) && re.test(fs.readFileSync(f, "utf8"));
  console.log(`${ok ? "ok  " : "FAIL"} ${f} ${re}`);
  if (!ok) bad++;
}
process.exit(bad ? 1 : 0);
