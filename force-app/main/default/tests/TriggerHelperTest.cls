@isTest
private class TriggerHelperTest {

    @isTest static void testIsFirstRun_andReset() {
        // Réinitialisation
        TriggerHelper.reset();

        // Première exécution pour la clé “CLE1”
        Boolean first = TriggerHelper.isFirstRun('CLE1');
        System.assert(first, 'isFirstRun doit renvoyer true au premier appel');

        // Deuxième exécution immédiate
        Boolean second = TriggerHelper.isFirstRun('CLE1');
        System.assert(!second, 'isFirstRun doit renvoyer false au second appel');

        // Après reset, on doit retomber sur “first run”
        TriggerHelper.reset();
        Boolean third = TriggerHelper.isFirstRun('CLE1');
        System.assert(third, 'Après reset, isFirstRun doit redevenir true');
    }
}