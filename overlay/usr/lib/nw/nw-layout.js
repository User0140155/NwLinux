// Макет NwLinux: длинный плавающий док по центру внизу (как в macOS), Firefox и Konsole закреплены.
var old = panels();
for (var i = 0; i < old.length; i++) { old[i].remove(); }
var p = new Panel();
p.location = "bottom";
p.height = 56;
try { p.alignment = "center"; } catch (e) {}
try {
  var g = screenGeometry(p.screen);
  var len = Math.round(g.width * 0.62);
  p.lengthMode = "custom";
  p.minimumLength = len;
  p.maximumLength = len;
} catch (e) { try { p.lengthMode = "fit"; } catch (e2) {} }
try { p.floating = true; } catch (e) {}
try { p.hiding = "dodgewindows"; if (p.hiding != "dodgewindows") { p.hiding = "none"; } } catch (e) {}
var k = p.addWidget("org.kde.plasma.kickoff");
try { k.currentConfigGroup = ["General"]; k.writeConfig("icon", "nwfoxi"); } catch (e) {}
var t = p.addWidget("org.kde.plasma.icontasks");
try {
  t.currentConfigGroup = ["General"];
  t.writeConfig("launchers", ["applications:firefox-esr.desktop", "applications:org.kde.konsole.desktop",
                              "applications:org.kde.dolphin.desktop", "applications:nw-settings.desktop", "applications:nw-apps.desktop"]);
} catch (e) {}
try { p.addWidget("org.kde.plasma.marginsseparator"); } catch (e) {}
p.addWidget("org.kde.plasma.systemtray");
p.addWidget("org.kde.plasma.digitalclock");
