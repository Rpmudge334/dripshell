// Optional layout: thin top bar, small dock, clock in the middle of the ring. Replaces your panels.
// The installer saves the old panel file first; uninstall.sh puts it back.
panels().forEach(p => p.remove());
const top = new Panel; top.location = "top"; top.height = 36; top.floating = false;
const menu = top.addWidget(LAUNCHER)   // set by install.sh; Plasma's own widget list can be out of date right after installing;
menu.currentConfigGroup = ["Fonts"];
["fontApps", "fontCards", "fontClock", "fontMedia", "fontSearch", "fontTips"].forEach(k => menu.writeConfig(k, "Space Grotesk"));
menu.currentConfigGroup = ["General"];
menu.writeConfig("bgOpacityPct", 100); menu.writeConfig("rightPanel", 1); menu.writeConfig("showTaskbar", false); menu.writeConfig("showSeconds", false);
menu.reloadConfig();
["org.kde.plasma.appmenu", "org.kde.plasma.panelspacer"].forEach(w => top.addWidget(w));
const c = top.addWidget("org.kde.plasma.digitalclock"); c.currentConfigGroup = ["Appearance"]; c.writeConfig("showDate", false); c.reloadConfig();
["org.kde.plasma.panelspacer", "org.kde.plasma.marginsseparator", "org.kde.plasma.systemtray"].forEach(w => top.addWidget(w));

desktops().filter(d => d.screen >= 0).forEach(d => {
    if (d.widgets("org.reddot.gooeyclock").length) return;
    const g = screenGeometry(d.screen), w = 480, h = 240;
    d.addWidget("org.reddot.gooeyclock", Math.round((g.width - w) / 2), Math.round((g.height - h) / 2), w, h);
});
print("layout applied");
