import Toybox.Activity;
import Toybox.Application;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class AidNotificatorView extends WatchUi.DataField {

    private var _aidStations as Array<AidStation> = [] as Array<AidStation>;
    private var _nextAidIndex as Number = 0;
    private var _remainingKm as Float = 0.0;
    private var _currentKm as Float = 0.0;
    private var _isActive as Boolean = false;

    // 画像リソースのキャッシュ
    private var _cachedBgColor as Number = -1;
    private var _readyIcon as Graphics.BitmapReference? = null;
    private var _aidText as Graphics.BitmapReference? = null;
    private var _keepText as Graphics.BitmapReference? = null;

    // 描画座標のキャッシュ
    private var _cx as Number = 0;
    private var _cy as Number = 0;
    private var _arcRadius as Number = 0;

    public function initialize() {
        DataField.initialize();
        loadSettings();
    }

    // 本番用（monkey.jungle）: (:testMode) を除外 - App Settings から読み込む
    (:productionMode)
    public function loadSettings() as Void {
        _aidStations = [] as Array<AidStation>;
        var keys = [
            ["Station01Distance", "Station01Item"],
            ["Station02Distance", "Station02Item"],
            ["Station03Distance", "Station03Item"],
            ["Station04Distance", "Station04Item"],
            ["Station05Distance", "Station05Item"],
            ["Station06Distance", "Station06Item"],
            ["Station07Distance", "Station07Item"],
            ["Station08Distance", "Station08Item"],
            ["Station09Distance", "Station09Item"],
            ["Station10Distance", "Station10Item"],
            ["Station11Distance", "Station11Item"],
            ["Station12Distance", "Station12Item"],
            ["Station13Distance", "Station13Item"],
            ["Station14Distance", "Station14Item"],
            ["Station15Distance", "Station15Item"],
            ["Station16Distance", "Station16Item"],
            ["Station17Distance", "Station17Item"],
            ["Station18Distance", "Station18Item"],
            ["Station19Distance", "Station19Item"],
            ["Station20Distance", "Station20Item"],
            ["Station21Distance", "Station21Item"],
            ["Station22Distance", "Station22Item"],
            ["Station23Distance", "Station23Item"],
            ["Station24Distance", "Station24Item"],
            ["Station25Distance", "Station25Item"],
            ["Station26Distance", "Station26Item"],
            ["Station27Distance", "Station27Item"],
            ["Station28Distance", "Station28Item"],
            ["Station29Distance", "Station29Item"],
            ["Station30Distance", "Station30Item"],
        ] as Array<Array<String>>;

        for (var i = 0; i < keys.size(); i++) {
            var dist = Application.Properties.getValue(keys[i][0]) as Float;
            var item = Application.Properties.getValue(keys[i][1]) as String;
            if (dist != null && dist > 0.0) {
                if (item == null || item.equals("")) {
                    item = "Gel";
                }
                _insertByDistance(new AidStation(dist, item));
            }
        }

        _syncProgress();
    }

    // シミュレーター・実機検証用（monkey-debug.jungle）: (:productionMode) を除外
    (:testMode)
    public function loadSettings() as Void {
        _aidStations = [
            new AidStation(0.3, "Gel"),
            new AidStation(0.5, "Water"),
            new AidStation(0.9, "Gel"),
        ] as Array<AidStation>;
        _syncProgress();
    }

    // 通知判定は先頭から順に進むため、入力順によらず距離の昇順を保つ
    private function _insertByDistance(station as AidStation) as Void {
        var i = _aidStations.size();
        _aidStations.add(station);
        while (i > 0 && _aidStations[i - 1].distanceKm > station.distanceKm) {
            _aidStations[i] = _aidStations[i - 1];
            i--;
        }
        _aidStations[i] = station;
    }

    // 途中起動時や走行中の設定変更時に、通過済みのポイントを通知しないよう現在の距離に合わせ直す
    private function _syncProgress() as Void {
        _nextAidIndex = 0;
        while (_nextAidIndex < _aidStations.size() && _currentKm >= _aidStations[_nextAidIndex].distanceKm) {
            _nextAidIndex++;
        }
        _updateRemaining();
    }

    private function _updateRemaining() as Void {
        if (_nextAidIndex >= _aidStations.size()) {
            _remainingKm = 0.0;
            return;
        }
        _remainingKm = _aidStations[_nextAidIndex].distanceKm - _currentKm;
    }

    public function onLayout(dc as Graphics.Dc) as Void {
        _cx = dc.getWidth() / 2;
        _cy = dc.getHeight() / 2;
        var size = dc.getWidth() < dc.getHeight() ? dc.getWidth() : dc.getHeight();
        _arcRadius = size / 2 - 15;
    }

    private function _loadResources(backgroundColor as Number) as Void {
        if (_cachedBgColor == backgroundColor) {
            return;
        }
        _cachedBgColor = backgroundColor;
        _readyIcon = Application.loadResource(Rez.Drawables.ReadyIcon) as Graphics.BitmapReference;
        var aidTextRes = (backgroundColor == Graphics.COLOR_BLACK) ? Rez.Drawables.AidTextWhite : Rez.Drawables.AidTextBlack;
        _aidText = Application.loadResource(aidTextRes) as Graphics.BitmapReference;
        var keepTextRes = (backgroundColor == Graphics.COLOR_BLACK) ? Rez.Drawables.KeepTextWhite : Rez.Drawables.KeepTextBlack;
        _keepText = Application.loadResource(keepTextRes) as Graphics.BitmapReference;
    }

    public function compute(info as Activity.Info) as Void {
        if (info.elapsedDistance == null) {
            return;
        }

        _currentKm = (info.elapsedDistance as Float) / 1000.0;

        if (!_isActive) {
            _isActive = true;
            _syncProgress();
        }

        if (_nextAidIndex < _aidStations.size() && _currentKm >= _aidStations[_nextAidIndex].distanceKm) {
            _notify(_aidStations[_nextAidIndex].item);
            _nextAidIndex++;
        }

        _updateRemaining();
    }

    private function _notify(item as String) as Void {
        var settings = System.getDeviceSettings();
        if ((Attention has :playTone) && settings.tonesOn) {
            Attention.playTone(Attention.TONE_DISTANCE_ALERT);
        }
        if ((Attention has :vibrate) && settings.vibrateOn) {
            var vibeData = [new Attention.VibeProfile(100, 1000)] as Array<Attention.VibeProfile>;
            Attention.vibrate(vibeData);
        }
        try {
            showAlert(new AidAlertView(item));
        } catch (ex instanceof Lang.Exception) {
            // DataFieldAlert が利用できない状況では無視する
        }
    }

    private function _drawProgressArc(dc as Graphics.Dc, textColor as Number) as Void {
        var n = _aidStations.size();
        var gap = 4.0;
        var segArc = (360.0 - n * gap) / n;
        var dimColor = (textColor == Graphics.COLOR_WHITE) ? Graphics.COLOR_DK_GRAY : Graphics.COLOR_LT_GRAY;

        dc.setPenWidth(20);
        for (var i = 0; i < n; i++) {
            var startDeg = 90.0 - i * (segArc + gap);
            if (startDeg < 0.0) { startDeg += 360.0; }
            var endDeg = startDeg - segArc;
            if (endDeg < 0.0) { endDeg += 360.0; }
            dc.setColor(i < _nextAidIndex ? dimColor : textColor, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(_cx, _cy, _arcRadius, Graphics.ARC_CLOCKWISE, startDeg.toNumber(), endDeg.toNumber());
        }
        dc.setPenWidth(1);
    }

    public function onUpdate(dc as Graphics.Dc) as Void {
        var backgroundColor = getBackgroundColor();
        var textColor = (backgroundColor == Graphics.COLOR_BLACK) ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        _loadResources(backgroundColor);
        dc.setColor(textColor, backgroundColor);
        dc.clear();
        _drawProgressArc(dc, textColor);
        dc.setColor(textColor, backgroundColor);

        if (!_isActive) {
            if (_aidText != null) { dc.drawBitmap(_cx - 80, _cy - 154, _aidText); }
            if (_readyIcon != null) { dc.drawBitmap(_cx - 100, _cy - 100, _readyIcon); }
            dc.drawText(_cx, _cy + 118, Graphics.FONT_TINY, "notificator", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        } else if (_nextAidIndex >= _aidStations.size()) {
            if (_keepText != null) { dc.drawBitmap(_cx - 96, _cy - 44, _keepText); }
            dc.drawText(_cx, _cy + 36, Graphics.FONT_MEDIUM, "Going!!!", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        } else {
            var nextIsHeight = dc.getFontHeight(Graphics.FONT_XTINY);
            var numberHeight = dc.getFontHeight(Graphics.FONT_NUMBER_HOT);
            var itemHeight = dc.getFontHeight(Graphics.FONT_SMALL);
            var gap = 4;
            var totalHeight = nextIsHeight + gap + numberHeight + gap + itemHeight;
            var startY = (_cy * 2 - totalHeight) / 2;
            dc.drawText(_cx, startY + nextIsHeight / 2, Graphics.FONT_XTINY, "NEXT is", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(_cx, startY + nextIsHeight + gap + numberHeight / 2, Graphics.FONT_NUMBER_HOT, _remainingKm.format("%.2f"), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(_cx, startY + nextIsHeight + gap + numberHeight + gap + itemHeight / 2, Graphics.FONT_SMALL, _aidStations[_nextAidIndex].item, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }
    }
}
