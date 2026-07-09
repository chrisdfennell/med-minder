import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// One-swipe-away ambient surface: the next dose due today + the current streak.
// (:glance) is required: on real devices the glance carousel loads ONLY
// glance-annotated code — without it this view (and the app entry) die with
// Symbol Not Found on hardware, while the simulator loads everything and
// masks the failure (same trap as the v1.5.2 background fix).
(:glance)
class MedGlanceView extends WatchUi.GlanceView {

    // Computed once in onShow, not per draw: nextDose/computeStreak hit Storage
    // and walk the schedule, which is too slow to repeat on every glance redraw
    // (it made carousel scrolling visibly laggy on real hardware).
    private var _next as Dictionary?;
    private var _streak as Number = 0;

    function initialize() {
        GlanceView.initialize();
    }

    function onShow() as Void {
        _next = MedStore.nextDose();
        _streak = MedStore.computeStreak();
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(0x0B0D12, 0x0B0D12);
        dc.clear();

        // The system draws the app icon on the left; keep clear of that zone.
        var left = 50;
        var next = _next;
        var streak = _streak;

        var title;
        var titleColor;
        if (next != null) {
            title = formatTime(next["minutes"] as Number) + "  " + (next["name"] as String);
            titleColor = Graphics.COLOR_WHITE;
        } else {
            title = "Nothing due";
            titleColor = 0x9AA0AA;
        }

        var bh = dc.getFontHeight(Graphics.FONT_TINY);
        var sh = dc.getFontHeight(Graphics.FONT_XTINY);
        var blockH = bh + 2 + sh;
        var y = (h - blockH) / 2;
        if (y < 0) {
            y = 0;
        }

        dc.setColor(titleColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left, y, Graphics.FONT_TINY, title, Graphics.TEXT_JUSTIFY_LEFT);

        var sub = (streak > 0) ? (streak.format("%d") + "-day streak") : "MedMinder";
        dc.setColor((streak > 0) ? 0x57C788 : 0x888E98, Graphics.COLOR_TRANSPARENT);
        dc.drawText(left, y + bh + 2, Graphics.FONT_XTINY, sub, Graphics.TEXT_JUSTIFY_LEFT);
    }
}
