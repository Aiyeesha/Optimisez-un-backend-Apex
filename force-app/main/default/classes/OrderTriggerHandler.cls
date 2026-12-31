public with sharing class OrderTriggerHandler {

    public static void beforeInsert(List<Order> newOrders) {
        calculateNetAmount(newOrders);
    }

    public static void beforeUpdate(List<Order> newOrders, Map<Id, Order> oldMap) {
        calculateNetAmount(newOrders);
    }

    public static void afterUpdate(List<Order> newOrders, Map<Id, Order> oldMap) {
        List<Order> justActivated = getNewlyActivatedOrders(newOrders, oldMap);
        if (!justActivated.isEmpty()) {
            Set<Id> accountIds = new Set<Id>();
            for (Order o : justActivated) accountIds.add(o.AccountId);
            UpdateAccountRevenueAsync.updateAccounts(accountIds);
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
}
