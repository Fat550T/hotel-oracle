package hotel;

import java.awt.BorderLayout;
import javax.swing.*;

/** Gestion du nettoyage -> PKG_GEST_NETTOYAGE */
final class NettoyagePanel extends JPanel {
    private final JTextField idNet = new JTextField(6), chambre = new JTextField(8), date = new JTextField(10),
            emp = new JTextField(6), nombre = new JTextField(4), obs = new JTextField(22);
    private final JComboBox<String> periode = new JComboBox<>(new String[]{"MATIN", "APRES-MIDI"});
    private final JComboBox<String> etat = new JComboBox<>(new String[]{"", "PROGRAMMER", "ENCOURS", "TERMINER"});
    private final JCheckBox annules = new JCheckBox("Inclure les annulés");
    private final U.Result res = new U.Result();

    private static String pk() { return Db.pkg("NETTOYAGE"); }

    NettoyagePanel() {
        super(new BorderLayout());
        JPanel form = U.grid(4,
                "N° nettoyage", idNet, "Chambre", chambre, "Date (jj/mm/aaaa)", date, "Employé (id)", emp,
                "Période", periode, "État", etat, "Nombre", nombre, "", annules,
                "Observation", obs);

        JButton affecter = U.btn("Affecter", this, () -> {
            Object[] o = Db.proc(pk() + ".affecter", Db.txt(chambre.getText()), Db.date(date.getText()),
                    Db.num(emp.getText()), periode.getSelectedItem(), Db.NUM_OUT);
            idNet.setText(String.valueOf(o[4]));
            U.info(this, "Nettoyage programmé (n° " + o[4] + ").");
            search();
        });
        JButton modifier = U.btn("Modifier", this, () -> {
            Db.proc(pk() + ".modifier", Db.num(idNet.getText()), Db.num(nombre.getText()),
                    Db.txt((String) etat.getSelectedItem()), Db.txt(obs.getText()));
            U.info(this, "Nettoyage modifié.");
            search();
        });
        JButton avancer = U.btn("Avancer l'état", this, () -> {
            Db.proc(pk() + ".avancer_etat", Db.num(idNet.getText()));
            U.info(this, "État avancé.");
            search();
        });
        JButton annuler = U.btn("Annuler", this, () -> {
            if (JOptionPane.showConfirmDialog(this, "Annuler ce nettoyage ?", "Confirmation",
                    JOptionPane.YES_NO_OPTION) != JOptionPane.YES_OPTION) return;
            Db.proc(pk() + ".annuler", Db.num(idNet.getText()));
            U.info(this, "Nettoyage annulé.");
            search();
        });
        JButton chercher = U.btn("Rechercher", this, this::search);
        JButton effectues = U.btn("Nb effectués", this, () -> U.info(this, "Nettoyages effectués : "
                + Db.func(pk() + ".nombre_effectues", Db.txt(chambre.getText()), Db.num(emp.getText()), null, null)));
        JButton non = U.btn("Chambres non nettoyées", this, () ->
                res.show(Db.cursor(pk() + ".chambres_non_nettoyees", Db.date(date.getText()))));
        JButton vider = U.ghost("Vider");
        vider.addActionListener(e -> U.clear(idNet, chambre, date, emp, nombre, obs));

        if (Db.has("FEMME_DE_CHAMBRE")) { affecter.setEnabled(false); annuler.setEnabled(false); }

        res.onSelect(() -> { idNet.setText(res.cell(0)); chambre.setText(res.cell(1)); });
        add(U.screen(form, U.buttons(affecter, modifier, avancer, annuler, chercher, effectues, non, vider), res));
        SwingUtilities.invokeLater(() -> U.act(this, this::search));
    }

    private void search() throws Exception {
        res.show(Db.cursor(pk() + ".rechercher", Db.txt(chambre.getText()), Db.date(date.getText()),
                Db.num(emp.getText()), Db.txt((String) etat.getSelectedItem()), annules.isSelected() ? "O" : "N"));
    }
}
