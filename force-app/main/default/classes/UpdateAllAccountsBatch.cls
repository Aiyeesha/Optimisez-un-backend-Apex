/**
 * Recalcul complet du chiffre d'affaires des comptes ayant au moins une
 * commande activée. Le CA est remplacé, jamais cumulé : le batch peut être
 * relancé sans fausser le résultat.
 */
public class UpdateAllAccountsBatch implements Database.Batchable<sObject> {

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id
            FROM Account
            WHERE Id IN (
                SELECT AccountId FROM Order WHERE Status = 'Activated'
            )
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Account> scope) {
        AccountService.recalculateRevenue(new Map<Id, Account>(scope).keySet());
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('✅ UpdateAllAccountsBatch terminé.');
    }
}
