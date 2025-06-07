public class TriggerHelper {

    private static Map<String, Boolean> triggerStatus = new Map<String, Boolean>();

    // Appeler cette méthode pour vérifier si le trigger a déjà exécuté pour une clé donnée
    public static Boolean isFirstRun(String triggerKey) {
        if (!triggerStatus.containsKey(triggerKey)) {
            triggerStatus.put(triggerKey, true);
            return true;
        }
        return false;
    }

    // Reset complet (utile pour les tests unitaires)
    public static void reset() {
        triggerStatus.clear();
    }
}
