package hotel;

import java.awt.BorderLayout;
import javax.swing.*;

/** Gestion des utilisateurs et des privilèges -> PKG_GEST_UTILISATEURS */
final class UtilisateursPanel extends JPanel {
    private final JTextField id = new JTextField(6), idEmp = new JTextField(6), login = new JTextField(12),
            nom = new JTextField(12);
    private final JPasswordField mdp = new JPasswordField(12);
    private final JComboBox<String> role = new JComboBox<>(
            new String[]{"", "ADMINISTRATEUR", "CHEF PERSONNEL", "RECEPTIONNISTE", "FEMME DE CHAMBRE"});
    private final U.Result res = new U.Result();

    private static String pk() { return Db.pkg("UTILISATEURS"); }
    private String pwd() { return new String(mdp.getPassword()); }

    UtilisateursPanel() {
        super(new BorderLayout());
        JPanel form = U.grid(3,
                "N° utilisateur", id, "Employé (id)", idEmp, "Login", login,
                "Mot de passe", mdp, "Rôle", role, "Nom (recherche)", nom);

        JButton ajouter = U.btn("Ajouter", this, () -> {
            Object[] o = Db.proc(pk() + ".ajouter", Db.num(idEmp.getText()), Db.txt(login.getText()), pwd(),
                    Db.txt((String) role.getSelectedItem()), Db.NUM_OUT);
            id.setText(String.valueOf(o[4]));
            U.info(this, "Utilisateur créé (n° " + o[4] + ") avec son compte Oracle.");
            search();
        });
        JButton modifier = U.btn("Modifier", this, () -> {
            Db.proc(pk() + ".modifier", Db.num(id.getText()), Db.txt(login.getText()),
                    Db.txt((String) role.getSelectedItem()));
            U.info(this, "Utilisateur modifié.");
            search();
        });
        JButton reinit = U.btn("Réinitialiser le mot de passe", this, () -> {
            Db.proc(pk() + ".reinitialiser_mot_de_passe", Db.num(id.getText()), pwd());
            U.info(this, "Mot de passe réinitialisé.");
        });
        JButton supprimer = U.btn("Supprimer", this, () -> {
            if (JOptionPane.showConfirmDialog(this, "Supprimer l'utilisateur " + id.getText()
                    + " et son compte Oracle ?", "Confirmation", JOptionPane.YES_NO_OPTION) != JOptionPane.YES_OPTION) return;
            Db.proc(pk() + ".supprimer", Db.num(id.getText()));
            U.info(this, "Utilisateur supprimé.");
            search();
        });
        JButton chercher = U.btn("Rechercher", this, this::search);
        JButton vider = U.ghost("Vider");
        vider.addActionListener(e -> { U.clear(id, idEmp, login, nom, mdp); role.setSelectedIndex(0); });

        res.onSelect(() -> {
            id.setText(res.cell(0)); login.setText(res.cell(1)); role.setSelectedItem(res.cell(2));
            idEmp.setText(res.cell(3));
        });
        add(U.screen(form, U.buttons(ajouter, modifier, reinit, supprimer, chercher, vider), res));
        SwingUtilities.invokeLater(() -> U.act(this, this::search));
    }

    private void search() throws Exception {
        res.show(Db.cursor(pk() + ".rechercher", Db.txt(login.getText()),
                Db.txt((String) role.getSelectedItem()), Db.txt(nom.getText())));
    }
}
