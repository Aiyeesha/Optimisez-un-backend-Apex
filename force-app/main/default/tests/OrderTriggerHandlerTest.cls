@isTest
private class OrderTriggerHandlerTest {

    @isTest
    static void test_activation_updates_CA_net_of_shipment_cost() {
        User commercial = TestDataFactory.createTestUser('comResilient', true);

        System.runAs(commercial) {
            // 1. Créer un compte
            Account acc = TestDataFactory.createAccounts(1, 'ResilientClient', 0)[0];

            // 2. Créer produit + PBE
            Product2 prod = TestDataFactory.createProducts(1, 'Shoes')[0];
            PricebookEntry pbe = TestDataFactory.createPricebookEntries(new List<Product2>{prod}, 40)[0];

            // 3. Créer la commande (en Draft obligatoirement)
            Order o = new Order(
                AccountId = acc.Id,
                Pricebook2Id = pbe.Pricebook2Id,
                EffectiveDate = Date.today(),
                Status = 'Draft',
                ShipmentCost__c = 10
            );
            insert o;

            // 4. Ajouter un OrderItem
            OrderItem oi = new OrderItem(
                OrderId = o.Id,
                PricebookEntryId = pbe.Id,
                Quantity = 2,
                UnitPrice = 40
            );
            insert oi;

            // 5. Activer la commande (⚠️ via UPDATE obligatoire) : le trigger lance le recalcul
            Test.startTest();
            o.Status = 'Activated';
            update o;
            Test.stopTest();

            // 6. Vérification du CA
            Account updated = [SELECT Chiffre_d_affaire__c FROM Account WHERE Id = :acc.Id];
            Decimal expected = (40 * 2) - 10; // 80 - 10 = 70

            System.assertEquals(expected, updated.Chiffre_d_affaire__c,
                '💥 Le CA doit être le montant de la commande, frais de livraison déduits.');
        }
    }

    /**
     * Régression : le CA était remplacé par le seul montant des commandes
     * activées en dernier, au lieu du total des commandes activées du compte.
     */
    @isTest
    static void test_activating_orders_one_after_the_other_keeps_the_full_CA() {
        List<Account> accounts = TestDataFactory.createAccounts(1, 'StepClient', 0);
        List<Order> orders = createDraftOrders(accounts, 2, 10);

        Test.startTest();
        for (Order o : orders) {
            o.Status = 'Activated';
            update o;
        }
        Test.stopTest();

        // 2 commandes × (2 × 50 - 10 de livraison) = 180
        System.assertEquals(180, getRevenue(accounts[0].Id),
            '💥 Le CA doit additionner toutes les commandes activées du compte.');
    }

    /**
     * Régression : un DML de plus de 200 commandes est découpé en lots, et seul
     * le premier lot était traité par le trigger.
     */
    @isTest
    static void test_more_than_200_orders_in_one_update_are_all_processed() {
        Integer orderCount = 250;
        List<Account> accounts = TestDataFactory.createAccounts(1, 'BulkClient', 0);
        List<Order> orders = createDraftOrders(accounts, orderCount, 10);

        Test.startTest();
        for (Order o : orders) {
            o.Status = 'Activated';
        }
        update orders;
        Test.stopTest();

        System.assertEquals(orderCount, [
            SELECT COUNT() FROM Order WHERE Id IN :orders AND NetAmount__c = 90
        ], '💥 NetAmount__c doit être calculé sur les 250 commandes.');
        System.assertEquals(orderCount * 90, getRevenue(accounts[0].Id),
            '💥 Le CA doit inclure les 250 commandes.');
    }

    // Commandes en Draft, avec une ligne de 2 × 50 chacune
    private static List<Order> createDraftOrders(List<Account> accounts, Integer ordersPerAccount, Decimal shipmentCost) {
        List<Product2> products = TestDataFactory.createProducts(1, 'Shirts');
        List<PricebookEntry> pbes = TestDataFactory.createPricebookEntries(products, 50);

        List<Order> orders = TestDataFactory.generateOrders(accounts, ordersPerAccount, 'Draft');
        for (Order o : orders) {
            o.ShipmentCost__c = shipmentCost;
        }
        insert orders;
        TestDataFactory.createOrderItems(orders, pbes, 2, 2);
        return orders;
    }

    private static Decimal getRevenue(Id accountId) {
        return [SELECT Chiffre_d_affaire__c FROM Account WHERE Id = :accountId].Chiffre_d_affaire__c;
    }
}
