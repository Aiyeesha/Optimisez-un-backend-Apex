/**
 * Classe asynchrone utilisée pour mettre à jour le chiffre d'affaires
 * des comptes suite à l'activation de commandes.
 * Appelée depuis le trigger `OrderTrigger` via `@future`.
 */
public class UpdateAccountRevenueAsync {

    @future
    public static void updateAccounts(List<Id> orderIds) {
        if (orderIds == null || orderIds.isEmpty()) {
            System.debug('⚠️ Aucune commande à traiter dans UpdateAccountRevenueAsync.');
            return;
        }

        List<Order> orders = [
            SELECT Id, AccountId, NetAmount__c,ShipmentCost__c
            FROM Order
            WHERE Id IN :orderIds
        ];

        List<Order> cleanOrders = new List<Order>();
        for (Order o : orders) {
            if (o.AccountId == null || o.NetAmount__c == null) {
                System.debug('⚠️ Commande ignorée : données incomplètes. ID = ' + o.Id);
                continue;
            }
            cleanOrders.add(o);
        }

        System.debug('🛠 UpdateAccountRevenueAsync - Commandes valides à traiter : ' + cleanOrders.size());
        if (!cleanOrders.isEmpty()) {
            OrderTriggerHandler.updateAccountRevenue(cleanOrders);
        }
    }
}