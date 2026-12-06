package hotel;

import java.awt.*;
import java.awt.image.BufferedImage;
import java.io.IOException;
import java.net.URL;
import javax.imageio.ImageIO;
import javax.swing.JComponent;

/** Affiche le vrai logo (image dans src/main/resources/hotel), à la largeur demandée. */
final class Logo extends JComponent {
    private final BufferedImage img;
    private final int w, h;

    Logo(String fichier, int width) {
        img = load(fichier);
        w = width;
        h = img == null ? 50 : Math.round(img.getHeight() * (float) width / img.getWidth());
        setPreferredSize(new Dimension(w, h));
        setMaximumSize(new Dimension(w, h));
        setAlignmentX(CENTER_ALIGNMENT);
    }

    private static BufferedImage load(String fichier) {
        try {
            URL u = Logo.class.getResource("/hotel/" + fichier);
            return u == null ? null : ImageIO.read(u);
        } catch (IOException e) {
            return null;
        }
    }

    @Override protected void paintComponent(Graphics g0) {
        Graphics2D g = U.g2(g0);
        g.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BICUBIC);
        g.setRenderingHint(RenderingHints.KEY_RENDERING, RenderingHints.VALUE_RENDER_QUALITY);
        if (img != null) {
            g.drawImage(img, 0, 0, w, h, null);
        } else {   // image introuvable : on affiche au moins le nom
            g.setColor(Color.WHITE);
            g.setFont(Theme.serif(22, Font.PLAIN));
            FontMetrics fm = g.getFontMetrics();
            g.drawString(Theme.NAME, (w - fm.stringWidth(Theme.NAME)) / 2, h / 2);
        }
        g.dispose();
    }
}
