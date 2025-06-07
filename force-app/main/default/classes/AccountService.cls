public with sharing class AccountService {

    /**
     * Service métier pour le calcul du chiffre d'affaires des comptes,
     * basé sur les commandes activées et les OrderItems associés.
     *
     * @param accountIds Set des Ids de comptes à traiter
     * @return Map<AccountId, MontantTotal>
     */
    public static Map<Id, Decimal> calculateRevenueByAccount(Set<Id> accountIds) {
        Map<Id, Decimal> result = new Map<Id, Decimal>();

        if (accountIds == null || accountIds.isEmpty()) {
            System.debug('⚠️ Aucun compte fourni pour le calcul du CA.');
            return result;
        }

        List<OrderItem> items = [
            SELECT Order.AccountId, UnitPrice, Quantity
            FROM OrderItem
            WHERE Order.Status = 'Activated'
              AND Order.AccountId IN :accountIds
        ];

        for (OrderItem oi : items) {
            Id accId = oi.Order.AccountId;
            if (accId == null) continue;

            Decimal price = oi.UnitPrice != null ? oi.UnitPrice : 0;
            Decimal qty = oi.Quantity != null ? oi.Quantity : 0;
            Decimal lineAmount = price * qty;

            if (result.containsKey(accId)) {
                result.put(accId, result.get(accId) + lineAmount);
            } else {
                result.put(accId, lineAmount);
            }
        }

        return result;
    }
}
