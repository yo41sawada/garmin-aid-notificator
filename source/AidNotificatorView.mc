import Toybox.Activity;
import Toybox.Application;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// 通知する距離リスト（km）
// 本番用（monkey.jungle）: (:testMode) を除外
(:productionMode)
const AID_STATIONS as Array<Float> = [5.0, 10.0, 15.0, 20.0, 25.0, 30.0, 35.0, 40.0] as Array<Float>;
// シミュレーター・実機検証用（monkey-debug.jungle）: (:productionMode) を除外
(:testMode)
const AID_STATIONS as Array<Float> = [0.3, 0.5, 0.9] as Array<Float>;

class AidNotificatorView extends WatchUi.DataField {

    private var _nextAidIndex as Number = 0;
    private var _remainingKm as Float = 0.0;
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
        _remainingKm = AID_STATIONS[0];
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

        var distanceKm = (info.elapsedDistance as Float) / 1000.0;

        if (!_isActive) {
            _isActive = true;
            while (_nextAidIndex < AID_STATIONS.size() && distanceKm >= AID_STATIONS[_nextAidIndex]) {
                _nextAidIndex++;
            }
        }

        if (_nextAidIndex >= AID_STATIONS.size()) {
            _remainingKm = 0.0;
            return;
        }

        if (distanceKm >= AID_STATIONS[_nextAidIndex]) {
            _notify();
            _nextAidIndex++;
        }

        if (_nextAidIndex < AID_STATIONS.size()) {
            _remainingKm = AID_STATIONS[_nextAidIndex] - distanceKm;
        } else {
            _remainingKm = 0.0;
        }
    }

    private function _notify() as Void {
        var settings = System.getDeviceSettings();
        if ((Attention has :playTone) && settings.tonesOn) {
            Attention.playTone(Attention.TONE_DISTANCE_ALERT);
        }
        if ((Attention has :vibrate) && settings.vibrateOn) {
            var vibeData = [new Attention.VibeProfile(100, 1000)] as Array<Attention.VibeProfile>;
            Attention.vibrate(vibeData);
        }
        try {
            showAlert(new AidAlertView());
        } catch (ex instanceof Lang.Exception) {
            // DataFieldAlert が利用できない状況では無視する
        }
    }

    private function _drawProgressArc(dc as Graphics.Dc, textColor as Number) as Void {
        var n = AID_STATIONS.size();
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
        } else if (_nextAidIndex >= AID_STATIONS.size()) {
            if (_keepText != null) { dc.drawBitmap(_cx - 96, _cy - 44, _keepText); }
            dc.drawText(_cx, _cy + 36, Graphics.FONT_MEDIUM, "Going!!!", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        } else {
            var labelHeight = dc.getFontHeight(Graphics.FONT_TINY);
            var numberHeight = dc.getFontHeight(Graphics.FONT_NUMBER_HOT);
            var gap = 4;
            var totalHeight = labelHeight + gap + numberHeight;
            var startY = (_cy * 2 - totalHeight) / 2;
            dc.drawText(_cx, startY + labelHeight / 2, Graphics.FONT_TINY, "NEXT is", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(_cx, startY + labelHeight + gap + numberHeight / 2, Graphics.FONT_NUMBER_HOT, _remainingKm.format("%.2f"), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }
    }
}
