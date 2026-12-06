package hotel;

import java.awt.BorderLayout;
import javax.swing.*;

/** Gestion des réservations -> PKG_GEST_RESERVATIONS */
final class ReservationsPanel extends JPanel {
    private final JTextField numRes = new JTextField(6), idClt = new JTextField(6), nomClt = new JTextField(12),
            chambre = new JTextField(8), nb = new JTextField(4), arr = new JTextField(10), dep = new JTextField(10),
            acompte = new JTextField(8), jours = new JTextField("1", 3);
    private final JComboBox<String> statut = new JComboBox<>(new String[]{"", "CONFIRMEE", "ANNULEE", "TERMINEE"});
    private final JCheckBox totalPaye = new JCheckBox("Prix total déjà payé");
    private final U.Result res = new U.Result();

    private static String pk() { return Db.pkg("RESERVATIONS"); }

    ReservationsPanel() {
        super(new BorderLayout());
        JPanel form = U.grid(4,
                "N° réservation", numRes, "Id client", idClt, "Nom client", nomClt, "Chambre", chambre,
                "Arrivée / Du", arr, "Départ / Au", dep, "Nb personnes", nb, "Acompte", acompte,
                "Statut", statut, "", totalPaye, "Rappels (jours)", jours);

        JButton ajouter = U.btn("Ajouter", this, () -> {
            Object[] o = Db.proc(pk() + ".ajouter", Db.num(idClt.getText()), Db.txt(chambre.getText()),
                    Db.num(nb.getText()), Db.date(arr.getText()), Db.date(dep.getText()),
                    Db.num(acompte.getText()), totalPaye.isSelected() ? "O" : "N", Db.NUM_OUT);
            numRes.setText(String.valueOf(o[7]));
            U.info(this, "Réservation n° " + o[7] + " créée (notification de confirmation envoyée).");
            search();
        });
        JButton modifier = U.btn("Modifier", this, () -> {
            Db.proc(pk() + ".modifier", Db.num(numRes.getText()), Db.date(arr.getText()),
                    Db.date(dep.getText()), Db.num(nb.getText()));
            U.info(this, "Réservation modifiée.");
            search();
        });
        JButton valider = U.btn("Valider", this, () -> {
            Db.proc(pk() + ".valider", Db.num(numRes.getText()));
            U.info(this, "Réservation validée (prix total payé).");
            search();
        });
        JButton annuler = U.btn("Annuler la réservation", this, () -> {
            if (JOptionPane.showConfirmDialog(this, "Annuler la réservation " + numRes.getText() + " ?",
                    "Confirmation", JOptionPane.YES_NO_OPTION) != JOptionPane.YES_OPTION) return;
            Object[] o = Db.proc(pk() + ".annuler", Db.num(numRes.getText()), Db.NUM_OUT);
            U.info(this, "Réservation annulée. Montant remboursé : " + o[1]);
            search();
        });
        JButton chercher = U.btn("Rechercher", this, this::search);
        JButton libres = U.btn("Chambres libres", this, () ->
                res.show(Db.cursor(pk() + ".chambres_disponibles", Db.date(arr.getText()),
                        Db.date(dep.getText()), Db.num(nb.getText()))));
        JButton rappels = U.btn("Envoyer les rappels", this, () -> {
            java.math.BigDecimal j = Db.num(jours.getText());
            U.info(this, "Rappels envoyés : " + Db.func(pk() + ".envoyer_rappels", j == null ? java.math.BigDecimal.ONE : j));
        });
        JButton vider = U.ghost("Vider");
        vider.addActionListener(e -> U.clear(numRes, idClt, nomClt, chambre, nb, arr, dep, acompte));

        if (!(Db.owner() || Db.has("CHEF_PERSONNEL"))) { valider.setEnabled(false); annuler.setEnabled(false); }

        res.onSelect(() -> {
            numRes.setText(res.cell(0)); idClt.setText(res.cell(1)); chambre.setText(res.cell(4));
            nb.setText(res.cell(5)); arr.setText(res.cell(6)); dep.setText(res.cell(7));
        });
        add(U.screen(form, U.buttons(ajouter, modifier, valider, annuler, chercher, libres, rappels, vider), res));
        SwingUtilities.invokeLater(() -> U.act(this, this::search));
    }

    private void search() throws Exception {
        res.show(Db.cursor(pk() + ".rechercher", Db.num(numRes.getText()), Db.num(idClt.getText()),
                Db.txt(nomClt.getText()), Db.txt(chambre.getText()), Db.date(arr.getText()),
                Db.date(dep.getText()), Db.txt((String) statut.getSelectedItem())));
    }
}
