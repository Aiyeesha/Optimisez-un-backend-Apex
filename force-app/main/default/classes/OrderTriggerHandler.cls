public with sharing class OrderTriggerHandler {

    public static void beforeInsert(List<Order> newOrders) {
        calculateNetAmount(newOrders);
    }

    public static void beforeUpdate(List<Order> newOrders, Map<Id, Order> oldMap) {
        calculateNetAmount(newOrders);
    }

    public static void afterUpdate(List<Order> newOrders, Map<Id, Order> oldMap) {
        List<Order> justActivated = getNewlyActivatedOrders(newOrders, oldMap);
        System.debug('📌 Orders activées à traiter = ' + justActivated.size());

        if (!justActivated.isEmpty()) {
            List<Id> orderIds = new List<Id>();
            for (Order o : justActivated) orderIds.add(o.Id);
            UpdateAccountRevenueAsync.updateAccounts(orderIds);
        }
    }

    private static List<Order> getNewlyActivatedOrders(List<Order> newOrders, Map<Id, Order> oldMap) {
        List<Order> result = new List<Order>();
        for (Order o : newOrders) {
            Order oldO = oldMap.get(o.Id);
            if (
                oldO != null &&
                oldO.Status == 'Draft' &&
                o.Status == 'Activated' &&
                o.AccountId != null
            ) {
                result.add(o);
            }
        }
        return result;
    }

    private static void calculateNetAmount(List<Order> orders) {
        Set<Id> orderIds = new Set<Id>();
        for (Order o : orders) {
            if (o.Id != null) orderIds.add(o.Id);
        }

        Map<Id, Decimal> totalByOrder = new Map<Id, Decimal>();

        if (!orderIds.isEmpty()) {
            for (OrderItem item : [
                SELECT OrderId, UnitPrice, Quantity
                FROM OrderItem
                WHERE OrderId IN :orderIds
            ]) {
                Decimal lineTotal = (item.UnitPrice != null ? item.UnitPrice : 0) *
                                    (item.Quantity != null ? item.Quantity : 0);
                Decimal existing = totalByOrder.containsKey(item.OrderId) ? totalByOrder.get(item.OrderId) : 0;
                totalByOrder.put(item.OrderId, existing + lineTotal);
            }
        }

        for (Order o : orders) {
            Decimal shipping = o.ShipmentCost__c != null ? o.ShipmentCost__c : 0;
            Decimal total = totalByOrder.containsKey(o.Id) ? totalByOrder.get(o.Id) : 0;
            o.NetAmount__c = total - shipping;
            System.debug('🧮 Calcul NetAmount__c pour Order ' + o.Id + ' : ' + total + ' - ' + shipping + ' = ' + o.NetAmount__c);
        }
    }

    @TestVisible
    public static void testCalculateNetAmount(List<Order> orders) {
        calculateNetAmount(orders);
    }

    public static void updateAccountRevenue(List<Order> orders) {
        Set<Id> accountIds = new Set<Id>();
        Set<Id> orderIds = new Set<Id>();
        Map<Id, Decimal> shippingMap = new Map<Id, Decimal>();

        for (Order o : orders) {
            if (o.AccountId != null) accountIds.add(o.AccountId);
            if (o.Id != null) orderIds.add(o.Id);
            if (o.ShipmentCost__c != null) shippingMap.put(o.Id, o.ShipmentCost__c);
        }

        if (accountIds.isEmpty() || orderIds.isEmpty()) {
            System.debug('⚠️ Aucun compte ou commande valide à traiter.');
            return;
        }

        // ✅ Requête correcte (pas de calcul dans le SOQL)
        List<OrderItem> items = [
            SELECT OrderId, UnitPrice, Quantity
            FROM OrderItem
            WHERE OrderId IN :orderIds
        ];

        // 🔢 Calcul du total brut par commande
        Map<Id, Decimal> orderTotals = new Map<Id, Decimal>();
        for (OrderItem item : items) {
            Decimal price = item.UnitPrice != null ? item.UnitPrice : 0;
            Decimal qty = item.Quantity != null ? item.Quantity : 0;
            Decimal lineTotal = price * qty;

            Decimal current = orderTotals.containsKey(item.OrderId)
                ? orderTotals.get(item.OrderId) : 0;

            orderTotals.put(item.OrderId, current + lineTotal);
        }

        // 📊 Agrégation des NetAmounts par compte
        Map<Id, Decimal> revenueByAccount = new Map<Id, Decimal>();
        for (Order o : orders) {
            Decimal total = orderTotals.containsKey(o.Id) ? orderTotals.get(o.Id) : 0;
            Decimal shipping = shippingMap.containsKey(o.Id) ? shippingMap.get(o.Id) : 0;
            Decimal net = total - shipping;

            if (o.AccountId != null) {
                Decimal current = revenueByAccount.containsKey(o.AccountId)
                    ? revenueByAccount.get(o.AccountId) : 0;
                revenueByAccount.put(o.AccountId, current + net);

                System.debug('📦 Order ' + o.Id + ' -> Compte ' + o.AccountId +
                    ' | Net = ' + net + ' | Cumul = ' + revenueByAccount.get(o.AccountId));
            }
        }

        // 🛠 Mise à jour finale
        List<Account> updates = new List<Account>();
        for (Id accId : revenueByAccount.keySet()) {
            updates.add(new Account(
                Id = accId,
                Chiffre_d_affaire__c = revenueByAccount.get(accId)
            ));
        }

        if (!updates.isEmpty()) {
            update updates;
            System.debug('✅ ' + updates.size() + ' comptes mis à jour avec le nouveau CA.');
        }
    }
}
