package hotel;

import java.math.BigDecimal;
import java.sql.*;
import java.text.SimpleDateFormat;
import java.util.HashSet;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import javax.swing.table.DefaultTableModel;

/** Accès à Oracle : connexion et appels des objets stockés PL/SQL. Aucune règle de gestion ici. */
final class Db {
    static Connection cn;
    static String schema = "HOTEL", user = "";
    static final Set<String> roles = new HashSet<>();
    /** Marqueur : paramètre OUT numérique. */
    static final Object NUM_OUT = new Object();

    static void connect(String url, String u, String p, String sch) throws SQLException {
        cn = DriverManager.getConnection(url, u, p);
        cn.setAutoCommit(false);
        schema = sch.trim().toUpperCase();
        user = u.trim();
        roles.clear();
        try (Statement st = cn.createStatement();
             ResultSet rs = st.executeQuery("SELECT role FROM session_roles WHERE role LIKE 'ROLE%'")) {
            while (rs.next()) roles.add(rs.getString(1));
        }
    }

    static boolean has(String r) { return roles.contains("ROLE_" + r); }
    /** Connecté avec le propriétaire du schéma (aucun rôle ROLE_xxx) : accès à tout. */
    static boolean owner() { return roles.isEmpty(); }
    static String pkg(String n) { return schema + ".PKG_GEST_" + n; }

    private static String ph(int n) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < n; i++) sb.append(i > 0 ? ",?" : "?");
        return sb.toString();
    }

    private static void bind(CallableStatement cs, int from, Object[] a) throws SQLException {
        for (int i = 0; i < a.length; i++) {
            int k = from + i;
            Object v = a[i];
            if (v == NUM_OUT) cs.registerOutParameter(k, Types.NUMERIC);
            else if (v == null) cs.setNull(k, Types.VARCHAR);
            else if (v instanceof java.util.Date) cs.setDate(k, new java.sql.Date(((java.util.Date) v).getTime()));
            else cs.setObject(k, v);
        }
    }

    /** Appelle une procédure stockée, valide (COMMIT), renvoie les valeurs des paramètres OUT. */
    static Object[] proc(String name, Object... a) throws SQLException {
        try (CallableStatement cs = cn.prepareCall("{ call " + name + "(" + ph(a.length) + ") }")) {
            bind(cs, 1, a);
            cs.execute();
            Object[] out = new Object[a.length];
            for (int i = 0; i < a.length; i++) if (a[i] == NUM_OUT) out[i] = cs.getBigDecimal(i + 1);
            cn.commit();
            return out;
        }
    }

    /** Appelle une fonction stockée qui retourne un NUMBER. */
    static BigDecimal func(String name, Object... a) throws SQLException {
        try (CallableStatement cs = cn.prepareCall("{ ? = call " + name + "(" + ph(a.length) + ") }")) {
            cs.registerOutParameter(1, Types.NUMERIC);
            bind(cs, 2, a);
            cs.execute();
            BigDecimal r = cs.getBigDecimal(1);
            cn.commit();
            return r;
        }
    }

    /** Appelle une fonction stockée qui retourne un SYS_REFCURSOR. */
    static DefaultTableModel cursor(String name, Object... a) throws SQLException {
        try (CallableStatement cs = cn.prepareCall("{ ? = call " + name + "(" + ph(a.length) + ") }")) {
            cs.registerOutParameter(1, Types.REF_CURSOR);
            bind(cs, 2, a);
            cs.execute();
            try (ResultSet rs = (ResultSet) cs.getObject(1)) {
                ResultSetMetaData md = rs.getMetaData();
                int n = md.getColumnCount();
                String[] cols = new String[n];
                for (int i = 0; i < n; i++) cols[i] = md.getColumnLabel(i + 1);
                DefaultTableModel m = new DefaultTableModel(cols, 0) {
                    @Override public boolean isCellEditable(int r, int c) { return false; }
                };
                while (rs.next()) {
                    Object[] row = new Object[n];
                    for (int i = 0; i < n; i++) row[i] = fmt(rs.getObject(i + 1));
                    m.addRow(row);
                }
                return m;
            }
        }
    }

    private static Object fmt(Object o) {
        if (o instanceof java.util.Date) {
            String s = new SimpleDateFormat("dd/MM/yyyy HH:mm").format((java.util.Date) o);
            return s.endsWith(" 00:00") ? s.substring(0, 10) : s;
        }
        return o;
    }

    static void close() { try { if (cn != null) cn.close(); } catch (SQLException ignored) { } cn = null; }

    static void rollback() { try { if (cn != null) cn.rollback(); } catch (SQLException ignored) { } }

    // ---- lecture des champs de saisie ----
    static String txt(String s) { s = s == null ? "" : s.trim(); return s.isEmpty() ? null : s; }

    static java.sql.Date date(String s) {
        s = s == null ? "" : s.trim();
        if (s.isEmpty()) return null;
        try {
            SimpleDateFormat f = new SimpleDateFormat("dd/MM/yyyy");
            f.setLenient(false);
            return new java.sql.Date(f.parse(s).getTime());
        } catch (java.text.ParseException e) {
            throw new IllegalArgumentException("Date invalide : " + s + " (format jj/mm/aaaa)");
        }
    }

    static BigDecimal num(String s) {
        s = s == null ? "" : s.trim().replace(',', '.');
        if (s.isEmpty()) return null;
        try { return new BigDecimal(s); }
        catch (NumberFormatException e) { throw new IllegalArgumentException("Nombre invalide : " + s); }
    }

    /** Message lisible : le texte du RAISE_APPLICATION_ERROR (ORA-20xxx) quand il existe. */
    static String msg(Throwable e) {
        String m = e.getMessage();
        if (m == null) return e.toString();
        Matcher x = Pattern.compile("ORA-20\\d{3}:\\s*([^\\n]*)").matcher(m);
        return x.find() ? x.group(1) : m.split("\n")[0];
    }
}
