package hotel;

import java.awt.*;
import javax.swing.*;

/** Écran de connexion de Lunéa Palace. */
public final class Main {
    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> { Theme.install(); login(); });
    }

    static void login() {
        JFrame f = new JFrame(Theme.NAME + " — Connexion");
        f.add(loginContent(f));
        f.setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);
        f.setSize(920, 580);
        f.setResizable(false);
        f.setLocationRelativeTo(null);
        f.setVisible(true);
    }

    static JPanel loginContent(JFrame f) {
        JPanel left = new JPanel(new GridBagLayout());
        left.setBackground(Theme.SIDEBAR);
        left.setPreferredSize(new Dimension(360, 0));
        left.setBorder(BorderFactory.createMatteBorder(0, 0, 0, 4, Theme.GOLD));
        JLabel slogan = new JLabel(Theme.SLOGAN);
        slogan.setFont(Theme.serif(18, Font.ITALIC));
        slogan.setForeground(Theme.CREAM);
        slogan.setAlignmentX(Component.CENTER_ALIGNMENT);
        JPanel brand = new JPanel();
        brand.setLayout(new BoxLayout(brand, BoxLayout.Y_AXIS));
        brand.setOpaque(false);
        brand.add(new Logo("logo_login.png", 310));
        brand.add(Box.createVerticalStrut(18));
        brand.add(slogan);
        left.add(brand);

        JTextField url = new JTextField("jdbc:oracle:thin:@localhost:1521:XE");
        JTextField user = new JTextField();
        JPasswordField pwd = new JPasswordField();
        JTextField schema = new JTextField("HOTEL");
        JButton ok = new U.RoundButton("Se connecter", U.RoundButton.PRIMARY);
        ok.setPreferredSize(new Dimension(10, 44));

        JLabel h = new JLabel("Connexion");
        h.setFont(Theme.serif(30, Font.BOLD));
        h.setBorder(BorderFactory.createCompoundBorder(
                BorderFactory.createMatteBorder(0, 0, 2, 0, Theme.GOLD),
                BorderFactory.createEmptyBorder(0, 0, 4, 40)));
        JLabel hs = new JLabel("Utilisez votre compte Oracle (ex. njlassi)");
        hs.setFont(Theme.base(13, Font.PLAIN));
        hs.setForeground(Theme.MUTED);
        JPanel hl = new JPanel(new FlowLayout(FlowLayout.LEFT, 0, 0));
        hl.setOpaque(false);
        hl.add(h);
        JPanel title = new JPanel(new BorderLayout(0, 8));
        title.setOpaque(false);
        title.add(hl, BorderLayout.NORTH);
        title.add(hs, BorderLayout.CENTER);

        JPanel right = new JPanel(new BorderLayout(0, 20));
        right.setBackground(Color.WHITE);
        right.setBorder(BorderFactory.createEmptyBorder(40, 48, 36, 48));
        right.add(title, BorderLayout.NORTH);
        right.add(U.grid(1, "Utilisateur", user, "Mot de passe", pwd, "URL JDBC", url, "Schéma des packages", schema),
                BorderLayout.CENTER);
        right.add(ok, BorderLayout.SOUTH);

        ok.addActionListener(e -> U.act(f, () -> {
            Db.connect(url.getText().trim(), user.getText(), new String(pwd.getPassword()), schema.getText());
            f.dispose();
            new MainFrame().setVisible(true);
        }));
        if (f != null) f.getRootPane().setDefaultButton(ok);
        JPanel root = new JPanel(new BorderLayout());
        root.add(left, BorderLayout.WEST);
        root.add(right, BorderLayout.CENTER);
        return root;
    }
}
