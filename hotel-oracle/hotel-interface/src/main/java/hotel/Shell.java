package hotel;

import java.awt.*;
import java.awt.event.MouseAdapter;
import java.awt.event.MouseEvent;
import java.util.ArrayList;
import java.util.List;
import javax.swing.*;

/** Structure de l'application : barre latérale, en-tête, contenu. */
final class Shell extends JPanel {
    private final CardLayout cards = new CardLayout();
    private final JPanel body = new JPanel(cards);
    private final JLabel title = new JLabel();
    private final JPanel nav = new JPanel();
    private final List<Nav> items = new ArrayList<>();

    Shell(Runnable onLogout) {
        super(new BorderLayout());

        JPanel side = new JPanel(new BorderLayout());
        side.setBackground(Theme.SIDEBAR);
        side.setPreferredSize(new Dimension(230, 0));
        JPanel head = new JPanel(new FlowLayout(FlowLayout.CENTER, 0, 18));
        head.setOpaque(false);
        head.add(new Logo("logo_sidebar.png", 196));
        nav.setLayout(new BoxLayout(nav, BoxLayout.Y_AXIS));
        nav.setOpaque(false);
        Nav logout = new Nav("Déconnexion", null);
        logout.action = onLogout;
        JPanel foot = new JPanel(new BorderLayout());
        foot.setOpaque(false);
        foot.setBorder(BorderFactory.createEmptyBorder(0, 0, 14, 0));
        foot.add(logout);
        side.add(head, BorderLayout.NORTH);
        side.add(nav, BorderLayout.CENTER);
        side.add(foot, BorderLayout.SOUTH);

        JPanel header = new JPanel(new BorderLayout());
        header.setBackground(Color.WHITE);
        header.setPreferredSize(new Dimension(10, 70));
        header.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createMatteBorder(0, 0, 1, 0, Theme.LINE),
                BorderFactory.createEmptyBorder(0, 28, 0, 24)));
        title.setFont(Theme.serif(25, Font.BOLD));
        title.setForeground(Theme.TEXT);
        title.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createMatteBorder(0, 0, 2, 0, Theme.GOLD),
                BorderFactory.createEmptyBorder(0, 0, 3, 36)));
        header.add(title, BorderLayout.WEST);
        header.add(userChip(), BorderLayout.EAST);

        body.setOpaque(false);
        body.setBorder(BorderFactory.createEmptyBorder(22, 28, 24, 28));
        JPanel main = new JPanel(new BorderLayout());
        main.add(header, BorderLayout.NORTH);
        main.add(body, BorderLayout.CENTER);
        add(side, BorderLayout.WEST);
        add(main, BorderLayout.CENTER);
    }

    void addPage(String navName, String pageTitle, JPanel page) {
        Nav n = new Nav(navName, pageTitle);
        n.page = page;
        items.add(n);
        nav.add(n);
        body.add(page, navName);
        if (items.size() == 1) select(n);
    }

    private void select(Nav n) {
        for (Nav x : items) x.sel = (x == n);
        cards.show(body, n.text);
        title.setText(n.pageTitle);
        nav.repaint();
    }

    static String roleLabel() {
        if (Db.owner()) return "Propriétaire du schéma";
        String r = Db.roles.iterator().next().replace("ROLE_", "").replace('_', ' ').toLowerCase();
        return Character.toUpperCase(r.charAt(0)) + r.substring(1);
    }

    private JComponent userChip() {
        String ini = Db.user.isEmpty() ? "?" : Db.user.substring(0, Math.min(2, Db.user.length())).toUpperCase();
        JComponent avatar = new JComponent() {
            @Override protected void paintComponent(Graphics g0) {
                Graphics2D g = U.g2(g0);
                g.setColor(Theme.SIDEBAR);
                g.fillOval(0, 0, 38, 38);
                g.setColor(Color.WHITE);
                g.setFont(Theme.base(13, Font.BOLD));
                FontMetrics fm = g.getFontMetrics();
                g.drawString(ini, (38 - fm.stringWidth(ini)) / 2, (38 + fm.getAscent() - fm.getDescent()) / 2);
                g.dispose();
            }
        };
        avatar.setPreferredSize(new Dimension(38, 38));
        JLabel name = new JLabel(Db.user);
        name.setFont(Theme.base(13, Font.BOLD));
        JLabel role = new JLabel(roleLabel());
        role.setFont(Theme.base(11, Font.PLAIN));
        role.setForeground(Theme.MUTED);
        JPanel txt = new JPanel(new GridLayout(2, 1));
        txt.setOpaque(false);
        txt.add(name);
        txt.add(role);
        JPanel chip = new JPanel(new BorderLayout(10, 0));
        chip.setOpaque(false);
        chip.setBorder(BorderFactory.createEmptyBorder(16, 0, 16, 0));
        chip.add(avatar, BorderLayout.WEST);
        chip.add(txt, BorderLayout.CENTER);
        return chip;
    }

    private final class Nav extends JComponent {
        final String text, pageTitle;
        boolean sel, hover;
        JPanel page;
        Runnable action;

        Nav(String text, String pageTitle) {
            this.text = text;
            this.pageTitle = pageTitle;
            setPreferredSize(new Dimension(230, 46));
            setMaximumSize(new Dimension(Integer.MAX_VALUE, 46));
            setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
            addMouseListener(new MouseAdapter() {
                @Override public void mouseEntered(MouseEvent e) { hover = true; repaint(); }
                @Override public void mouseExited(MouseEvent e) { hover = false; repaint(); }
                @Override public void mouseClicked(MouseEvent e) {
                    if (action != null) action.run(); else select(Nav.this);
                }
            });
        }

        @Override protected void paintComponent(Graphics g0) {
            Graphics2D g = U.g2(g0);
            if (sel || hover) {
                g.setColor(sel ? Theme.SIDEBAR_HOVER : new Color(0x16, 0x47, 0x36));
                g.fillRoundRect(10, 3, getWidth() - 20, getHeight() - 6, 12, 12);
                if (sel) { g.setColor(Theme.GOLD); g.fillRoundRect(10, 7, 4, getHeight() - 14, 4, 4); }
            }
            Color c = sel ? Theme.GOLD_LIGHT : new Color(0xD3E0D9);
            g.setColor(c);
            g.setStroke(new BasicStroke(1.6f));
            g.drawRoundRect(26, getHeight() / 2 - 7, 14, 14, 4, 4);
            g.setFont(Theme.base(14, sel ? Font.BOLD : Font.PLAIN));
            FontMetrics fm = g.getFontMetrics();
            g.drawString(text, 54, (getHeight() + fm.getAscent() - fm.getDescent()) / 2);
            g.dispose();
        }
    }
}
