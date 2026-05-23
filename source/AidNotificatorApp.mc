import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class AidNotificatorApp extends Application.AppBase {

    private var _view as AidNotificatorView?;

    public function initialize() {
        AppBase.initialize();
    }

    public function onStart(state as Dictionary?) as Void {
    }

    public function onStop(state as Dictionary?) as Void {
    }

    public function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        _view = new AidNotificatorView();
        return [_view];
    }

    // スマートフォンの Garmin Connect アプリから設定が変更された時に呼ばれる
    public function onSettingsChanged() as Void {
        if (_view != null) {
            (_view as AidNotificatorView).loadSettings();
            WatchUi.requestUpdate();
        }
    }
}
