package hotel;

import java.awt.Dimension;
import javax.swing.*;

/** Fenêtre principale : les écrans dépendent du rôle Oracle de l'utilisateur connecté. */
final class MainFrame extends JFrame {
    MainFrame() {
        super(Theme.NAME + " — " + Db.user);
        Shell shell = new Shell(this::logout);
        boolean all = Db.owner();
        if (all || Db.has("CHEF_PERSONNEL") || Db.has("FEMME_DE_CHAMBRE"))
            shell.addPage("Nettoyage", "Gestion du nettoyage", new NettoyagePanel());
        if (all || Db.has("CHEF_PERSONNEL") || Db.has("RECEPTIONNISTE"))
            shell.addPage("Réservations", "Gestion des réservations", new ReservationsPanel());
        if (all || Db.has("ADMINISTRATEUR"))
            shell.addPage("Utilisateurs", "Utilisateurs et privilèges", new UtilisateursPanel());
        setContentPane(shell);
        setDefaultCloseOperation(EXIT_ON_CLOSE);
        setMinimumSize(new Dimension(1100, 640));
        setPreferredSize(new Dimension(1280, 780));
        pack();
        setLocationRelativeTo(null);
    }

    private void logout() {
        Db.close();
        dispose();
        Main.login();
    }
}
