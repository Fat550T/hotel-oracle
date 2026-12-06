package hotel;

import java.awt.Color;
import java.awt.Font;
import java.util.Enumeration;
import javax.swing.UIManager;
import javax.swing.plaf.FontUIResource;

/** Couleurs et polices de Lunéa Palace (vert profond et or). */
final class Theme {
    static final String NAME = "Lunéa Palace";
    static final String SLOGAN = "Votre rêve, notre hospitalité.";

    static final Color SIDEBAR = new Color(0x0F, 0x3D, 0x2E), SIDEBAR_HOVER = new Color(0x1D, 0x54, 0x41),
            BG = new Color(0xF7, 0xF6, 0xF1), CARD = Color.WHITE, TEXT = new Color(0x1E, 0x2B, 0x26),
            MUTED = new Color(0x6F, 0x7A, 0x74), ACCENT = new Color(0x0F, 0x4A, 0x38), BRAND = ACCENT,
            GOLD = new Color(0xC9, 0xA4, 0x5C), GOLD_LIGHT = new Color(0xE6, 0xCF, 0x93),
            CREAM = new Color(0xF3, 0xEA, 0xD0),
            LINE = new Color(0xE7, 0xE5, 0xDC), FIELD_LINE = new Color(0xD3, 0xD6, 0xCE),
            SELECT = new Color(0xEA, 0xF3, 0xEE), DANGER = new Color(0xB2, 0x3A, 0x3A);

    static Font base(int size, int style) { return new Font("Segoe UI", style, size); }
    /** Police à empattements pour les titres (Georgia ; à défaut, la police serif du système). */
    static Font serif(int size, int style) { return new Font("Georgia", style, size); }

    static void install() {
        System.setProperty("awt.useSystemAAFontSettings", "on");
        System.setProperty("swing.aatext", "true");
        try { UIManager.setLookAndFeel(UIManager.getCrossPlatformLookAndFeelClassName()); } catch (Exception ignored) { }
        FontUIResource f = new FontUIResource(base(13, Font.PLAIN));
        for (Enumeration<Object> k = UIManager.getDefaults().keys(); k.hasMoreElements(); ) {
            Object key = k.nextElement();
            if (key.toString().endsWith(".font")) UIManager.put(key, f);
        }
        UIManager.put("Panel.background", BG);
        UIManager.put("OptionPane.background", BG);
        UIManager.put("OptionPane.messageForeground", TEXT);
        UIManager.put("Label.foreground", TEXT);
        UIManager.put("CheckBox.foreground", TEXT);
        UIManager.put("CheckBox.background", CARD);
    }
}
