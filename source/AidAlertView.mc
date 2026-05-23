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
        dc.drawText(
            dc.getWidth() / 2,
            dc.getHeight() / 2,
            Graphics.FONT_LARGE,
            _item,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }
}
