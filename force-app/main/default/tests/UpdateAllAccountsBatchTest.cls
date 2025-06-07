@isTest
private class UpdateAllAccountsBatchTest {

    @isTest
    static void test_batch_adds_revenue_to_existing_CA() {
        User testUser = TestDataFactory.createTestUser('commercial', true);
        System.runAs(testUser) {
            List<Account> accounts = TestDataFactory.createAccounts(3, 'Client', 1000);
            List<Product2> products = TestDataFactory.createProducts(2, 'Clothes');
            List<PricebookEntry> pbes = TestDataFactory.createPricebookEntries(products, 50);
            List<Order> orders = TestDataFactory.createOrders(accounts, 2, 'Draft');
            List<OrderItem> items = TestDataFactory.createOrderItems(orders, pbes, 1, 3);

            for (Order o : orders) {
                o.Status = 'Activated';
            }
            update orders;

            Test.startTest();
            Database.executeBatch(new UpdateAllAccountsBatch(), 200);
            Test.stopTest();

            List<Account> updated = [SELECT Chiffre_d_affaire__c FROM Account WHERE Id IN :accounts];
            for (Account acc : updated) {
                System.assert(acc.Chiffre_d_affaire__c > 1000,
                    '💥 Le CA doit avoir augmenté après le batch');
            }
        }
    }

    @isTest
    static void test_batch_with_no_activated_orders() {
        User testUser = TestDataFactory.createTestUser('noactive', true);
        System.runAs(testUser) {
            List<Account> accounts = TestDataFactory.createAccounts(2, 'DraftAccount', 500);
            List<Product2> products = TestDataFactory.createProducts(1, 'Clothes');
            List<PricebookEntry> pbes = TestDataFactory.createPricebookEntries(products, 100);
            List<Order> orders = TestDataFactory.createOrders(accounts, 2, 'Draft');
            List<OrderItem> items = TestDataFactory.createOrderItems(orders, pbes, 1, 1);

            Test.startTest();
            Database.executeBatch(new UpdateAllAccountsBatch(), 200);
            Test.stopTest();

            List<Account> updated = [SELECT Chiffre_d_affaire__c FROM Account WHERE Id IN :accounts];
            for (Account acc : updated) {
                System.assertEquals(500, acc.Chiffre_d_affaire__c,
                    '💥 Le CA ne doit pas changer si aucune commande n’est activée.');
            }
        }
    }

    @isTest
    static void test_batch_with_activated_orders_but_no_orderitems() {
        User testUser = TestDataFactory.createTestUser('noitems', true);
        System.runAs(testUser) {
            List<Account> accounts = TestDataFactory.createAccounts(2, 'NoItemAccount', 800);
            List<Order> orders = TestDataFactory.createOrders(accounts, 2, 'Draft');

            // ⚠️ NE PAS activer les commandes vides (cela provoque une erreur Salesforce)
            // on les laisse en 'Draft' pour ce test volontairement

            update orders;

            Test.startTest();
            Database.executeBatch(new UpdateAllAccountsBatch(), 200);
            Test.stopTest();

            List<Account> updated = [SELECT Chiffre_d_affaire__c FROM Account WHERE Id IN :accounts];
            for (Account acc : updated) {
                System.assertEquals(800, acc.Chiffre_d_affaire__c,
                    '💥 Le CA ne doit pas changer sans OrderItems.');
            }
        }
    }

    @isTest
    static void test_batch_performance_with_500_accounts() {
        User testUser = TestDataFactory.createTestUser('stress', true);
        System.runAs(testUser) {
            List<Account> accounts = TestDataFactory.createAccounts(500, 'StressClient', 0);
            List<Product2> products = TestDataFactory.createProducts(5, 'Clothes');
            List<PricebookEntry> pbes = TestDataFactory.createPricebookEntries(products, 25);
            List<Order> orders = TestDataFactory.createOrders(accounts, 3, 'Draft');
            List<OrderItem> items = TestDataFactory.createOrderItems(orders, pbes, 1, 2);

            for (Order o : orders) {
                o.Status = 'Activated';
            }
            update orders;

            Test.startTest();
            // ✅ On s'assure que tout tient dans 1 exécution
            Database.executeBatch(new UpdateAllAccountsBatch(), 500);
            Test.stopTest();

            List<Account> updated = [SELECT Chiffre_d_affaire__c FROM Account WHERE Id IN :accounts];
            for (Account acc : updated) {
                System.assertNotEquals(null, acc.Chiffre_d_affaire__c, '💥 CA manquant');
                System.assert(acc.Chiffre_d_affaire__c > 0, '💥 CA doit être > 0');
            }
        }
    }
}