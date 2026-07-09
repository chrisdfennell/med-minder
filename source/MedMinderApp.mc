import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// Annotated (:background, :glance) because this class is the entry point for
// ALL processes: when the temporal event fires with the app closed, the system
// loads ONLY (:background)-annotated code and runs onStart + getServiceDelegate
// in that stripped-down image; likewise the glance carousel loads ONLY
// (:glance)-annotated code and runs onStart + getGlanceView. Anything onStart
// touches must therefore carry both annotations too — foreground-only init
// belongs in getInitialView.
(:background, :glance)
class MedMinderApp extends Application.AppBase {

    // Set when the system asks for the service delegate, i.e. this instance is
    // the background process — where WatchUi must never be touched.
    private var _isBackground as Boolean = false;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary or Null) as Void {
        // Runs in BOTH processes, so only background-safe work goes here.
        // Make sure the reminder background service is scheduled.
        rescheduleReminders();
    }

    // Fires when the user saves med slots in the Garmin Connect app.
    function onSettingsChanged() as Void {
        MedStore.importFromSettings();
        rescheduleReminders();
        if (!_isBackground) {
            WatchUi.requestUpdate();
        }
    }

    // The background entry point. Its mere presence tells the system this app
    // has a background service; the system calls it (not getInitialView) when a
    // temporal event fires while the app is closed.
    function getServiceDelegate() as [System.ServiceDelegate] {
        _isBackground = true;
        return [new ReminderService()];
    }

    function onStop(state as Dictionary or Null) as Void {
    }

    function getInitialView() {
        // Foreground-only init: pull any meds defined on the phone into the
        // watch-owned list, then trim old adherence history. Deliberately NOT
        // in onStart, which also runs in the background process.
        MedStore.importFromSettings();
        DebugSeed.run();
        MedStore.pruneLog();
        var view = new TodayView();
        return [ view, new TodayDelegate(view) ];
    }

    function getGlanceView() {
        return [ new MedGlanceView() ];
    }
}

function getApp() as MedMinderApp {
    return Application.getApp() as MedMinderApp;
}

// (Re)register the periodic reminder check. We always register at the platform
// minimum (5 min) rather than gating on whether meds exist, so reminders work
// the instant a user adds a med on the watch without needing to relaunch the
// app. The service reads the live schedule from storage on each tick, so an
// empty schedule simply means no wake is requested. Reminders are therefore
// accurate to within about 5 minutes, the finest granularity the platform
// allows for background events.
(:background, :glance)
function rescheduleReminders() as Void {
    if (!(Toybox has :Background)) {
        return;
    }
    Background.registerForTemporalEvent(new Time.Duration(5 * 60));
}
