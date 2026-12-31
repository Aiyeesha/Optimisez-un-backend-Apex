/**
 * Recalcule le chiffre d'affaires des comptes après l'activation de commandes.
 * Appelée par `OrderTriggerHandler` : la sauvegarde de l'utilisateur n'attend pas.
 */
public class UpdateAccountRevenueAsync {

    @future
    public static void updateAccounts(Set<Id> accountIds) {
        AccountService.recalculateRevenue(accountIds);
    }
}
