import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class AidAlertView extends WatchUi.DataFieldAlert {

    private var _item as String;

    public function initialize(item as String) {
        DataFieldAlert.initialize();
        _item = item;
    }

    public function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;
        var takeHeight = dc.getFontHeight(Graphics.FONT_TINY);
        var gap = 6;

        // item を画面中央に配置し、Take をその上に置く
        dc.drawText(cx, cy, Graphics.FONT_NUMBER_HOT, _item, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(cx, cy - dc.getFontHeight(Graphics.FONT_NUMBER_HOT) / 2 - gap - takeHeight / 2, Graphics.FONT_TINY, "Take", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
