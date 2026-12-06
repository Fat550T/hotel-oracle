package hotel;

import java.awt.*;
import java.awt.event.MouseAdapter;
import java.awt.event.MouseEvent;
import java.awt.event.FocusAdapter;
import java.awt.event.FocusEvent;
import javax.swing.*;
import javax.swing.border.AbstractBorder;
import javax.swing.plaf.basic.BasicComboBoxUI;
import javax.swing.plaf.basic.BasicScrollBarUI;
import javax.swing.table.*;
import javax.swing.text.JTextComponent;

/** Outils d'interface : composants modernes (boutons, cartes, champs, tableaux). */
final class U {
    interface Action { void run() throws Exception; }

    static void act(Component parent, Action a) {
        try { a.run(); }
        catch (Exception e) {
            Db.rollback();
            JOptionPane.showMessageDialog(parent, Db.msg(e), "Opération refusée", JOptionPane.WARNING_MESSAGE);
        }
    }

    static void info(Component p, String m) {
        JOptionPane.showMessageDialog(p, m, "Information", JOptionPane.INFORMATION_MESSAGE);
    }

    static void clear(JTextComponent... f) { for (JTextComponent t : f) t.setText(""); }

    static Graphics2D g2(Graphics g) {
        Graphics2D x = (Graphics2D) g.create();
        x.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
        x.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING, RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
        return x;
    }

    // ------------------------------------------------------------------ boutons
    static JButton btn(String text, JComponent owner, Action a) {
        int kind = RoundButton.SECONDARY;
        if (text.equals("Affecter") || text.equals("Ajouter")) kind = RoundButton.PRIMARY;
        else if (text.startsWith("Annuler") || text.equals("Supprimer")) kind = RoundButton.DANGER;
        RoundButton b = new RoundButton(text, kind);
        b.addActionListener(e -> act(owner, a));
        return b;
    }

    static JButton ghost(String text) { return new RoundButton(text, RoundButton.GHOST); }

    static final class RoundButton extends JButton {
        static final int PRIMARY = 0, SECONDARY = 1, DANGER = 2, GHOST = 3;
        private final int kind;
        private boolean hover;

        RoundButton(String text, int kind) {
            super(text);
            this.kind = kind;
            setContentAreaFilled(false);
            setBorderPainted(false);
            setFocusPainted(false);
            setOpaque(false);
            setFont(Theme.base(13, Font.BOLD));
            setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
            addMouseListener(new MouseAdapter() {
                @Override public void mouseEntered(MouseEvent e) { hover = true; repaint(); }
                @Override public void mouseExited(MouseEvent e) { hover = false; repaint(); }
            });
        }

        @Override public Dimension getPreferredSize() {
            FontMetrics fm = getFontMetrics(getFont());
            return new Dimension(fm.stringWidth(getText()) + 36, 38);
        }

        @Override protected void paintComponent(Graphics g0) {
            Graphics2D g = g2(g0);
            int w = getWidth(), h = getHeight();
            boolean en = isEnabled();
            Color fill, fg, border = null;
            switch (kind) {
                case PRIMARY: fill = hover ? new Color(0x17, 0x63, 0x4B) : Theme.ACCENT; fg = Color.WHITE; break;
                case DANGER: fill = hover ? new Color(0xFBF1EF) : Color.WHITE; fg = Theme.DANGER; border = Theme.GOLD; break;
                case GHOST: fill = hover ? Theme.SELECT : new Color(0, 0, 0, 0); fg = Theme.MUTED; break;
                default: fill = hover ? Theme.SELECT : Color.WHITE; fg = Theme.TEXT; border = Theme.GOLD;
            }
            if (!en) {
                fill = kind == PRIMARY ? new Color(0xA9BFB5) : new Color(0xF4F5F2);
                fg = kind == PRIMARY ? Color.WHITE : new Color(0xA9B1C0);
                border = kind == GHOST || kind == PRIMARY ? null : Theme.LINE;
            }
            g.setColor(fill);
            g.fillRoundRect(0, 0, w - 1, h - 1, 12, 12);
            if (border != null) { g.setColor(border); g.drawRoundRect(0, 0, w - 1, h - 1, 12, 12); }
            g.setFont(getFont());
            FontMetrics fm = g.getFontMetrics();
            g.setColor(fg);
            g.drawString(getText(), (w - fm.stringWidth(getText())) / 2, (h + fm.getAscent() - fm.getDescent()) / 2);
            g.dispose();
        }
    }

    // ------------------------------------------------------------------ cartes
    static class Card extends JPanel {
        Card(LayoutManager l) {
            super(l);
            setOpaque(false);
            setBorder(BorderFactory.createEmptyBorder(16, 18, 14, 18));
        }

        @Override protected void paintComponent(Graphics g0) {
            Graphics2D g = g2(g0);
            g.setColor(Theme.CARD);
            g.fillRoundRect(0, 0, getWidth() - 1, getHeight() - 1, 16, 16);
            g.setColor(Theme.LINE);
            g.drawRoundRect(0, 0, getWidth() - 1, getHeight() - 1, 16, 16);
            g.dispose();
        }
    }

    // ------------------------------------------------------------------ champs
    static final class FieldBorder extends AbstractBorder {
        @Override public void paintBorder(Component c, Graphics g0, int x, int y, int w, int h) {
            Graphics2D g = g2(g0);
            g.setColor(c.hasFocus() ? Theme.BRAND : Theme.FIELD_LINE);
            g.drawRoundRect(x, y, w - 1, h - 1, 10, 10);
            g.dispose();
        }
        @Override public Insets getBorderInsets(Component c) { return new Insets(8, 10, 8, 10); }
    }

    static final class FlatComboUI extends BasicComboBoxUI {
        @Override protected JButton createArrowButton() {
            JButton b = new JButton() {
                @Override protected void paintComponent(Graphics g0) {
                    Graphics2D g = g2(g0);
                    g.setColor(Theme.MUTED);
                    g.setStroke(new BasicStroke(1.8f, BasicStroke.CAP_ROUND, BasicStroke.JOIN_ROUND));
                    int cx = getWidth() / 2, cy = getHeight() / 2;
                    g.drawLine(cx - 4, cy - 2, cx, cy + 2);
                    g.drawLine(cx, cy + 2, cx + 4, cy - 2);
                    g.dispose();
                }
            };
            b.setBorder(BorderFactory.createEmptyBorder());
            b.setContentAreaFilled(false);
            b.setFocusPainted(false);
            b.setPreferredSize(new Dimension(24, 20));
            return b;
        }

        @Override public void paintCurrentValueBackground(Graphics g, Rectangle bounds, boolean hasFocus) { }
    }

    static void style(Component c) {
        if (c instanceof JTextField) {
            JTextField t = (JTextField) c;
            t.setFont(Theme.base(13, Font.PLAIN));
            t.setForeground(Theme.TEXT);
            t.setBackground(Color.WHITE);
            t.setCaretColor(Theme.TEXT);
            t.setBorder(new FieldBorder());
            t.addFocusListener(new FocusAdapter() {
                @Override public void focusGained(FocusEvent e) { t.repaint(); }
                @Override public void focusLost(FocusEvent e) { t.repaint(); }
            });
        } else if (c instanceof JComboBox) {
            JComboBox<?> b = (JComboBox<?>) c;
            b.setUI(new FlatComboUI());
            b.setBackground(Color.WHITE);
            b.setForeground(Theme.TEXT);
            b.setBorder(new FieldBorder());
            b.setFont(Theme.base(13, Font.PLAIN));
        } else if (c instanceof JCheckBox) {
            JCheckBox k = (JCheckBox) c;
            k.setOpaque(false);
            k.setFocusPainted(false);
            k.setFont(Theme.base(13, Font.PLAIN));
            k.setForeground(Theme.TEXT);
        }
    }

    /** Formulaire : items = libellé, composant, ... ; le libellé s'affiche au-dessus du champ. */
    static JPanel grid(int perRow, Object... items) {
        JPanel p = new JPanel(new GridBagLayout());
        p.setOpaque(false);
        GridBagConstraints g = new GridBagConstraints();
        g.fill = GridBagConstraints.HORIZONTAL;
        g.anchor = GridBagConstraints.NORTHWEST;
        g.weightx = 1;
        g.insets = new Insets(0, 0, 12, 14);
        int col = 0, row = 0;
        for (int i = 0; i < items.length; i += 2) {
            Component c = (Component) items[i + 1];
            style(c);
            c.setPreferredSize(new Dimension(80, Math.max(38, c.getPreferredSize().height)));
            JPanel cell = new JPanel(new BorderLayout(0, 5));
            cell.setOpaque(false);
            String text = (String) items[i];
            JLabel l = new JLabel(text.isEmpty() ? " " : text);
            l.setFont(Theme.base(11, Font.BOLD));
            l.setForeground(Theme.MUTED);
            cell.add(l, BorderLayout.NORTH);
            cell.add(c, BorderLayout.CENTER);
            g.gridx = col;
            g.gridy = row;
            p.add(cell, g);
            if (++col == perRow) { col = 0; row++; }
        }
        return p;
    }

    /** FlowLayout qui passe à la ligne quand la place manque (et calcule la bonne hauteur). */
    static final class WrapLayout extends FlowLayout {
        WrapLayout(int align, int hgap, int vgap) { super(align, hgap, vgap); }

        @Override public Dimension preferredLayoutSize(Container t) { return size(t, true); }
        @Override public Dimension minimumLayoutSize(Container t) { return size(t, false); }

        private Dimension size(Container target, boolean preferred) {
            synchronized (target.getTreeLock()) {
                Container c = target;
                while (c.getWidth() == 0 && c.getParent() != null) c = c.getParent();
                int total = c.getWidth() == 0 ? Integer.MAX_VALUE : c.getWidth();
                Insets in = target.getInsets();
                int extra = in.left + in.right + getHgap() * 2;
                int max = total == Integer.MAX_VALUE ? total : total - extra - (c == target ? 0 : 80);  // marge : cadre de la carte
                Dimension dim = new Dimension(0, 0);
                int rw = 0, rh = 0;
                for (Component m : target.getComponents()) {
                    if (!m.isVisible()) continue;
                    Dimension d = preferred ? m.getPreferredSize() : m.getMinimumSize();
                    if (rw + d.width > max && rw > 0) { add(dim, rw, rh); rw = 0; rh = 0; }
                    if (rw != 0) rw += getHgap();
                    rw += d.width;
                    rh = Math.max(rh, d.height);
                }
                add(dim, rw, rh);
                dim.width += extra;
                dim.height += in.top + in.bottom + getVgap() * 2;
                return dim;
            }
        }

        private void add(Dimension dim, int rw, int rh) {
            dim.width = Math.max(dim.width, rw);
            if (dim.height > 0) dim.height += getVgap();
            dim.height += rh;
        }
    }

    static JPanel buttons(JButton... b) {
        JPanel p = new JPanel(new WrapLayout(FlowLayout.LEFT, 8, 6));
        p.setOpaque(false);
        p.setBorder(BorderFactory.createEmptyBorder(-6, -8, -6, 0));   // aligne les boutons sur les champs
        for (JButton x : b) p.add(x);
        p.addComponentListener(new java.awt.event.ComponentAdapter() {
            private int w = -1;
            @Override public void componentResized(java.awt.event.ComponentEvent e) {
                if (p.getWidth() != w) { w = p.getWidth(); p.invalidate(); if (p.getParent() != null) p.getParent().revalidate(); }
            }
        });
        return p;
    }

    // ------------------------------------------------------------------ tableau
    static final class ThinScroll extends BasicScrollBarUI {
        @Override protected void configureScrollBarColors() { thumbColor = new Color(0xC7CEDB); trackColor = Theme.CARD; }
        private JButton zero() { JButton b = new JButton(); b.setPreferredSize(new Dimension(0, 0)); return b; }
        @Override protected JButton createDecreaseButton(int o) { return zero(); }
        @Override protected JButton createIncreaseButton(int o) { return zero(); }
        @Override protected void paintTrack(Graphics g, JComponent c, Rectangle r) { }
        @Override protected void paintThumb(Graphics g0, JComponent c, Rectangle r) {
            if (r.isEmpty() || !scrollbar.isEnabled()) return;
            Graphics2D g = g2(g0);
            g.setColor(thumbColor);
            g.fillRoundRect(r.x + 2, r.y + 2, r.width - 4, r.height - 4, 8, 8);
            g.dispose();
        }
        @Override public Dimension getPreferredSize(JComponent c) { return new Dimension(10, 10); }
    }

    /** {texte, fond, texte coloré} d'une pastille, ou null si la cellule est du texte simple. */
    private static Color[] pill(String col, String v) {
        Color green = new Color(0x1E8E5A), greenBg = new Color(0xDDF6EA), amber = new Color(0xB7791F),
                amberBg = new Color(0xFFF1D6), blue = new Color(0x2F54C8), blueBg = new Color(0xE3EBFF),
                red = new Color(0xC0392B), redBg = new Color(0xFDE8E8), grey = new Color(0x5B6678), greyBg = new Color(0xEEF1F6);
        switch (col) {
            case "ETATNET": case "STATUT": case "STATUT_EMPLOYE":
                switch (v) {
                    case "PROGRAMMER": case "OCCUPEE": return new Color[]{amberBg, amber};
                    case "ENCOURS": return new Color[]{blueBg, blue};
                    case "TERMINER": case "CONFIRMEE": case "DISPONIBLE": case "ACTIF": return new Color[]{greenBg, green};
                    case "TERMINEE": case "INACTIF": return new Color[]{greyBg, grey};
                    case "ANNULEE": case "MAINTENANCE": return new Color[]{redBg, red};
                    default: return null;
                }
            case "PAYE": return v.equals("O") ? new Color[]{greenBg, green} : v.equals("N") ? new Color[]{amberBg, amber} : null;
            case "ANNULE": return v.equals("O") ? new Color[]{redBg, red} : null;
            case "COMPTE_ORACLE": return v.equals("O") ? new Color[]{greenBg, green} : v.equals("N") ? new Color[]{redBg, red} : null;
            default: return null;
        }
    }

    private static String pillText(String col, String v) {
        if (col.equals("PAYE")) return v.equals("O") ? "Payé" : v.equals("N") ? "Non payé" : v;
        if (col.equals("ANNULE")) return v.equals("O") ? "Annulé" : "";
        if (col.equals("COMPTE_ORACLE")) return v.equals("O") ? "Oui" : v.equals("N") ? "Non" : v;
        return v;
    }

    private static final class CellRenderer extends DefaultTableCellRenderer {
        private Color[] pill;
        private Color rowBg = Color.WHITE;

        @Override public Component getTableCellRendererComponent(JTable t, Object v, boolean sel, boolean foc, int r, int c) {
            String col = t.getColumnName(c).toUpperCase();
            String s = v == null ? "" : v.toString();
            pill = pill(col, s);
            super.getTableCellRendererComponent(t, pillText(col, s), sel, false, r, c);
            rowBg = sel ? Theme.SELECT : Color.WHITE;
            setOpaque(false);
            setFont(Theme.base(13, pill != null ? Font.BOLD : Font.PLAIN));
            setForeground(pill != null ? pill[1] : Theme.TEXT);
            setBorder(BorderFactory.createCompoundBorder(
                    BorderFactory.createMatteBorder(0, 0, 1, 0, Theme.LINE),
                    BorderFactory.createEmptyBorder(0, 14, 0, 12)));
            return this;
        }

        @Override protected void paintComponent(Graphics g0) {
            Graphics2D g = g2(g0);
            g.setColor(rowBg);
            g.fillRect(0, 0, getWidth(), getHeight());
            if (pill != null && !getText().isEmpty()) {
                int tw = g.getFontMetrics(getFont()).stringWidth(getText());
                g.setColor(pill[0]);
                g.fillRoundRect(6, (getHeight() - 26) / 2, tw + 16, 24, 24, 24);
            }
            g.dispose();
            super.paintComponent(g0);
        }
    }

    private static final class HeaderRenderer extends DefaultTableCellRenderer {
        @Override public Component getTableCellRendererComponent(JTable t, Object v, boolean sel, boolean foc, int r, int c) {
            super.getTableCellRendererComponent(t, v == null ? "" : v.toString().replace('_', ' ').toUpperCase(), false, false, r, c);
            setOpaque(true);
            setBackground(Theme.SIDEBAR);
            setForeground(Color.WHITE);
            setFont(Theme.base(11, Font.BOLD));
            setBorder(BorderFactory.createEmptyBorder(0, 14, 0, 12));
            return this;
        }
    }

    /** Tableau de résultats dans une carte, avec compteur de lignes. */
    static final class Result extends Card {
        final JTable table = new JTable();
        private final JLabel status = new JLabel(" ");

        Result() {
            super(new BorderLayout(0, 8));
            setBorder(BorderFactory.createEmptyBorder(8, 8, 10, 8));
            table.setSelectionMode(ListSelectionModel.SINGLE_SELECTION);
            table.setFillsViewportHeight(true);
            table.setAutoCreateRowSorter(true);
            table.setShowGrid(false);
            table.setIntercellSpacing(new Dimension(0, 0));
            table.setRowHeight(42);
            table.setBackground(Color.WHITE);
            table.setSelectionBackground(Theme.SELECT);
            table.setSelectionForeground(Theme.TEXT);
            table.setDefaultRenderer(Object.class, new CellRenderer());
            JTableHeader h = table.getTableHeader();
            h.setDefaultRenderer(new HeaderRenderer());
            h.setReorderingAllowed(false);
            h.setPreferredSize(new Dimension(10, 38));
            JScrollPane sp = new JScrollPane(table);
            sp.setColumnHeaderView(h);
            sp.setBorder(null);
            sp.getViewport().setBackground(Color.WHITE);
            sp.getVerticalScrollBar().setUI(new ThinScroll());
            sp.getHorizontalScrollBar().setUI(new ThinScroll());
            status.setFont(Theme.base(12, Font.PLAIN));
            status.setForeground(Theme.MUTED);
            status.setBorder(BorderFactory.createEmptyBorder(0, 10, 0, 0));
            add(sp, BorderLayout.CENTER);
            add(status, BorderLayout.SOUTH);
        }

        void show(DefaultTableModel m) {
            table.setModel(m);
            status.setText(m.getRowCount() + " ligne(s)");
            fitColumns();
        }

        /** Largeur de chaque colonne = son contenu le plus large (les pastilles ne sont pas coupées). */
        private void fitColumns() {
            int total = 0;
            for (int c = 0; c < table.getColumnCount(); c++) {
                TableColumn col = table.getColumnModel().getColumn(c);
                int w = table.getTableHeader().getDefaultRenderer()
                        .getTableCellRendererComponent(table, col.getHeaderValue(), false, false, -1, c).getPreferredSize().width;
                for (int r = 0; r < Math.min(table.getRowCount(), 200); r++)
                    w = Math.max(w, table.prepareRenderer(table.getCellRenderer(r, c), r, c).getPreferredSize().width + 14);
                col.setPreferredWidth(w + 10);
                total += w + 10;
            }
            Container vp = table.getParent();
            boolean tooWide = vp != null && vp.getWidth() > 0 && total > vp.getWidth();
            table.setAutoResizeMode(tooWide ? JTable.AUTO_RESIZE_OFF : JTable.AUTO_RESIZE_ALL_COLUMNS);
        }

        String cell(int c) {
            int r = table.getSelectedRow();
            if (r < 0 || c >= table.getColumnCount()) return "";
            Object v = table.getValueAt(r, c);
            return v == null ? "" : v.toString();
        }

        void onSelect(Runnable r) {
            table.getSelectionModel().addListSelectionListener(e -> {
                if (!e.getValueIsAdjusting() && table.getSelectedRow() >= 0) r.run();
            });
        }
    }

    static JPanel screen(JPanel form, JPanel buttons, Result res) {
        JPanel p = new JPanel(new BorderLayout(0, 16));
        p.setOpaque(false);
        Card top = new Card(new BorderLayout(0, 2));
        top.add(form, BorderLayout.NORTH);
        top.add(buttons, BorderLayout.CENTER);
        p.add(top, BorderLayout.NORTH);
        p.add(res, BorderLayout.CENTER);
        return p;
    }
}
