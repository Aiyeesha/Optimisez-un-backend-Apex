public class UpdateAllAccountsBatch implements Database.Batchable<sObject> {

    /**
     * Étape 1 : requête des comptes concernés, incluant le CA existant.
     * Important : on sélectionne `Chiffre_d_affaire__c` pour éviter l'exception SObjectException.
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Chiffre_d_affaire__c
            FROM Account
            WHERE Id IN (
                SELECT AccountId FROM Order WHERE Status = 'Activated'
            )
        ]);
    }

    /**
     * Étape 2 : traitement par lot – calcule la somme des OrderItems activés par compte,
     * puis ajoute cette somme au CA existant.
     */
    public void execute(Database.BatchableContext bc, List<Account> scope) {
        Set<Id> accountIds = new Set<Id>();
        for (Account acc : scope) {
            accountIds.add(acc.Id);
        }

        // 🔁 Appel au service métier pour récupérer le revenu par compte
        Map<Id, Decimal> revenueByAccount = AccountService.calculateRevenueByAccount(accountIds);

        List<Account> accountsToUpdate = new List<Account>();

        for (Account acc : scope) {
            if (revenueByAccount.containsKey(acc.Id)) {
                Decimal existingCA = acc.Chiffre_d_affaire__c != null ? acc.Chiffre_d_affaire__c : 0;
                acc.Chiffre_d_affaire__c = existingCA + revenueByAccount.get(acc.Id);
                accountsToUpdate.add(acc);
            }
        }

        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }

    /**
     * Étape 3 : fin de traitement – logging éventuel.
     */
    public void finish(Database.BatchableContext bc) {
        System.debug('✅ UpdateAllAccountsBatch terminé avec succès.');
    }
}
